import QtQuick
import Quickshell
import Quickshell.Io
import "Traducir.js" as T

// sway (and forks that keep its IPC): "swaymsg subscribe" says when something changes and the tree is read again.
Scope {
    id: raiz
    readonly property bool miniaturas: false
    readonly property var monitors: ({ values: modelo.monitores })
    readonly property var workspaces: ({ values: modelo.espacios })
    readonly property var toplevels: ({ values: modelo.ventanas })
    readonly property var focusedMonitor: modelo.monitorEnfocado
    readonly property var focusedWorkspace: modelo.espacioEnfocado
    readonly property var activeToplevel: modelo.ventanaActiva
    property string teclado: ""
    signal evento(var e)
    Modelo { id: modelo }
    function monitorFor(s) { return s ? modelo.monitores.find(m => m.name === s.name) || null : null }
    function refrescar() { leer() }

    // the renames make sway announce a change, and the next read finds everything in place
    function poner(s) { modelo.aplicar(s); for (const [de, a] of T.swayRenombrar(s)) _orden("rename workspace " + de + " to " + a) }

    // While one read is running, further changes ask for just one more afterwards
    property bool _pendiente: false
    function leer() { if (arbol.running) _pendiente = true; else arbol.running = true }
    Timer { id: pronto; interval: 25; onTriggered: raiz.leer() }
    // titles can change many times a second (terminals with a spinner): at most twice a second
    Timer { id: titulo; interval: 500; onTriggered: raiz.leer() }
    Process {
        id: arbol; running: true
        command: ["sh", "-c", "swaymsg -r -t get_tree && printf '\\036' && swaymsg -r -t get_outputs"]
        stdout: StdioCollector { onStreamFinished: { const p = text.split("\x1e"); if (p.length === 2) try { raiz.poner(T.swayEscena(JSON.parse(p[0]), JSON.parse(p[1]))) } catch (e) { console.warn("sway:", e) } } }
        onExited: if (raiz._pendiente) { raiz._pendiente = false; pronto.restart() }
    }
    Process {
        id: avisos; running: true
        command: ["swaymsg", "-m", "-r", "-t", "subscribe", '["workspace","window","output","input"]']
        stdout: SplitParser { onRead: (l) => {
            let e; try { e = JSON.parse(l) } catch (x) { return }
            if (e.input) { if (e.change === "xkb_layout") { raiz.teclado = e.input.xkb_active_layout_name || ""; raiz.evento({ name: "activelayout", data: "sway," + raiz.teclado }) } return }
            if (e.change === "reload") raiz.evento({ name: "configreloaded", data: "" })
            if (e.change === "title") { if (!titulo.running) titulo.start() } else if (!pronto.running) pronto.start()
        } }
        onExited: otraVez.restart()
    }
    Timer { id: otraVez; interval: 2000; onTriggered: { avisos.running = true; raiz.leer() } }
    Connections { target: Quickshell; function onScreensChanged() { pronto.start() } }
    Process { running: true; command: ["swaymsg", "-r", "-t", "get_inputs"]
        stdout: StdioCollector { onStreamFinished: { try { const k = JSON.parse(text).find(i => i.type === "keyboard" && i.xkb_active_layout_name); if (k) raiz.teclado = k.xkb_active_layout_name } catch (e) {} } } }

    function _orden(o) { Quickshell.execDetached(["swaymsg", o]) }
    function _con(d) { return "[con_id=" + parseInt(d) + "] " }
    function _q(s) { return '"' + String(s).replace(/[\\"]/g, "") + '"' }
    function irEscritorio(e, m) {
        const foco = m && m.name ? "focus output " + _q(m.name) + "; " : ""
        if (e === "m+1") _orden(foco + "workspace next_on_output"); else if (e === "m-1") _orden(foco + "workspace prev_on_output")
        else _orden(foco + "workspace number " + parseInt(e))
    }
    function enfocar(d) {
        const v = _ventana(d), k = String(d), baldosa = v && !v.workspace && _flotaban[k] === false
        _orden(_con(d) + "focus" + (baldosa ? "; " + _con(d) + "floating disable" : "")); delete _flotaban[k]
    }
    function cerrar(d) { _orden(_con(d) + "kill") }
    function moverSinSeguir(ws, d) { _orden(_con(d) + "move container to workspace number " + parseInt(ws)) }
    function aPantalla(m, d) { _orden(_con(d) + "move container to output " + _q(m)) }
    // sway's own "minimised" is its scratchpad (Escena: no workspace). It leaves them floating: the ones that were tiled go back to the layout
    property var _flotaban: ({})
    property var _pila: []
    function _ventana(d) { return modelo.ventanas.find(x => x.address === String(d)) || null }
    function minimizar(d) {
        const v = _ventana(d); if (!v) return
        if (!v.workspace) { enfocar(d); return }
        _flotaban[v.address] = !!v.lastIpcObject.floating; _pila = _pila.filter(x => x !== v.address).concat([v.address]); _orden(_con(d) + "move scratchpad")
    }
    function restaurar() {
        const ms = modelo.ventanas.filter(v => !v.workspace).map(v => v.address), pila = _pila.filter(x => ms.indexOf(x) >= 0), d = pila.pop() || ms.pop()
        if (!d) return false
        enfocar(d); return true
    }
    function pantallas(si) { _orden("output * power " + (si ? "on" : "off")) }
    function siguienteTeclado() { _orden("input type:keyboard xkb_switch_layout next") }
    readonly property string salir: "swaymsg exit"
}
