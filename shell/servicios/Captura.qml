pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../nucleo"

// Screenshot with an editor: freezes the focused display (grim), opens the editor on top and exports the chosen area with the drawing.
// IPC: captura editar | pantalla (no editor, straight to file and clipboard)
Singleton {
    id: raiz
    readonly property string tmp: Irokai.temporal + "-captura.png"
    property string monitor: ""        // the frozen display
    property int version: 0           // so the image gets read again
    property bool ocupado: false
    // the system pictures folder (xdg-user-dir: ~/Imágenes in Spanish, ~/Pictures in English…); hard-coding
    // ~/Imágenes broke on English systems
    property string carpeta: Quickshell.env("HOME") + "/Imágenes/Capturas"
    Process { running: true; command: ["sh", "-c", 'd="$(xdg-user-dir PICTURES 2>/dev/null)"; { [ -n "$d" ] && [ "$d" != "$HOME" ]; } || d="$HOME/Imágenes"; [ -d "$d" ] || { [ -d "$HOME/Pictures" ] && d="$HOME/Pictures"; }; printf %s "$d/Capturas"']
        stdout: StdioCollector { onStreamFinished: if (text.trim()) raiz.carpeta = text.trim() } }

    function editar() {
        if (ocupado || congelar.running || Paneles.abierto === "captura") return   // (again while the editor is open: nothing)
        // the open panel (Centre, quick settings, launcher…) is NOT closed first, so it shows up in the screenshot and
        // Irokai's own menus can be captured; it closes by itself when the editor opens on top
        monitor = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        congelar.command = ["sh", "-c", "sleep 0.05; grim " + (monitor ? "-o '" + monitor + "' " : "") + "'" + tmp + "'"]
        congelar.running = true
    }
    Process {
        id: congelar
        onExited: (codigo) => { if (codigo === 0) { raiz.version++; Paneles.abrir("captura", "") }
                                else Quickshell.execDetached(["notify-send", "-a", "Irokai", "No se pudo capturar la pantalla"]) }
    }
    // crops the export (at native size) and copies and/or saves it
    function terminar(png, x, y, w, h, guardar) {
        ocupado = true
        const dest = carpeta + "/captura-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".png"
        const out = guardar ? dest : Irokai.temporal + "-captura-final.png"
        salida.command = ["sh", "-c", "mkdir -p \"$1\" && magick \"$2\" -crop \"$3\" +repage \"$4\" && wl-copy --type image/png < \"$4\" && notify-send -a Irokai \"$5\" \"$6\"",
                          "irokai", carpeta, png, Math.round(w) + "x" + Math.round(h) + "+" + Math.round(x) + "+" + Math.round(y), out,
                          guardar ? "Captura guardada" : "Captura copiada", guardar ? dest : "Pégala donde quieras (Ctrl+V)"]
        salida.running = true
    }
    Process { id: salida; onExited: (c) => { raiz.ocupado = false; raiz.ultimoCodigo = c } }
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
