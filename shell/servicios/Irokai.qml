pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Bridge to the Irokai CLI: all the logic (wallpapers, looks, modes…) lives there
Singleton {
    id: raiz
    // Irokai's folder (where bin/ and share/ are): the shell lives in <irokai>/shell
    readonly property string raizIrokai: Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")
    readonly property string share: raizIrokai + "/share"
    // full path: if the desktop started without ~/.local/bin in PATH (depends on how it was launched), "irokai" wasn't
    // found and NO button in the Centre did anything, silently ("Process failed to start … irokai")
    readonly property string bin: Quickshell.env("IROKAI_BIN")
        || (Quickshell.env("IROKAI_HOME") ? Quickshell.env("IROKAI_HOME") + "/bin/irokai" : Quickshell.env("HOME") + "/.local/bin/irokai")
    // A properly encoded local file URL: with "file://" + path, a name containing # or % (e.g. "fondo #2.png") didn't
    // load (# is a URL fragment) and the wallpaper came out black
    // Your picture (~/.face) if it exists, or "": every greeting and the lock screen asked for it even when missing and filled
    // the log with "Cannot open". Checked at startup and every 5 minutes.
    property string cara: ""
    // Temporary files for THIS Hyprland session (screenshots, visualiser): with a fixed name, a test desktop in another
    // Hyprland overwrote the real one's (as happened with the lock marker)
    readonly property string temporal: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/irokai-" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "sin-hyprland").slice(-24)
    Process { id: miraCara; command: ["test", "-f", Quickshell.env("HOME") + "/.face"]; running: true
        onExited: (c) => raiz.cara = c === 0 ? Quickshell.env("HOME") + "/.face" : "" }
    Timer { interval: 300000; repeat: true; running: true; onTriggered: miraCara.running = true }
    function url(ruta) {
        if (!ruta) return ""
        ruta = String(ruta); if (ruta.indexOf("file://") === 0) ruta = ruta.slice(7)
        return "file://" + encodeURI(ruta).replace(/#/g, "%23").replace(/\?/g, "%3F")
    }
    // path of a theme icon; if missing, the generic application one; if that's missing too, "" (and a glyph is drawn)
    function icono(nombre, generico) {
        if (nombre && nombre.indexOf("/") === 0) return url(nombre)
        const r = (nombre && Quickshell.iconPath(nombre, true)) || Quickshell.iconPath(generico || "application-x-executable", true) || ""
        return r.indexOf("/") === 0 ? url(r) : r      // some apps (kitty) give a bare path: without "file://" it didn't show
    }
    // if the program is missing (broken install), say so once at startup instead of buttons silently doing nothing
    Process {
        running: true
        command: ["test", "-x", raiz.bin]
        onExited: (codigo) => { if (codigo !== 0) aviso.start() }
    }
    Timer { id: aviso; interval: 4000; onTriggered: Avisos.mostrar("Irokai no encuentra su programa", "Los botones no funcionarán. Abre una terminal y escribe: " + raiz.raizIrokai + "/bin/irokai reparar", "error") }
    // Coming from Irokai 2? (there are Noctalia settings): only then does "Traer los widgets de Irokai 2" make sense
    property bool vieneDe2: false
    Process {
        running: true
        command: ["sh", "-c", "test -s \"${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml\""]
        onExited: (codigo) => raiz.vieneDe2 = codigo === 0
    }
    // IROKAI_AVISAR: if the command fails, "die" reports it with a notice (launched this way, nobody sees its output)
    function ejecutar(args) { Quickshell.execDetached(["env", "IROKAI_AVISAR=1", bin].concat(args)) }
    // "Auto tiling" wherever it comes from (Centre, quick settings, Ctrl+Z, a look). Only the quick-settings
    // button used to call "irokai _mosaico"; the Centre row changed the setting without touching the windows
    Connections { target: Ajustes; function onCambiado(k) { if (k === "mosaico" && !Ajustes.cargando) raiz.ejecutar(["_mosaico", Ajustes.a.mosaico ? "si" : "no"]) } }
    function enTerminal(args) { Quickshell.execDetached(["kitty", "--class", "irokai-terminal", "-e", bin].concat(args)) }
}
