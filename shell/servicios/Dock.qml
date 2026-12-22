pragma Singleton
import QtQuick
import Quickshell
import "../compositor"
import "../nucleo"

// Dock apps: pinned ones (in order) + open unpinned ones. Each entry groups its windows.
Singleton {
    id: raiz
    readonly property var fijadas: Ajustes.a.dockFijados
    // classes of the open apps, each one once, by name
    function clasesAbiertas() { return Array.from(new Set(Escena.toplevels.values.map(v => clase(v)).filter(Boolean))).sort() }
    function clase(v) { return (v.wayland && v.wayland.appId) || (v.lastIpcObject && v.lastIpcObject.class) || "" }
    function mismaApp(id, c) {
        if (!id || !c) return false
        const a = id.toLowerCase(), b = c.toLowerCase()
        if (a === b || a.endsWith("." + b) || b.endsWith("." + a)) return true
        const e = DesktopEntries.heuristicLookup(c)
        return e !== null && e.id.toLowerCase() === a
    }
    readonly property var entradas: {
        const vs = Escena.toplevels.values
        const apps = DesktopEntries.applications.values   // (to recompute when an app is installed or removed)
        // Pinned apps that are no longer installed (and have no windows) don't leave an empty slot in the dock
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
    // What the dock's Repeater sees: ids only, and it only changes when an app comes or goes (or the order changes). Opening
    // an app triggers several Hyprland events in a row (new window, class, title…), and each one used to rebuild every icon.
    property var ids: []
    readonly property var porId: { const m = {}; for (const e of entradas) m[e.id] = e; return m }
    onEntradasChanged: { const n = entradas.map(e => e.id); if (n.join("\n") !== ids.join("\n")) ids = n }
    Component.onCompleted: ids = entradas.map(e => e.id)
    // Notifications of each app since you last had it in front (only this session's: the history keeps old ones)
    readonly property double arranque: Date.now()
    property var vistaEn: ({})
    property string delante: ""
    function idDe(c) { return c ? ids.find(i => mismaApp(i, c)) || "" : "" }
    readonly property var avisos: {
        const m = {}; if (!Ajustes.a.dockAvisos) return m
        for (const n of Notificaciones.lista) {
            if (n.hora <= arranque) break                  // (newest first)
            const id = idDe(n.entrada) || idDe(n.app)
            if (id && id !== delante && n.hora > (vistaEn[id] || 0)) m[id] = (m[id] || 0) + 1
        }
        return m
    }
    Connections {
        target: Escena
        function onActiveToplevelChanged() {
            const v = Escena.activeToplevel, id = v ? raiz.idDe(raiz.clase(v)) : ""; if (id === raiz.delante) return
            const m = Object.assign({}, raiz.vistaEn); if (id) m[id] = Date.now(); if (raiz.delante) m[raiz.delante] = Date.now()
            raiz.vistaEn = m; raiz.delante = id
        }
    }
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
    // Wheel over an icon: next or previous window of that app
    function recorrer(e, dir) {
        const n = e.ventanas.length; if (!n) return
        const i = e.ventanas.indexOf(Escena.activeToplevel)
        Hypr.enfocar(e.ventanas[i < 0 ? 0 : (i + dir + n) % n].address)
    }
    // Click: no windows → launch; one → focus (or minimise if already focused); several → cycle
    function pulsar(e) {
        if (!e.ventanas.length) { const d = DesktopEntries.heuristicLookup(e.id); if (d) Apps.abrir(d); return }
        // the active window only counts if it's on the workspace in view: on an empty workspace Hyprland still reports
        // the last one (kitty on 4 while you're on 1), and clicking kitty minimised it instead of taking you there
        const a = Escena.activeToplevel, ws = Escena.focusedWorkspace
        const activa = a && a.workspace && ws && a.workspace.id === ws.id ? a : null
        const i = activa ? e.ventanas.indexOf(activa) : -1
        const v = e.ventanas[(i + 1) % e.ventanas.length]
        if (e.ventanas.length === 1 && i === 0) { Hypr.minimizar(v.address); return }
        Hypr.enfocar(v.address)
    }
}
