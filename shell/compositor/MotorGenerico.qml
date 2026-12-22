import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.WindowManager
import "Traducir.js" as T

// Any other compositor with layer-shell (labwc, COSMIC, Wayfire without its IPC…): only the standard protocols. Windows come from
// wlr-foreign-toplevel and workspaces, when offered, from ext-workspace.
Scope {
    id: raiz
    readonly property bool miniaturas: false
    readonly property bool exactos: true          // no protocol creates workspaces: only the ones there are
    readonly property bool mueve: false           // …nor moves a window to another one
    readonly property var monitors: ({ values: modelo.monitores })
    readonly property var workspaces: ({ values: modelo.espacios })
    readonly property var toplevels: ({ values: modelo.ventanas })
    readonly property var focusedMonitor: modelo.monitorEnfocado
    readonly property var focusedWorkspace: modelo.espacioEnfocado
    readonly property var activeToplevel: modelo.ventanaActiva
    property string teclado: ""
    signal evento(var e)
    readonly property string _raiz: Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")
    Modelo { id: modelo }
    function monitorFor(s) { return s ? modelo.monitores.find(m => m.name === s.name) || null : null }
    function refrescar() { pronto.start() }

    // a number for each toplevel (they have none): same object, same number
    // (inside a plain object: "foto" is a binding and numbering from it must not notify, or it would loop)
    readonly property var _reg: ({ n: 0, lista: [] })            // lista: [{t, n}]
    function _num(t) { let x = _reg.lista.find(y => y.t === t); if (!x) { x = { t: t, n: String(++_reg.n) }; _reg.lista.push(x) } return x.n }
    function _de(d) { const x = _reg.lista.find(y => y.n === String(d)); return x ? x.t : null }
    property var _sets: ({})
    property var _donde: ({})                     // window → workspace where it was last seen
    // reading everything inside one binding is what makes it update by itself
    readonly property var foto: {
        const tops = ToplevelManager.toplevels.values.map(t => ({ address: _num(t), title: t.title, clase: t.appId, pantalla: t.screens.length ? t.screens[0].name : "", minimizada: t.minimized, completa: t.fullscreen, activa: t === ToplevelManager.activeToplevel }))
        const grupos = {}, sets = {}
        for (const s of Quickshell.screens) {
            const p = WindowManager.screenProjection(s)
            grupos[s.name] = (p ? p.windowsets : []).filter(w => w.shouldDisplay).map((w, i) => { const c = w.id || w.name || String(i); sets[c] = w; return { clave: c, name: w.name, activo: w.active, urgente: w.urgent } })
        }
        return { pantallas: Quickshell.screens.map(s => ({ name: s.name, x: s.x, y: s.y, width: s.width, height: s.height, scale: s.devicePixelRatio, model: s.model })), grupos: grupos, tops: tops, sets: sets }
    }
    onFotoChanged: { pronto.start(); firme.restart() }
    Timer { id: firme; interval: 350; onTriggered: { raiz._donde = T.genericaRecordar(raiz._donde, raiz.foto.grupos, raiz.foto.tops, true); pronto.start() } }
    Component.onCompleted: pronto.start()
    Timer { id: pronto; interval: 16; onTriggered: {
        const f = raiz.foto, vivos = ToplevelManager.toplevels.values, s = {}
        raiz._reg.lista = raiz._reg.lista.filter(x => vivos.indexOf(x.t) >= 0); for (const x of raiz._reg.lista) s[x.n] = x.t
        raiz._sets = f.sets; modelo.superficies = s
        raiz._donde = T.genericaRecordar(raiz._donde, f.grupos, f.tops, false)
        modelo.aplicar(T.genericaEscena(f.pantallas, f.grupos, f.tops, raiz._donde))
    } }
    function irEscritorio(e, m) {
        const mon = m && m.name ? m : modelo.monitorEnfocado, vs = modelo.espacios.filter(w => w.monitor === mon)
        let w
        if (e === "m+1" || e === "m-1") w = vs[vs.indexOf(mon ? mon.activeWorkspace : null) + (e === "m+1" ? 1 : -1)]
        else w = modelo.espacios.find(x => x.id === e)
        const s = w ? _sets[w.origen] : null
        if (s && s.canActivate) s.activate()
    }
    function enfocar(d) { const t = _de(d); if (t) t.activate() }
    function cerrar(d) { const t = _de(d); if (t) t.close() }
    function minimizar(d) { const t = _de(d); if (t) t.minimized = !t.minimized }
    function restaurar() { const m = ToplevelManager.toplevels.values.filter(t => t.minimized); if (m.length) m[m.length - 1].activate(); return m.length > 0 }
    function moverSinSeguir(ws, d) {}
    function aPantalla(m, d) {}
    function pantallas(si) { Quickshell.execDetached(["python3", _raiz + "/share/wayland_directo.py", "pantallas", si ? "on" : "off"]) }
    function siguienteTeclado() {}
    readonly property string salir: Quickshell.env("LABWC_PID") ? "labwc --exit" : "loginctl terminate-session \"$XDG_SESSION_ID\""
}
