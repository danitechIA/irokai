import QtQuick
import Quickshell
import Quickshell.Io
import "Traducir.js" as T

// niri: its event stream (JSON over $NIRI_SOCKET) keeps the state; actions go through "niri msg".
Scope {
    id: raiz
    readonly property bool miniaturas: false
    readonly property bool exactos: true          // niri keeps one empty workspace at the end; past it there's nothing to go to
    readonly property var monitors: ({ values: modelo.monitores })
    readonly property var workspaces: ({ values: modelo.espacios })
    readonly property var toplevels: ({ values: modelo.ventanas })
    readonly property var focusedMonitor: modelo.monitorEnfocado
    readonly property var focusedWorkspace: modelo.espacioEnfocado
    readonly property var activeToplevel: modelo.ventanaActiva
    property string teclado: ""
    signal evento(var e)
    property var estado: T.niriInicio()
    Modelo { id: modelo }
    function monitorFor(s) { return s ? modelo.monitores.find(m => m.name === s.name) || null : null }
    function refrescar() { salidas.running = true }

    // several events come together (open + focus + layout): one update for all of them
    Timer { id: pronto; interval: 12; onTriggered: modelo.aplicar(T.niriEscena(raiz.estado)) }
    Socket {
        id: flujo
        path: Quickshell.env("NIRI_SOCKET") || ""; connected: path !== ""
        onConnectionStateChanged: { if (connected) { write('"EventStream"\n'); flush() } else otraVez.restart() }
        parser: SplitParser { onRead: (l) => {
            let ev; try { ev = JSON.parse(l) } catch (e) { return }
            const r = T.niriEvento(raiz.estado, ev)
            if (r === "escena") pronto.start()
            else if (r === "teclado") { const n = raiz.estado.teclados[raiz.estado.teclado] || "", antes = raiz.teclado; raiz.teclado = n
                if (antes && antes !== n) raiz.evento({ name: "activelayout", data: "niri," + n }) }
            if (ev.ConfigLoaded) { salidas.running = true; raiz.evento({ name: "configreloaded", data: "" }) }
        } }
    }
    Timer { id: otraVez; interval: 2000; onTriggered: flujo.connected = true }
    // displays aren't in the stream: asked at start and whenever one is plugged in, removed or changes
    Process { id: salidas; running: true; command: ["niri", "msg", "-j", "outputs"]
        stdout: StdioCollector { onStreamFinished: { try { raiz.estado.salidas = JSON.parse(text); pronto.start() } catch (e) {} } } }
    Connections { target: Quickshell; function onScreensChanged() { salidas.running = true } }

    function _accion(...a) { Quickshell.execDetached(["niri", "msg", "action"].concat(a.map(String))) }
    // workspaces go by position on the focused display, so that display gets the focus first
    function _enPantalla(m, resto) {
        Quickshell.execDetached(["sh", "-c", (m ? "niri msg action focus-monitor \"$1\"; " : "") + "shift; niri msg action \"$@\"", "sh", m || ""].concat(resto.map(String)))
    }
    function irEscritorio(e, m) {
        if (e === "m+1") _enPantalla(m ? m.name : "", ["focus-workspace-down"])
        else if (e === "m-1") _enPantalla(m ? m.name : "", ["focus-workspace-up"])
        else { const i = Math.floor((e - 1) / 10), d = T.ordenar(modelo.monitores.map(x => ({ name: x.name, x: x.lastIpcObject.x, y: x.lastIpcObject.y })))[i]
               _enPantalla(d ? d.name : "", ["focus-workspace", (e - 1) % 10 + 1]) }
    }
    function enfocar(d) { _accion("focus-window", "--id", d) }
    function cerrar(d) { _accion("close-window", "--id", d) }
    function moverSinSeguir(ws, d) { _accion("move-window-to-workspace", "--window-id", d, "--focus", "false", (ws - 1) % 10 + 1) }
    function aPantalla(m, d) { _accion("move-window-to-monitor", "--id", d, m) }
    function pantallas(si) { _accion(si ? "power-on-monitors" : "power-off-monitors") }
    function siguienteTeclado() { _accion("switch-layout", "next") }
    readonly property string salir: "niri msg action quit -s"
}
