pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
import "../nucleo"

// Tests with the real mouse (dev/probar-clics.py): lists what can be clicked on a visible surface ("panel", the
// open panel; "barra"; "dock") with its desktop coordinates, so ydotool can click on it.
Singleton {
    id: raiz
    function texto(it) {
        for (const k of ["texto", "titulo", "text", "icono"]) if (it[k] !== undefined && it[k] !== null && String(it[k]).trim()) return String(it[k]).trim()
        for (const c of it.children || []) { const t = texto(c); if (t) return t }
        return ""
    }
    function pulsable(it) {
        const n = String(it)
        if (n.indexOf("MouseArea") === 0 || n.indexOf("QQuickMouseArea") === 0) return it.enabled && it.acceptedButtons !== Qt.NoButton   // (no buttons: hover only, never clicked)
        if (n.indexOf("QQuickTextInput") === 0 || n.indexOf("TextInput") === 0) return !it.readOnly   // text fields (the Centre's "texto" rows)
        return typeof it.pulsado === "function" || typeof it.cambiado === "function" || typeof it.movido === "function" || typeof it.elegido === "function"
    }
    // where the window starts on its display (the bar and dock don't fill it: they're attached to an edge)
    function origen(w) {
        const a = w.anchors || {}, m = w.margins || {}, sw = w.screen.width, sh = w.screen.height
        const x = a.left ? (m.left || 0) : a.right ? sw - w.width - (m.right || 0) : (sw - w.width) / 2
        const y = a.top ? (m.top || 0) : a.bottom ? sh - w.height - (m.bottom || 0) : (sh - w.height) / 2
        return { x: x, y: y }
    }
    function recorrer(it, win, recorte, salida, prof) {
        if (!it || !it.visible || it.opacity === 0 || prof > 60) return
        const g = it.mapToItem(null, 0, 0)
        let r = recorte
        if (it.clip) r = { x1: Math.max(r.x1, g.x), y1: Math.max(r.y1, g.y), x2: Math.min(r.x2, g.x + it.width), y2: Math.min(r.y2, g.y + it.height) }
        if (it.width > 2 && it.height > 2 && pulsable(it)) {
            const cx = g.x + it.width / 2, cy = g.y + it.height / 2
            if (cx > r.x1 && cx < r.x2 && cy > r.y1 && cy < r.y2)
                salida.push({ clase: String(it).split("(")[0].split("_")[0], texto: (texto(it) || (it.parent ? texto(it.parent) : "")).slice(0, 60),   // (a MouseArea with no text: its button's)
                              x: Math.round(win.screen.x + origen(win).x + cx), y: Math.round(win.screen.y + origen(win).y + cy), w: Math.round(it.width), h: Math.round(it.height), fila: fila(it) })
        }
        for (const c of it.children || []) recorrer(c, win, r, salida, prof + 1)
    }
    // Frames of the open panel: timestamps while measuring (pruebaUI medir true … fps)
    property bool midiendo: false
    property var marcas: []
    property real desdeMedir: 0
    // the Centre row it belongs to (Fila.qml carries "f"): the id "tab|section|title", same as pruebaCentro
    function fila(it) {
        for (let p = it, n = 0; p && n < 30; p = p.parent, n++)
            if (p.f && p.f.t !== undefined && p.f.p !== undefined) return p.f.p + "|" + p.f.s + "|" + p.f.t
        return ""
    }
    function fotograma() { marcas.push(Date.now()) }
    IpcHandler {
        target: "pruebaUI"
        function medir(si: bool): void { raiz.marcas = []; raiz.desdeMedir = Date.now(); raiz.midiendo = si }
        function fps(): string {
            const m = raiz.marcas, d = []
            for (let i = 1; i < m.length; i++) d.push(m[i] - m[i - 1])
            const o = d.slice().sort((a, b) => a - b), seg = m.length > 1 ? (m[m.length - 1] - m[0]) / 1000 : 0
            return JSON.stringify({ fotogramas: m.length, primero_ms: m.length ? m[0] - raiz.desdeMedir : 0, segundos: seg, fps: seg ? Math.round((m.length - 1) / seg) : 0,
                                    mediana_ms: o.length ? o[Math.floor(o.length / 2)] : 0, p95_ms: o.length ? o[Math.floor(o.length * 0.95)] : 0,
                                    peor_ms: o.length ? o[o.length - 1] : 0, saltos_mas_25ms: d.filter(x => x > 25).length })
        }
        function elementos(superficie: string): string {
            const salida = []
            for (const w of (Paneles.superficies[superficie] || [])) {
                if (!w || !w.visible || !w.contentItem) continue
                recorrer(w.contentItem, w, { x1: 0, y1: 0, x2: w.width, y2: w.height }, salida, 0)
            }
            return JSON.stringify(salida)
        }
        // The compositor as the shell sees it, and its actions (dev/probar-compositor.sh)
        function escena(): string {
            const c = (o) => o ? o.values : []
            return JSON.stringify({ motor: Escena.motor, m: c(Escena.monitors).map(m => ({ n: m.name, a: m.activeWorkspace ? m.activeWorkspace.id : null, f: m.focused })),
                w: c(Escena.workspaces).map(w => w.id), v: c(Escena.toplevels).map(v => ({ d: v.address, c: v.wayland ? v.wayland.appId : "", w: v.workspace ? v.workspace.id : null })),
                a: Escena.activeToplevel ? Escena.activeToplevel.address : null })
        }
        function hypr(que: string, a: string, b: string): void {
            const n = /^\d+$/.test(a) && que !== "enfocar" && que !== "cerrar" ? Number(a) : a
            if (que === "irEscritorio") Hypr.irEscritorio(n, Escena.monitors.values.find(m => m.name === b) || null); else Hypr[que](n, b)
        }
        function superficies(): string { return JSON.stringify(Object.keys(Paneles.superficies).map(k => k + ":" + Paneles.superficies[k].length)) }
    }
}
