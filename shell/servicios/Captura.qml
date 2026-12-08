pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../nucleo"

// Captura con editor: congela la pantalla enfocada (grim), abre el editor encima y exporta la zona elegida con lo dibujado.
// IPC: captura editar | pantalla (sin editor, a archivo y portapapeles)
Singleton {
    id: raiz
    readonly property string tmp: Irokai.temporal + "-captura.png"
    property string monitor: ""        // la pantalla congelada
    property int version: 0           // para que la imagen se vuelva a leer
    property bool ocupado: false
    // la carpeta de imágenes del sistema (xdg-user-dir: ~/Imágenes en español, ~/Pictures en inglés…); antes siempre
    // ~/Imágenes, que en un sistema en inglés no existe
    property string carpeta: Quickshell.env("HOME") + "/Imágenes/Capturas"
    Process { running: true; command: ["sh", "-c", 'd="$(xdg-user-dir PICTURES 2>/dev/null)"; { [ -n "$d" ] && [ "$d" != "$HOME" ]; } || d="$HOME/Imágenes"; [ -d "$d" ] || { [ -d "$HOME/Pictures" ] && d="$HOME/Pictures"; }; printf %s "$d/Capturas"']
        stdout: StdioCollector { onStreamFinished: if (text.trim()) raiz.carpeta = text.trim() } }

    function editar() {
        if (ocupado || congelar.running || Paneles.abierto === "captura") return   // (otra vez con el editor abierto: nada)
        // el panel abierto (Centro, ajustes rápidos, lanzador…) NO se cierra antes: sale en la captura. Antes se cerraba
        // y no había forma de capturar los menús de Irokai; al abrirse el editor encima ya se cierra solo
        monitor = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        congelar.command = ["sh", "-c", "sleep 0.05; grim " + (monitor ? "-o '" + monitor + "' " : "") + "'" + tmp + "'"]
        congelar.running = true
    }
    Process {
        id: congelar
        onExited: (codigo) => { if (codigo === 0) { raiz.version++; Paneles.abrir("captura", "") }
                                else Quickshell.execDetached(["notify-send", "-a", "Irokai", "No se pudo capturar la pantalla"]) }
    }
    // recorta lo exportado (a tamaño nativo) y lo copia y/o guarda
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
    signal pedirExportar(real x, real y, real w, real h, bool guardar)   // para pruebas sin ratón
    IpcHandler {
        target: "captura"
        function editar(): void { raiz.editar() }
        // pruebas: zona en píxeles lógicos, con un rectángulo dibujado; guarda en ~/Imágenes/Capturas
        function probar(x: real, y: real, w: real, h: real): void { raiz.pedirExportar(x, y, w, h, true) }
        function estado(): string { return raiz.ocupado ? "ocupado" : Paneles.abierto === "captura" ? "editando" : "libre" }
    }
}
