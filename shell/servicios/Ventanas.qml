pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
import "../nucleo"

// App switching with Super+Tab (like Cmd+Tab on macOS): open apps from most to least recent.
// Super+Tab opens the switcher already on the previous app; more Tab (or Super+Shift+Tab) moves forward (or back); releasing Super goes there.
Singleton {
    id: raiz
    // window addresses, most recently focused first (tracked live, without asking Hyprland)
    property var historial: []
    Connections {
        target: Escena
        function onActiveToplevelChanged() {
            const v = Escena.activeToplevel; if (!v || !v.address) return
            const h = raiz.historial.filter(a => a !== v.address); h.unshift(v.address)
            raiz.historial = h.slice(0, 60)
        }
    }
    // [{clave (stable: the window's address or the app's class), id, nombre, icono, ventana (most recent), n (window count)}], active app first
    readonly property var apps: {
        const actual = Escena.focusedWorkspace
        const vs = Escena.toplevels.values.filter(v => Dock.clase(v) && !(v.workspace && v.workspace.name && v.workspace.name.startsWith("special:"))
                                                       && (!Ajustes.a.cambiadorEscritorio || v.workspace === actual))
        const porVentana = Ajustes.a.cambiadorModo === "ventanas"
        const orden = (v) => { const i = historial.indexOf(v.address); return i < 0 ? 1000 : i }
        const ordenadas = vs.slice().sort((a, b) => orden(a) - orden(b))
        const r = []
        for (const v of ordenadas) {
            const c = Dock.clase(v)
            const ya = porVentana ? null : r.find(e => e.clase === c)
            if (ya) { ya.n++; continue }
            const d = DesktopEntries.heuristicLookup(c)
            r.push({ clave: porVentana ? v.address : c, clase: c, id: d ? d.id : c, nombre: d ? d.name : Apps.nombre(c), icono: d ? d.icon : c, ventana: v, titulo: v.title || "", n: 1 })
        }
        return r
    }
    property int paso: 0
    // The choice follows its app, not its position: one that opens or closes with the switcher open doesn't change where you're going
    property string elegida: ""
    function elegir(i) { paso = i; elegida = apps[i] ? apps[i].clave : "" }
    onAppsChanged: {
        if (Paneles.abierto !== "cambiador" || !elegida) return
        const i = apps.findIndex(a => a.clave === elegida)
        if (i < 0) elegir(Math.max(0, Math.min(paso, apps.length - 1))); else if (i !== paso) paso = i
    }
    function enVista(e) { const f = Escena.focusedWorkspace; return !!(e && e.ventana && e.ventana.workspace && f && e.ventana.workspace.id === f.id) }
    function siguiente() {
        // the first app is the one in front… unless the workspace in view has none of its windows (empty workspace):
        // then Super+Tab goes to the first one (the last app used), not the second
        if (Paneles.abierto !== "cambiador") { elegir(apps.length > 1 && enVista(apps[0]) ? 1 : 0); Paneles.abrir("cambiador", "") }
        else elegir(apps.length ? (paso + 1) % apps.length : 0)
    }
    function anterior() {
        if (Paneles.abierto !== "cambiador") { elegir(apps.length ? apps.length - 1 : 0); Paneles.abrir("cambiador", "") }
        else elegir(apps.length ? (paso - 1 + apps.length) % apps.length : 0)
    }
    function ir(i) {
        const e = apps[i]; Paneles.cerrar()
        if (e && e.ventana) Hypr.enfocarTrasPanel(e.ventana.address)
    }
    IpcHandler {
        target: "cambiador"
        function siguiente(): void { raiz.siguiente() }
        function anterior(): void { raiz.anterior() }
        function soltar(): void { if (Paneles.abierto === "cambiador") raiz.ir(raiz.paso) }
    }
}
