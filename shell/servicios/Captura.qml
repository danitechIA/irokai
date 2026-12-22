pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
import "../nucleo"

// Screenshot with an editor: freezes the focused display (grim), opens the editor on top and exports the chosen area with the drawing.
// IPC: captura editar | pantalla (no editor, straight to file and clipboard)
Singleton {
    id: raiz
    readonly property string tmp: Irokai.temporal + "-captura.png"
    property string monitor: ""        // the frozen display
    property int version: 0           // so the image gets read again
    property bool ocupado: false
    property var zonas: ({})          // the last area used on each display (until you log out)
    function recordar(pantalla, z) { zonas = Object.assign({}, zonas, { [pantalla]: { x: z.x, y: z.y, width: z.width, height: z.height } }) }
    // the system pictures folder (xdg-user-dir: ~/Imágenes in Spanish, ~/Pictures in English…); hard-coding
    // ~/Imágenes broke on English systems
    property string carpeta: Quickshell.env("HOME") + "/Imágenes/Capturas"
    Process { running: true; command: ["sh", "-c", 'd="$(xdg-user-dir PICTURES 2>/dev/null)"; { [ -n "$d" ] && [ "$d" != "$HOME" ]; } || d="$HOME/Imágenes"; [ -d "$d" ] || { [ -d "$HOME/Pictures" ] && d="$HOME/Pictures"; }; printf %s "$d/Capturas"']
        stdout: StdioCollector { onStreamFinished: if (text.trim()) raiz.carpeta = text.trim() } }

    function editar() {
        if (ocupado || congelar.running || Paneles.abierto === "captura") return   // (again while the editor is open: nothing)
        // the open panel (Centre, quick settings, launcher…) is NOT closed first, so it shows up in the screenshot and
        // Irokai's own menus can be captured; it closes by itself when the editor opens on top
        Escena.refrescar()       // (where the windows are now: a click takes one whole)
        monitor = Escena.focusedMonitor ? Escena.focusedMonitor.name : ""
        congelar.command = ["sh", "-c", "sleep 0.05; grim " + (monitor ? "-o '" + monitor + "' " : "") + "'" + tmp + "'"]
        congelar.running = true
    }
    // from a button INSIDE a panel you want what's behind it: close it, let it finish leaving, then freeze (the panel came
    // out half faded, or whole, in the picture). The shortcut keeps the open menu on purpose, see above
    function sinPanel() { Paneles.cerrar(); yaFuera.restart() }
    Timer { id: yaFuera; interval: Estilo.normal + 120; onTriggered: raiz.editar() }
    Process {
        id: congelar
        onExited: (codigo) => { if (codigo === 0) { raiz.version++; Paneles.abrir("captura", "") }
                                else Quickshell.execDetached(["notify-send", "-a", "Irokai", Idioma.t("No se pudo capturar la pantalla")]) }
    }
    // crops the export (at native size) and copies it, saves it (and copies it) or takes the text out of it
    function terminar(png, x, y, w, h, modo) {
        ocupado = true
        const dest = carpeta + "/captura-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".png", guardar = modo === "guardar"
        const out = guardar ? dest : Irokai.temporal + "-captura-final.png"
        salida.modo = modo; salida.out = out
        salida.command = ["sh", "-c", (guardar ? "mkdir -p \"$4\" && " : "") + "magick \"$1\" -crop \"$2\" +repage \"$3\"; r=$?; rm -f \"$1\"; [ $r = 0 ]" + (modo === "texto" ? "" : " && wl-copy --type image/png < \"$3\""),
                          "irokai", png, Math.round(w) + "x" + Math.round(h) + "+" + Math.round(x) + "+" + Math.round(y), out, carpeta]
        salida.running = true
    }
    Process { id: salida; property string modo: ""; property string out: ""
        onExited: (c) => { raiz.ocupado = false; raiz.ultimoCodigo = c; if (c === 0 && modo === "texto") Irokai.ejecutar(["texto", "imagen", out]); else raiz.avisar(c === 0 ? modo : "", out) } }
    // the notification shows the picture; when saved, clicking it opens the file
    function avisar(modo, png) {
        const t = modo === "guardar" ? [Idioma.t("Captura guardada"), png.replace(Quickshell.env("HOME"), "~")] : modo ? [Idioma.t("Captura copiada"), Idioma.t("Pégala donde quieras (Ctrl+V)")]
            : [Idioma.t("No se pudo hacer la captura"), Idioma.t("Mira que haya sitio en el disco")]
        Quickshell.execDetached(["sh", "-c", !modo ? "notify-send -a Irokai \"$2\" \"$3\"" : modo === "guardar"
            ? "[ \"$(timeout 60 notify-send -a Irokai -h \"string:image-path:$1\" -A \"default=$4\" \"$2\" \"$3\")\" = default ] && xdg-open \"$1\"" : "notify-send -a Irokai -h \"string:image-path:$1\" \"$2\" \"$3\"",
            "irokai", png, t[0], t[1], Idioma.t("Abrir")])
    }
    property int ultimoCodigo: -1
    signal pedirExportar(real x, real y, real w, real h, bool guardar)   // for tests without a mouse
    IpcHandler {
        target: "captura"
        function editar(): void { raiz.editar() }
        // tests: area in logical pixels, with a drawn rectangle; saves to ~/Imágenes/Capturas
        function probar(x: real, y: real, w: real, h: real): void { raiz.pedirExportar(x, y, w, h, true) }
        function estado(): string { return raiz.ocupado ? "ocupado" : Paneles.abierto === "captura" ? "editando" : "libre" }
    }
}
