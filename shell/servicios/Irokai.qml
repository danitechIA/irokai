pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Puente con el CLI de Irokai: toda la lógica (fondos, estéticas, modos…) sigue allí
Singleton {
    id: raiz
    // La carpeta de Irokai (donde están bin/ y share/): el shell vive en <irokai>/shell
    readonly property string raizIrokai: Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")
    readonly property string share: raizIrokai + "/share"
    // con ruta completa: si el escritorio arrancaba sin ~/.local/bin en el PATH (según cómo se lanzara), «irokai» no se
    // encontraba y NINGÚN botón del Centro hacía nada, sin avisar (pasó el 02/12: «Process failed to start … irokai»)
    readonly property string bin: Quickshell.env("IROKAI_BIN")
        || (Quickshell.env("IROKAI_HOME") ? Quickshell.env("IROKAI_HOME") + "/bin/irokai" : Quickshell.env("HOME") + "/.local/bin/irokai")
    // URL de un archivo local, bien codificada: con «"file://" + ruta», un nombre con # o % (p. ej. «fondo #2.png») no se
    // cargaba (# es un fragmento de URL) y el fondo salía negro
    // Tu foto (~/.face) si existe, o "": cada saludo y la pantalla de bloqueo la pedían aunque no estuviera y llenaban el
    // registro de «Cannot open» (auditoría de robustez, 05/12/2026). Se mira al arrancar y cada 5 minutos.
    property string cara: ""
    // Temporales de ESTA sesión de Hyprland (capturas, visualizador): con un nombre fijo, un escritorio de pruebas en otro
    // Hyprland pisaba los del de verdad (como pasó con la marca del bloqueo; auditoría de robustez, 05/12/2026)
    readonly property string temporal: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/irokai-" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "sin-hyprland").slice(-24)
    Process { id: miraCara; command: ["test", "-f", Quickshell.env("HOME") + "/.face"]; running: true
        onExited: (c) => raiz.cara = c === 0 ? Quickshell.env("HOME") + "/.face" : "" }
    Timer { interval: 300000; repeat: true; running: true; onTriggered: miraCara.running = true }
    function url(ruta) {
        if (!ruta) return ""
        ruta = String(ruta); if (ruta.indexOf("file://") === 0) ruta = ruta.slice(7)
        return "file://" + encodeURI(ruta).replace(/#/g, "%23").replace(/\?/g, "%3F")
    }
    // ruta de un icono del tema; si no existe, el genérico de aplicación; si tampoco, "" (y se pinta un glifo)
    function icono(nombre, generico) {
        if (nombre && nombre.indexOf("/") === 0) return url(nombre)
        const r = (nombre && Quickshell.iconPath(nombre, true)) || Quickshell.iconPath(generico || "application-x-executable", true) || ""
        return r.indexOf("/") === 0 ? url(r) : r      // algunas apps (kitty) dan una ruta suelta: sin «file://» no se veía
    }
    // si falta el programa (instalación rota), dilo una vez al arrancar en vez de que los botones no hagan nada
    Process {
        running: true
        command: ["test", "-x", raiz.bin]
        onExited: (codigo) => { if (codigo !== 0) aviso.start() }
    }
    Timer { id: aviso; interval: 4000; onTriggered: Avisos.mostrar("Irokai no encuentra su programa", "Los botones no funcionarán. Abre una terminal y escribe: " + raiz.raizIrokai + "/bin/irokai reparar", "error") }
    // ¿Viene de Irokai 2? (hay ajustes de Noctalia): solo entonces tiene sentido «Traer los widgets de Irokai 2»
    property bool vieneDe2: false
    Process {
        running: true
        command: ["sh", "-c", "test -s \"${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml\""]
        onExited: (codigo) => raiz.vieneDe2 = codigo === 0
    }
    // IROKAI_AVISAR: si la orden falla, «die» lo dice con un aviso (lanzada así nadie ve su salida)
    function ejecutar(args) { Quickshell.execDetached(["env", "IROKAI_AVISAR=1", bin].concat(args)) }
    // «Mosaico automático» venga de donde venga (Centro, ajustes rápidos, Ctrl+Z, un look): antes solo el botón de los
    // ajustes rápidos llamaba a «irokai _mosaico» y la fila del Centro cambiaba el ajuste sin tocar las ventanas
    Connections { target: Ajustes; function onCambiado(k) { if (k === "mosaico" && !Ajustes.cargando) raiz.ejecutar(["_mosaico", Ajustes.a.mosaico ? "si" : "no"]) } }
    function enTerminal(args) { Quickshell.execDetached(["kitty", "--class", "irokai-terminal", "-e", bin].concat(args)) }
}
