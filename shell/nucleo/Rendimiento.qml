pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "../servicios/BateriaPc.js" as BP

// Decide si se pueden usar efectos caros (desenfoque, sombras, shaders).
// Se apagan con un juego a pantalla completa, con batería baja o si el usuario lo pide.
Singleton {
    readonly property bool pantallaCompleta: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.hasFullscreen : false
    readonly property bool bateriaBaja: UPower.onBattery && UPower.displayDevice && UPower.displayDevice.percentage < 0.2
    // Nivel de efectos de Irokai («irokai rendimiento» / modos juego y ahorro → ~/.local/state/irokai/.nivel): en «ligero»
    // también se apagan los efectos caros del escritorio, y cualquier cambio se ve al momento (el archivo se vigila)
    property string nivel: ""
    FileView { id: fNivel; path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/.nivel"
        watchChanges: true; printErrors: false
        onLoaded: { nivel = text().trim(); mirarDesenfoque() }
        onFileChanged: reload() }
    readonly property bool ahorro: Ajustes.a.efectos === "nunca" || (Ajustes.a.efectos === "auto" && (pantallaCompleta || bateriaBaja || nivel === "ligero"))
    readonly property bool efectos: !ahorro
    // ¿Hyprland desenfoca? (Irokai lo apaga en «ligero», «equilibrado», juego y ahorro). Sin desenfoque, el cristal
    // translúcido deja ver el texto de detrás: los paneles pasan a casi opacos.
    property bool desenfoqueHypr: true
    readonly property bool vidrio: efectos && desenfoqueHypr
    function mirarDesenfoque() { if (!blur.running) blur.running = true }
    Process {
        id: blur; running: true
        command: ["sh", "-c", "hyprctl getoption decoration:blur:enabled -j 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text); desenfoqueHyprSet(j.int !== 0 && j.bool !== false) } catch (e) {} } }
    }
    function desenfoqueHyprSet(v) { if (!desenfoquePausado) desenfoqueHypr = v }
    // Pausa del desenfoque con un panel abierto que tapa la pantalla (componentes/Panel.qml): Hyprland deja de desenfocar
    // en cada fotograma lo que hay debajo. Solo si estaba encendido; al cerrar se devuelve, salvo que mientras tanto algo
    // haya cambiado la configuración (modo juego, recarga): entonces se vuelve a leer. Si el shell muere con la pausa
    // puesta, al arrancar la quita (archivo .desenfoque-pausado).
    property bool desenfoquePausado: false
    property bool _pausaInvalida: false
    readonly property string _marca: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/.desenfoque-pausado"
    // Un solo proceso que aplica el ÚLTIMO estado pedido: con dos procesos sueltos (apagar y encender) muy seguidos podían
    // llegar al revés y el desenfoque se quedaba apagado para siempre (auditoría de robustez)
    property string _blurPedido: ""          // "" nada · "apagar" · "encender" · "releer"
    function tapar(si) {
        if (si && !desenfoquePausado && desenfoqueHypr && efectos) {
            desenfoquePausado = true; _pausaInvalida = false; _aplicarBlur("apagar")
        } else if (!si && desenfoquePausado) {
            desenfoquePausado = false; _aplicarBlur(_pausaInvalida ? "releer" : "encender")
        }
    }
    function _aplicarBlur(que) { _blurPedido = que; if (!aplicaBlur.running) _lanzarBlur() }
    function _lanzarBlur() {
        const que = _blurPedido; _blurPedido = ""
        if (!que) return
        aplicaBlur.command = que === "apagar"
            ? ["sh", "-c", "touch \"$1\"; hyprctl eval 'hl.config({ decoration = { blur = { enabled = false } } })' >/dev/null", "sh", _marca]
            : que === "encender"
            ? ["sh", "-c", "hyprctl eval 'hl.config({ decoration = { blur = { enabled = true } } })' >/dev/null; rm -f \"$1\"", "sh", _marca]
            : ["rm", "-f", _marca]
        aplicaBlur.running = true
        if (que === "releer") mirarDesenfoque()
    }
    Process { id: aplicaBlur; onExited: _lanzarBlur() }
    onNivelChanged: if (desenfoquePausado) _pausaInvalida = true
    Component.onCompleted: Quickshell.execDetached(["sh", "-c", "[ -f \"$1\" ] && hyprctl eval 'hl.config({ decoration = { blur = { enabled = true } } })' >/dev/null; rm -f \"$1\"", "sh", _marca])
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "configreloaded") { if (desenfoquePausado) _pausaInvalida = true; mirarDesenfoque() } } }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: mirarDesenfoque() }   // por si se cambió a mano (hyprctl eval)

    // Batería del portátil baja: aviso al 20, 10 y 5 % (BateriaPc.js). Solo con batería de portátil de verdad.
    property int _bateriaAvisada: 101
    Timer {
        interval: 30000; repeat: true; triggeredOnStart: true
        running: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent
        onTriggered: {
            const d = UPower.displayDevice
            const r = BP.revisar(Math.round(d.percentage * 100), UPower.onBattery, _bateriaAvisada, Math.round((d.timeToEmpty || 0) / 60))
            _bateriaAvisada = r.avisado
            if (r.aviso) Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", r.aviso.urgente ? "battery-empty" : "battery-caution",
                                                  "-u", r.aviso.urgente ? "critical" : "normal", r.aviso.titulo, r.aviso.texto])
        }
    }
}
