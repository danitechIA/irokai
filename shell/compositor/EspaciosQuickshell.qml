import QtQuick
import Quickshell
import Quickshell.WindowManager

// Workspaces of the generic engine through Quickshell's WindowManager (ext-workspace). grupos: {display: [{clave, name, activo, urgente}]}
QtObject {
    property var _sets: ({})      // (filled from the binding: plain object, it must not notify)
    readonly property var grupos: {
        const r = {}
        if (!Qt.platform.pluginName.startsWith("wayland")) return r      // drawn off screen (tests): Quickshell aborts when asked
        for (const s of Quickshell.screens) {
            const p = WindowManager.screenProjection(s)
            r[s.name] = (p ? p.windowsets : []).filter(w => w.shouldDisplay).map((w, i) => { const c = w.id || w.name || String(i); _sets[c] = w; return { clave: c, name: w.name, activo: w.active, urgente: w.urgent } })
        }
        return r
    }
    function activar(clave) { const s = _sets[clave]; if (s && s.canActivate) s.activate() }
}
