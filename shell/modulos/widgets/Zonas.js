.pragma library
// Place widgets in quiet areas of the wallpaper (share/zonas_fondo.py gives the "noise" of a grid of cells).
// Each widget, largest first, goes to the free gap with the least detail underneath, with one cell of margin
// around it and without overlapping those already placed or the bar strip. Sides are preferred (like the "Anillos"
// desktops and others: the centre is left for the picture). Returns [{i, x, y}] with the centre as a screen fraction.
// zonas: {ancho, alto, ruido: [ancho*alto values 0..100]}
// cajas: [{i, w, h}] in pixels · W, H: screen size · arriba, abajo: pixels reserved for the bar
function colocar(zonas, cajas, W, H, arriba, abajo, fijos) {   // fijos: [{x, y, w, h}] px already taken (widgets placed by hand)
    if (!zonas || !zonas.ruido || zonas.ruido.length !== zonas.ancho * zonas.alto || W <= 0 || H <= 0) return []
    const A = zonas.ancho, L = zonas.alto, cw = W / A, ch = H / L
    const ocupado = new Array(A * L).fill(false)
    for (const f of fijos || []) {
        for (let yy = Math.max(0, Math.floor(f.y / ch)); yy < Math.min(L, Math.ceil((f.y + f.h) / ch)); yy++)
            for (let xx = Math.max(0, Math.floor(f.x / cw)); xx < Math.min(A, Math.ceil((f.x + f.w) / cw)); xx++) ocupado[yy * A + xx] = true
    }
    const orden = cajas.slice().sort((a, b) => b.w * b.h - a.w * a.h)
    const y0 = Math.ceil((arriba || 0) / ch), yFin = L - Math.ceil((abajo || 0) / ch)
    const sal = []
    for (const c of orden) {
        const wc = Math.min(A, Math.ceil(c.w / cw) + 2), hc = Math.min(L, Math.ceil(c.h / ch) + 2)   // +1 cell per side
        let mejor = null, coste = Infinity
        for (let cy = y0; cy + hc <= yFin; cy++) {
            for (let cx = 0; cx + wc <= A; cx++) {
                let s = 0, choca = false
                for (let yy = cy; yy < cy + hc && !choca; yy++)
                    for (let xx = cx; xx < cx + wc; xx++) {
                        const k = yy * A + xx
                        if (ocupado[k]) { choca = true; break }
                        s += zonas.ruido[k]
                    }
                if (choca) continue
                const centro = (cx + wc / 2) / A
                const v = s / (wc * hc) + Math.min(centro, 1 - centro) * 14
                if (v < coste) { coste = v; mejor = [cx, cy] }
            }
        }
        if (!mejor) continue
        for (let yy = mejor[1]; yy < mejor[1] + hc; yy++) for (let xx = mejor[0]; xx < mejor[0] + wc; xx++) ocupado[yy * A + xx] = true
        sal.push({ i: c.i, x: (mejor[0] + wc / 2) * cw / W, y: (mejor[1] + hc / 2) * ch / H })
    }
    return sal
}

// ── Ordered (symmetric) placement: templates by widget count, aligned to equal margins. With 4: the four
// corners (the top two aligned to the top edge, the bottom two to the bottom); with 2: one each side;
// with more: columns left and right with the same gap between them. The wallpaper doesn't count: the first template
// that fits without overlapping wins (from the most classic to the least). "zonas" is ignored (kept for compatibility).
// m: {arriba, abajo, izq, der, margen} in pixels. Returns [{i, x, y}] (centre as a screen fraction).
function plantillas(n) {
    // only templates symmetric about the vertical axis (everything on one side has its partner on the other); single-side
    // columns were dropped
    const c = (lado, k) => Array.from({ length: k }, (_, j) => [lado, "col" + j + "/" + k])
    const lados = (k) => c("izq", Math.ceil(k / 2)).concat(c("der", Math.floor(k / 2)))
    const t = {
        1: [[["centro", "medio"]], [["centro", "arriba"]], [["centro", "abajo"]]],
        2: [[["izq", "medio"], ["der", "medio"]], [["izq", "arriba"], ["der", "arriba"]], [["izq", "abajo"], ["der", "abajo"]],
            [["centro", "arriba"], ["centro", "abajo"]]],
        3: [[["izq", "arriba"], ["der", "arriba"], ["centro", "abajo"]], [["izq", "abajo"], ["der", "abajo"], ["centro", "arriba"]],
            [["izq", "medio"], ["centro", "medio"], ["der", "medio"]],
            [["izq", "arriba"], ["centro", "arriba"], ["der", "arriba"]], [["izq", "abajo"], ["centro", "abajo"], ["der", "abajo"]]],
        4: [[["izq", "arriba"], ["der", "arriba"], ["izq", "abajo"], ["der", "abajo"]], lados(4)],
        5: [[["izq", "arriba"], ["der", "arriba"], ["izq", "abajo"], ["der", "abajo"], ["centro", "arriba"]],
            [["izq", "arriba"], ["der", "arriba"], ["izq", "abajo"], ["der", "abajo"], ["centro", "abajo"]],
            [["izq", "arriba"], ["der", "arriba"], ["izq", "abajo"], ["der", "abajo"], ["centro", "medio"]], lados(5)],
        6: [[["izq", "arriba"], ["centro", "arriba"], ["der", "arriba"], ["izq", "abajo"], ["centro", "abajo"], ["der", "abajo"]],
            c("izq", 3).concat(c("der", 3))]
    }
    return t[n] || [lados(n)]
}
function ordenar(zonas, cajas, W, H, m) {
    const n = cajas.length; if (!n || W <= 0 || H <= 0) return []
    const g = m.margen || 48, x0 = (m.izq || 0) + g, x1 = W - (m.der || 0) - g, y0 = (m.arriba || 0) + g, y1 = H - (m.abajo || 0) - g
    // tallest first (at the top); each row keeps similar heights together
    const orden = cajas.slice().sort((a, b) => b.h - a.h || b.w - a.w)
    let mejor = null
    for (const pl of plantillas(n)) {
        const cols = {}   // columns: equal gaps
        pl.forEach((s, k) => { if (s[1].startsWith("col")) (cols[s[0]] = cols[s[0]] || []).push(k) })
        const pos = []
        pl.forEach((s, k) => {
            const c = orden[k]
            let x = s[0] === "izq" ? x0 : s[0] === "der" ? x1 - c.w : (W - c.w) / 2
            let y = s[1] === "arriba" ? y0 : s[1] === "abajo" ? y1 - c.h : (H - c.h) / 2
            if (s[1].startsWith("col")) {
                const ks = cols[s[0]], alto = ks.reduce((t, q) => t + orden[q].h, 0)
                const hueco = ks.length > 1 ? (y1 - y0 - alto) / (ks.length - 1) : 0
                y = ks.length > 1 ? y0 + ks.slice(0, ks.indexOf(k)).reduce((t, q) => t + orden[q].h + hueco, 0) : (H - c.h) / 2
            }
            pos.push({ i: c.i, x: x, y: y, w: c.w, h: c.h })
        })
        // must fit: inside the margins and not overlapping (with 16 px of air)
        let vale = pos.every(p => p.x >= x0 - 1 && p.x + p.w <= x1 + 1 && p.y >= y0 - 1 && p.y + p.h <= y1 + 1)
        for (let a = 0; vale && a < pos.length; a++) for (let b = a + 1; vale && b < pos.length; b++) {
            const A = pos[a], B = pos[b]
            if (A.x < B.x + B.w + 16 && B.x < A.x + A.w + 16 && A.y < B.y + B.h + 16 && B.y < A.y + A.h + 16) vale = false
        }
        if (!vale) continue
        // symmetry first: the wallpaper decides nothing; the first template that fits wins,
        // and templates go from the most classic (corners, both sides) to the least
        mejor = pos; break
    }
    if (!mejor) return []   // nothing symmetric fits: they stay where they were
    return mejor.map(p => ({ i: p.i, x: (p.x + p.w / 2) / W, y: (p.y + p.h / 2) / H }))
}

// ── Guides while dragging: the box sticks to the screen's centre and margins and to the edges and centre of the others.
// c: {x, y, w, h} · otros: [{x, y, w, h}] · m: {izq, der, arriba, abajo} (margins) · tol: how close counts, in px.
// Returns {x, y, gx, gy}: where it goes and the line to draw on each axis (-1: none)
function guiar(c, otros, W, H, m, tol) {
    const eje = (p, l, total, ini, fin, a, b) => {
        const g = [[total / 2, l / 2], [ini, 0], [total - fin, l]]
        for (const o of otros) g.push([o[a], 0], [o[a] + o[b], l], [o[a] + o[b] / 2, l / 2])
        let mejor = null, d = tol + 0.01
        for (const x of g) { const dd = Math.abs(x[0] - x[1] - p); if (dd < d) { d = dd; mejor = x } }
        return mejor ? [mejor[0] - mejor[1], mejor[0]] : [p, -1]
    }
    const x = eje(c.x, c.w, W, m.izq, m.der, "x", "w"), y = eje(c.y, c.h, H, m.arriba, m.abajo, "y", "h")
    return { x: x[0], y: y[0], gx: x[1], gy: y[1] }
}

// Laptop screens: widgets are placed by fractions of the screen but measured in pixels, so what fits at 1920×1080 can overlap at
// 1366×768. The largest scale (1 … 0.6) at which nobody treads on anybody *new*: what already overlapped at 1920×1080 was put
// like that on purpose. cajas: [{x, y (centre, 0–1), w, h (px at scale 1)}] · m: margins · dock: {largo, grueso} at the bottom, or null
function encaje(cajas, W, H, m, dock) {
    if (W <= 0 || H <= 0 || (W >= 1920 && H >= 1080) || !cajas.length) return 1
    const poner = (k, W, H) => {
        const r = cajas.map(c => { const w = c.w * k, h = c.h * k
            return [Math.max(m.izq, Math.min(W - w - m.der, c.x * W - w / 2)), Math.max(m.arriba, Math.min(H - h - m.abajo, c.y * H - h / 2)), w, h] })
        if (dock) r.push([(W - dock.largo) / 2, H - dock.grueso, dock.largo, dock.grueso])
        return r
    }
    const pisa = (a, b) => { const x = Math.min(a[0] + a[2], b[0] + b[2]) - Math.max(a[0], b[0]), y = Math.min(a[1] + a[3], b[1] + b[3]) - Math.max(a[1], b[1]); return x > 4 && y > 4 ? x * y : 0 }
    const antes = poner(1, 1920, 1080), pares = []
    for (let i = 0; i < antes.length; i++) for (let j = i + 1; j < antes.length; j++) if (!pisa(antes[i], antes[j])) pares.push([i, j])
    let mejor = 1, menos = Infinity
    for (let n = 20; n >= 12; n--) {
        const k = n / 20, r = poner(k, W, H), s = pares.reduce((t, p) => t + pisa(r[p[0]], r[p[1]]), 0)
        if (!s) return k
        if (s < menos) { menos = s; mejor = k }
    }
    return mejor
}
