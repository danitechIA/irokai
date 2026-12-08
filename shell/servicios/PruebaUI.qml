pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Pruebas con el ratón de verdad (dev/probar-clics.py): lista lo que se puede pulsar en una superficie visible («panel», el
// panel abierto; «barra»; «dock») con sus coordenadas en el escritorio, para que ydotool haga clic encima.
Singleton {
    id: raiz
    function texto(it) {
        for (const k of ["texto", "titulo", "text", "icono"]) if (it[k] !== undefined && it[k] !== null && String(it[k]).trim()) return String(it[k]).trim()
        for (const c of it.children || []) { const t = texto(c); if (t) return t }
        return ""
    }
    function pulsable(it) {
        const n = String(it)
        if (n.indexOf("MouseArea") === 0 || n.indexOf("QQuickMouseArea") === 0) return it.enabled && it.acceptedButtons !== Qt.NoButton   // (sin botones: solo pasar por encima, no se pulsa)
        if (n.indexOf("QQuickTextInput") === 0 || n.indexOf("TextInput") === 0) return !it.readOnly   // campos de texto (las filas «texto» del Centro: antes no tenían nada que tocar)
        return typeof it.pulsado === "function" || typeof it.cambiado === "function" || typeof it.movido === "function" || typeof it.elegido === "function"
    }
    // dónde empieza la ventana en su pantalla (la barra y el dock no la ocupan entera: van pegados a un borde)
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
                salida.push({ clase: String(it).split("(")[0].split("_")[0], texto: (texto(it) || (it.parent ? texto(it.parent) : "")).slice(0, 60),   // (un MouseArea sin texto: el de su botón)
                              x: Math.round(win.screen.x + origen(win).x + cx), y: Math.round(win.screen.y + origen(win).y + cy), w: Math.round(it.width), h: Math.round(it.height), fila: fila(it) })
        }
        for (const c of it.children || []) recorrer(c, win, r, salida, prof + 1)
    }
    // Fotogramas del panel abierto: marcas de tiempo mientras se mide (pruebaUI medir true … fps)
    property bool midiendo: false
    property var marcas: []
    // la fila del Centro a la que pertenece (Fila.qml lleva «f»): el id «pestaña|sección|título», el mismo de pruebaCentro
    function fila(it) {
        for (let p = it, n = 0; p && n < 30; p = p.parent, n++)
            if (p.f && p.f.t !== undefined && p.f.p !== undefined) return p.f.p + "|" + p.f.s + "|" + p.f.t
        return ""
    }
    function fotograma() { marcas.push(Date.now()) }
    IpcHandler {
        target: "pruebaUI"
        function medir(si: bool): void { raiz.marcas = []; raiz.midiendo = si }
        function fps(): string {
            const m = raiz.marcas, d = []
            for (let i = 1; i < m.length; i++) d.push(m[i] - m[i - 1])
            const o = d.slice().sort((a, b) => a - b), seg = m.length > 1 ? (m[m.length - 1] - m[0]) / 1000 : 0
            return JSON.stringify({ fotogramas: m.length, segundos: seg, fps: seg ? Math.round((m.length - 1) / seg) : 0,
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
        function superficies(): string { return JSON.stringify(Object.keys(Paneles.superficies).map(k => k + ":" + Paneles.superficies[k].length)) }
    }
}
