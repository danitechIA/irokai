.pragma library
// Drawing shared by the screenshot editor and the screen annotator: painting strokes and the geometry of the area.
// A stroke is {h: tool, c: colour, g: thickness, p: [x, y, x, y…], t: text, n: number}.

function tamTexto(g) { return 16 + g * 3 }
function radioNumero(g) { return 12 + g * 1.5 }
function esLibre(h) { return h === "lapiz" || h === "resaltar" }

function pintar(x, t) {
    const p = t.p; if (!p || p.length < 2) return
    const a = p[0], b = p[1], c = p[p.length - 2], d = p[p.length - 1]
    x.strokeStyle = t.c; x.fillStyle = t.c; x.lineCap = "round"; x.lineJoin = "round"
    x.globalAlpha = t.h === "resaltar" ? 0.35 : 1
    x.lineWidth = t.h === "resaltar" ? t.g * 4 + 8 : t.g
    if (esLibre(t.h)) {
        x.beginPath(); x.moveTo(a, b)
        for (let i = 2; i < p.length; i += 2) x.lineTo(p[i], p[i + 1])
        if (p.length === 2) x.lineTo(a + 0.1, b)          // a click leaves a dot
        x.stroke()
    } else if (t.h === "rect") x.strokeRect(Math.min(a, c), Math.min(b, d), Math.abs(c - a), Math.abs(d - b))
    else if (t.h === "circulo") {
        x.beginPath(); x.ellipse(Math.min(a, c), Math.min(b, d), Math.abs(c - a), Math.abs(d - b)); x.stroke()
    } else if (t.h === "flecha") {
        const ang = Math.atan2(d - b, c - a), l = Math.max(14, t.g * 4.5)
        // the shaft stops inside the head: with thick lines its round end stuck out of the tip
        x.beginPath(); x.moveTo(a, b); x.lineTo(c - l * 0.6 * Math.cos(ang), d - l * 0.6 * Math.sin(ang)); x.stroke()
        x.beginPath(); x.moveTo(c, d); x.lineTo(c - l * Math.cos(ang - 0.45), d - l * Math.sin(ang - 0.45))
        x.lineTo(c - l * Math.cos(ang + 0.45), d - l * Math.sin(ang + 0.45)); x.closePath(); x.fill()
    } else if (t.h === "texto") {
        const tam = tamTexto(t.g), lineas = String(t.t || "").split("\n")
        x.font = "bold " + tam + "px sans-serif"; x.textBaseline = "top"; x.textAlign = "left"
        x.lineWidth = 3; x.strokeStyle = contraste(t.c, 0.55)      // a thin outline: readable on any background
        for (let i = 0; i < lineas.length; i++) { const y = b + i * tam * 1.25; x.strokeText(lineas[i], a, y); x.fillText(lineas[i], a, y) }
    } else if (t.h === "numero") {
        const r = radioNumero(t.g)
        x.beginPath(); x.arc(a, b, r, 0, Math.PI * 2); x.fill()
        x.lineWidth = 2; x.strokeStyle = contraste(t.c, 0.45); x.stroke()
        x.fillStyle = contraste(t.c, 1); x.font = "bold " + Math.round(r * 1.15) + "px sans-serif"; x.textAlign = "center"; x.textBaseline = "middle"
        x.fillText(String(t.n), a, b + 1); x.textAlign = "left"
    }
    x.globalAlpha = 1
}
// black or white, whichever is read on top of that colour
function contraste(c, alfa) {
    const m = /^#(?:[0-9a-f]{2})?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(String(c)); if (!m) return "rgba(0,0,0," + alfa + ")"
    const l = 0.299 * parseInt(m[1], 16) + 0.587 * parseInt(m[2], 16) + 0.114 * parseInt(m[3], 16)
    return l > 140 ? "rgba(0,0,0," + alfa + ")" : "rgba(255,255,255," + alfa + ")"
}
// Shift: squares and circles, and arrows every 45°
function recto(h, a, b, x, y) {
    const dx = x - a, dy = y - b
    if (h === "flecha") { const paso = Math.PI / 4, ang = Math.round(Math.atan2(dy, dx) / paso) * paso, l = Math.sqrt(dx * dx + dy * dy)
        return [a + l * Math.cos(ang), b + l * Math.sin(ang)] }
    const l = Math.max(Math.abs(dx), Math.abs(dy)); return [a + (dx < 0 ? -l : l), b + (dy < 0 ? -l : l)]
}
function siguienteNumero(trazos) { let n = 0; for (const t of trazos) if (t.h === "numero") n = Math.max(n, t.n); return n + 1 }
function caja(t) { const p = t.p, c = p[p.length - 2], d = p[p.length - 1]
    return { x: Math.min(p[0], c), y: Math.min(p[1], d), width: Math.abs(c - p[0]), height: Math.abs(d - p[1]) } }

// ---- the area --------------------------------------------------------------------------------------------------
// which part of the area is under the pointer: "n", "se"…, "dentro" or ""
function asa(z, x, y, m) {
    if (z.width <= 4 || z.height <= 4 || x < z.x - m || y < z.y - m || x > z.x + z.width + m || y > z.y + z.height + m) return ""
    // (in a tiny area the edges can't eat the middle)
    const mx = Math.min(m, z.width / 4), my = Math.min(m, z.height / 4)
    const v = y <= z.y + my ? "n" : y >= z.y + z.height - my ? "s" : "", h = x <= z.x + mx ? "o" : x >= z.x + z.width - mx ? "e" : ""
    return v + h || "dentro"
}
// the area after dragging that part by (dx, dy), without leaving the screen
function arrastrar(z, parte, dx, dy, ancho, alto) {
    if (parte === "dentro") return { x: Math.max(0, Math.min(ancho - z.width, z.x + dx)), y: Math.max(0, Math.min(alto - z.height, z.y + dy)), width: z.width, height: z.height }
    const lim = (v, tope) => Math.max(0, Math.min(tope, v))
    let a = z.x, b = z.y, c = z.x + z.width, d = z.y + z.height
    if (parte.indexOf("o") >= 0) a = lim(a + dx, ancho)
    if (parte.indexOf("e") >= 0) c = lim(c + dx, ancho)
    if (parte.indexOf("n") >= 0) b = lim(b + dy, alto)
    if (parte.indexOf("s") >= 0) d = lim(d + dy, alto)
    return { x: Math.min(a, c), y: Math.min(b, d), width: Math.abs(c - a), height: Math.abs(d - b) }
}
// the window you see at that point: floating ones are on top, then the most recently used
function ventanaEn(vs, x, y, ancho, alto) {
    const hay = vs.filter(v => x >= v.x && y >= v.y && x < v.x + v.width && y < v.y + v.height)
        .sort((a, b) => (b.flota ? 1 : 0) - (a.flota ? 1 : 0) || a.orden - b.orden)
    if (!hay.length) return null
    const v = hay[0], a = Math.max(0, v.x), b = Math.max(0, v.y)
    return { x: a, y: b, width: Math.min(ancho, v.x + v.width) - a, height: Math.min(alto, v.y + v.height) - b }
}
