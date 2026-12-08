pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../nucleo"

// Apps del dock: las fijadas (en orden) + las abiertas sin fijar. Cada entrada agrupa sus ventanas.
Singleton {
    id: raiz
    readonly property var fijadas: Ajustes.a.dockFijados
    function clase(v) { return (v.wayland && v.wayland.appId) || (v.lastIpcObject && v.lastIpcObject.class) || "" }
    function mismaApp(id, c) {
        if (!id || !c) return false
        const a = id.toLowerCase(), b = c.toLowerCase()
        if (a === b || a.endsWith("." + b) || b.endsWith("." + a)) return true
        const e = DesktopEntries.heuristicLookup(c)
        return e !== null && e.id.toLowerCase() === a
    }
    readonly property var entradas: {
        const vs = Hyprland.toplevels.values
        const apps = DesktopEntries.applications.values   // (para recalcular cuando se instala o quita una app)
        // Las fijadas que ya no están instaladas (y no tienen ventanas) no dejan un hueco vacío en el dock
        const r = fijadas.map(id => ({ id: id, fijada: true, ventanas: vs.filter(v => mismaApp(id, clase(v))) }))
                         .filter(e => e.ventanas.length > 0 || apps.length === 0 || DesktopEntries.heuristicLookup(e.id) !== null)
        for (const v of vs) {
            const c = clase(v); if (!c) continue
            if (r.some(e => mismaApp(e.id, c))) continue
            const e = DesktopEntries.heuristicLookup(c)
            r.push({ id: e ? e.id : c, fijada: false, ventanas: vs.filter(w => clase(w) === c) })
        }
        return r
    }
    // Lo que ve el Repeater del dock: solo los ids, y solo cambia si entra o sale una app (o cambia el orden). Al abrir una app
    // llegan varios avisos de Hyprland seguidos (ventana nueva, clase, título…) y antes cada uno rehacía todos los iconos.
    property var ids: []
    readonly property var porId: { const m = {}; for (const e of entradas) m[e.id] = e; return m }
    onEntradasChanged: { const n = entradas.map(e => e.id); if (n.join("\n") !== ids.join("\n")) ids = n }
    Component.onCompleted: ids = entradas.map(e => e.id)
    function alternarFijada(id) {
        const f = fijadas.slice(); const i = f.indexOf(id)
        if (i >= 0) f.splice(i, 1); else f.push(id)
        Ajustes.a.dockFijados = f; Ajustes.guardar()
    }
    function mover(id, delta) {
        const f = fijadas.slice(); const i = f.indexOf(id); const j = i + delta
        if (i < 0 || j < 0 || j >= f.length) return
        f.splice(j, 0, f.splice(i, 1)[0]); Ajustes.a.dockFijados = f; Ajustes.guardar()
    }
    // Clic: sin ventanas → abrir; con una → enfocar (o minimizar si ya lo está); con varias → ir rotando
    function pulsar(e) {
        if (!e.ventanas.length) { const d = DesktopEntries.heuristicLookup(e.id); if (d) Apps.abrir(d); return }
        const activa = Hyprland.activeToplevel
        const i = e.ventanas.indexOf(activa)
        const v = e.ventanas[(i + 1) % e.ventanas.length]
        if (e.ventanas.length === 1 && i === 0) { Quickshell.execDetached([Irokai.bin, "minimizar"]); return }
        Hypr.enfocar(v.address)
    }
}
