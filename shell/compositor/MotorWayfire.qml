import QtQuick
import Quickshell
import Quickshell.Io
import "Traducir.js" as T

// Wayfire with its "ipc" and "ipc-rules" plugins on ("irokai compositor preparar wayfire" does it): share/wayfire_ipc.py
// says the whole scene on every change and passes on the actions. Its workspaces are a grid (3×3 by default), counted by rows.
Scope {
    id: raiz
    readonly property bool miniaturas: false
    readonly property bool exactos: true          // only the workspaces of the grid exist
    readonly property var monitors: ({ values: modelo.monitores })
    readonly property var workspaces: ({ values: modelo.espacios })
    readonly property var toplevels: ({ values: modelo.ventanas })
    readonly property var focusedMonitor: modelo.monitorEnfocado
    readonly property var focusedWorkspace: modelo.espacioEnfocado
    readonly property var activeToplevel: modelo.ventanaActiva
    property string teclado: ""
    signal evento(var e)
    readonly property string _raiz: Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")
    signal imposible()                            // no plugins: Escena goes back to the generic engine
    property var estado: ({ salidas: [], vistas: [], foco: null, teclado: {} })
    Modelo { id: modelo }
    function monitorFor(s) { return s ? modelo.monitores.find(m => m.name === s.name) || null : null }
    function refrescar() {}

    Process {
        id: canal; running: true; stdinEnabled: true
        command: ["python3", _raiz + "/share/wayfire_ipc.py"]
        stdout: SplitParser { onRead: (l) => {
            let e; try { e = JSON.parse(l) } catch (x) { return }
            raiz.estado = e; modelo.aplicar(T.wayfireEscena(e))
            const n = e.teclado.layout && e.teclado.layout !== "unknown" ? e.teclado.layout : "", antes = raiz.teclado; raiz.teclado = n
            if (antes && n && antes !== n) raiz.evento({ name: "activelayout", data: "wayfire," + n })
        } }
        onExited: (c) => { if (c === 3) raiz.imposible(); else otraVez.restart() }
    }
    Timer { id: otraVez; interval: 2000; onTriggered: canal.running = true }

    function _pide(metodo, datos) { canal.write(JSON.stringify({ method: metodo, data: datos }) + "\n") }
    function _salida(m) { return estado.salidas.find(s => s.name === m) || null }
    function irEscritorio(e, m) {
        const mon = m && m.name ? m : modelo.monitorEnfocado, a = mon && mon.activeWorkspace ? mon.activeWorkspace.id : 1, salto = e === "m+1" ? 1 : e === "m-1" ? -1 : 0
        const id = salto ? a + salto : parseInt(e), d = T.wayfireSitio(estado, id, salto && mon ? mon.name : ""); if (!d) return
        _pide("vswitch/set-workspace", d)
        // on another display: nothing in its IPC gives a display the focus, but a window there does
        const v = modelo.ventanas.filter(x => x.workspace && x.workspace.id === id).pop()
        if (v && v.monitor !== modelo.monitorEnfocado) _pide("window-rules/focus-view", { id: parseInt(v.address) })
    }
    // (focusing alone leaves the workspace where it is)
    function enfocar(d) {
        const v = modelo.ventanas.find(x => x.address === String(d))
        if (v && v.workspace && v.monitor && v.monitor.activeWorkspace !== v.workspace) irEscritorio(v.workspace.id, v.monitor)
        if (v && !v.workspace) _pide("wm-actions/set-minimized", { view_id: parseInt(d), state: false })
        _pide("window-rules/focus-view", { id: parseInt(d) })
    }
    function cerrar(d) { _pide("window-rules/close-view", { id: parseInt(d) }) }
    function moverSinSeguir(ws, d) {
        const p = T.wayfireSitio(estado, parseInt(ws), ""); if (!p) return
        p["view-id"] = parseInt(d); _pide("vswitch/send-view", p)
    }
    function aPantalla(m, d) { const s = _salida(m); if (s) _pide("window-rules/configure-view", { id: parseInt(d), output_id: s.id }) }
    function minimizar(d) {
        const v = estado.vistas.find(x => x.id === parseInt(d)); if (!v) return
        if (!v.minimized) _ultima = v.id
        _pide("wm-actions/set-minimized", { view_id: v.id, state: !v.minimized })
    }
    property int _ultima: -1
    function restaurar() {
        const ms = estado.vistas.filter(v => v.minimized), v = ms.find(x => x.id === _ultima) || ms[ms.length - 1]; if (!v) return false
        enfocar(v.id); return true
    }
    function pantallas(si) { Quickshell.execDetached(["python3", _raiz + "/share/wayland_directo.py", "pantallas", si ? "on" : "off"]) }
    function siguienteTeclado() {
        const t = estado.teclado, n = (t["possible-layouts"] || []).length
        if (n > 1) _pide("wayfire/set-keyboard-state", { "layout-index": ((t["layout-index"] || 0) + 1) % n })
    }
    readonly property string salir: "loginctl terminate-session \"$XDG_SESSION_ID\""
}
