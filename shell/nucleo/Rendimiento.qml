pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
import Quickshell.Services.UPower
import "../servicios/BateriaPc.js" as BP

// Decides whether expensive effects (blur, shadows, shaders) can be used.
// They're turned off with a full-screen game, low battery, or when the user asks.
Singleton {
    readonly property bool pantallaCompleta: Escena.focusedWorkspace ? Escena.focusedWorkspace.hasFullscreen : false
    readonly property bool bateriaBaja: UPower.onBattery && UPower.displayDevice && UPower.displayDevice.percentage < 0.2
    // Irokai's effects level ("irokai rendimiento" / game and power-saving modes → ~/.local/state/irokai/.nivel): "ligero"
    // also turns off the desktop's expensive effects, and any change shows up immediately (the file is watched)
    property string nivel: ""
    ArchivoEstado { nombre: ".nivel"; onLoaded: { nivel = text().trim(); mirarDesenfoque() } }
    readonly property bool ahorro: Ajustes.a.efectos === "nunca" || (Ajustes.a.efectos === "auto" && (pantallaCompleta || bateriaBaja || nivel === "ligero"))
    readonly property bool efectos: !ahorro
    // Is Hyprland blurring? (Irokai turns it off in "ligero", "equilibrado", game and power saving.) Without blur, the
    // translucent glass shows the text behind it, so panels go almost opaque.
    property bool desenfoqueHypr: true
    // vidrio: the compositor blurs behind the bar, dock and notifications. niri, sway and labwc do not, and over a busy wallpaper
    // the translucent glass could not be read: there they go almost opaque.
    // vidrioPanel: panels blur by themselves with a capture (componentes/Panel.qml), so they keep their glass everywhere.
    readonly property bool vidrio: vidrioPanel && Escena.hyprland
    readonly property bool vidrioPanel: efectos && desenfoqueHypr
    function mirarDesenfoque() { if (Escena.hyprland && !blur.running) blur.running = true }
    Process {
        id: blur; running: Escena.hyprland
        command: ["sh", "-c", "hyprctl getoption decoration:blur:enabled -j 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text); desenfoqueHyprSet(j.int !== 0 && j.bool !== false) } catch (e) {} } }
    }
    function desenfoqueHyprSet(v) { if (!desenfoquePausado) desenfoqueHypr = v }
    // Blur pause while a panel covers the screen (componentes/Panel.qml): Hyprland stops re-blurring what's underneath
    // on every frame. Only if blur was on; on close it's restored, unless something changed the config in the meantime
    // (game mode, a reload), in which case it's read again. If the shell dies with the pause active, it's
    // cleared at startup (.desenfoque-pausado file).
    property bool desenfoquePausado: false
    property bool _pausaInvalida: false
    readonly property string _marca: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/.desenfoque-pausado"
    // A single process applies the LATEST requested state: two separate processes (off, then on) in quick succession
    // could land in reverse order and leave blur off for good
    property string _blurPedido: ""          // "" nothing · "apagar" · "encender" · "releer"
    function tapar(si) {
        if (!Escena.hyprland) return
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
    Component.onCompleted: if (Escena.hyprland) Quickshell.execDetached(["sh", "-c", "[ -f \"$1\" ] && hyprctl eval 'hl.config({ decoration = { blur = { enabled = true } } })' >/dev/null; rm -f \"$1\"", "sh", _marca])
    Connections { target: Escena; function onRawEvent(e) { if (e.name === "configreloaded") { if (desenfoquePausado) _pausaInvalida = true; mirarDesenfoque() } } }
    Timer { interval: 60000; running: Escena.hyprland; repeat: true; onTriggered: mirarDesenfoque() }   // in case it was changed by hand (hyprctl eval)

    // Low laptop battery: notice at 20, 10 and 5 % (BateriaPc.js). Only with a real laptop battery.
    property int _bateriaAvisada: 101
    signal pideAhorro()                      // (Irokai.qml turns it on: the CLI lives there)
    property bool enModoAhorro: false        // already on: the notice doesn't offer it
    Timer {
        interval: 30000; repeat: true; triggeredOnStart: true
        running: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent
        onTriggered: {
            const d = UPower.displayDevice
            const r = BP.revisar(Math.round(d.percentage * 100), UPower.onBattery, _bateriaAvisada, Math.round((d.timeToEmpty || 0) / 60))
            _bateriaAvisada = r.avisado
            if (r.aviso) Avisador.avisar(600, ["-i", r.aviso.urgente ? "battery-empty" : "battery-caution", "-u", r.aviso.urgente ? "critical" : "normal"],
                                         enModoAhorro ? "" : Idioma.t("Modo ahorro"), Idioma.t(r.aviso.titulo), Idioma.partes(r.aviso.texto), () => pideAhorro())
        }
    }
}
