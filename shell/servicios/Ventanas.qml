pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../nucleo"

// Cambiar de app con Super+Tab (como Cmd+Tab en macOS): apps abiertas de la más reciente a la más antigua.
// Super+Tab abre el cambiador ya en la app anterior; más Tab (o Super+Shift+Tab) avanza (o vuelve); al soltar Super, va a esa app.
Singleton {
    id: raiz
    // direcciones de ventana, la última enfocada primero (se anota en vivo, sin preguntar a Hyprland)
    property var historial: []
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const v = Hyprland.activeToplevel; if (!v || !v.address) return
            const h = raiz.historial.filter(a => a !== v.address); h.unshift(v.address)
            raiz.historial = h.slice(0, 60)
        }
    }
    // [{id, nombre, icono, ventana (la más reciente), n (cuántas ventanas)}], la app activa primero
    readonly property var apps: {
        const actual = Hyprland.focusedWorkspace
        const vs = Hyprland.toplevels.values.filter(v => Dock.clase(v) && !(v.workspace && v.workspace.name && v.workspace.name.startsWith("special:"))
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
            r.push({ clase: c, id: d ? d.id : c, nombre: d ? d.name : c, icono: d ? d.icon : c, ventana: v, titulo: v.title || "", n: 1 })
        }
        return r
    }
    property int paso: 0
    function siguiente() {
        if (Paneles.abierto !== "cambiador") { paso = apps.length > 1 ? 1 : 0; Paneles.abrir("cambiador", "") }
        else paso = apps.length ? (paso + 1) % apps.length : 0
    }
    function anterior() {
        if (Paneles.abierto !== "cambiador") { paso = apps.length ? apps.length - 1 : 0; Paneles.abrir("cambiador", "") }
        else paso = apps.length ? (paso - 1 + apps.length) % apps.length : 0
    }
    function ir(i) {
        const e = apps[i]; Paneles.cerrar()
        if (e && e.ventana) Hypr.enfocar(e.ventana.address)
    }
    IpcHandler {
        target: "cambiador"
        function siguiente(): void { raiz.siguiente() }
        function anterior(): void { raiz.anterior() }
        function soltar(): void { if (Paneles.abierto === "cambiador") raiz.ir(raiz.paso) }
    }
}
