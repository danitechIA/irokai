.pragma library
// Colocar los widgets en las zonas tranquilas del fondo (share/zonas_fondo.py da el «ruido» de una rejilla de celdas).
// Cada widget, del más grande al más pequeño, va al hueco libre con menos detalle debajo, con una celda de margen
// alrededor y sin pisar a los ya colocados ni la franja de la barra. Prefiere los lados (como los escritorios de «Anillos»
// o otros: el centro se deja para la imagen). Devuelve [{i, x, y}] con el centro en fracción de la pantalla.
//   zonas: {ancho, alto, ruido: [ancho*alto valores 0..100]}
//   cajas: [{i, w, h}] en píxeles · W, H: tamaño de la pantalla · arriba, abajo: píxeles reservados a la barra
function colocar(zonas, cajas, W, H, arriba, abajo) {
    if (!zonas || !zonas.ruido || zonas.ruido.length !== zonas.ancho * zonas.alto || W <= 0 || H <= 0) return []
    const A = zonas.ancho, L = zonas.alto, cw = W / A, ch = H / L
    const ocupado = new Array(A * L).fill(false)
    const orden = cajas.slice().sort((a, b) => b.w * b.h - a.w * a.h)
    const y0 = Math.ceil((arriba || 0) / ch), yFin = L - Math.ceil((abajo || 0) / ch)
    const sal = []
    for (const c of orden) {
        const wc = Math.min(A, Math.ceil(c.w / cw) + 2), hc = Math.min(L, Math.ceil(c.h / ch) + 2)   // +1 celda por lado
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

// ── Colocación ordenada (simétrica): plantillas por número de widgets, alineadas a márgenes iguales. Con 4: las cuatro
// esquinas (los dos de arriba con el borde de arriba a la misma altura, los de abajo con el de abajo); con 2: a los lados;
// con más: columnas a izquierda y derecha con el mismo hueco entre ellos. El fondo no cuenta: gana la primera plantilla
// que cabe sin solaparse (van de la más clásica a la menos). «zonas» se ignora (se deja por compatibilidad).
//   m: {arriba, abajo, izq, der, margen} en píxeles. Devuelve [{i, x, y}] (centro en fracción de la pantalla).
function plantillas(n) {
    // solo plantillas simétricas respecto al eje vertical (lo de un lado tiene su pareja en el otro); las columnas a un
    // solo lado se quitaron (06/12/2026: simetría siempre)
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
    // los más altos, primero (arriba); en cada fila quedan juntos los de alto parecido
    const orden = cajas.slice().sort((a, b) => b.h - a.h || b.w - a.w)
    let mejor = null
    for (const pl of plantillas(n)) {
        const cols = {}   // columnas: reparto con huecos iguales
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
        // que quepa: dentro de los márgenes y sin solaparse (con 16 px de aire)
        let vale = pos.every(p => p.x >= x0 - 1 && p.x + p.w <= x1 + 1 && p.y >= y0 - 1 && p.y + p.h <= y1 + 1)
        for (let a = 0; vale && a < pos.length; a++) for (let b = a + 1; vale && b < pos.length; b++) {
            const A = pos[a], B = pos[b]
            if (A.x < B.x + B.w + 16 && B.x < A.x + A.w + 16 && A.y < B.y + B.h + 16 && B.y < A.y + A.h + 16) vale = false
        }
        if (!vale) continue
        // simetría ante todo (06/12/2026): el fondo no decide nada; gana la primera plantilla que cabe,
        // y las plantillas van de la más clásica (esquinas, a los dos lados) a la menos
        mejor = pos; break
    }
    if (!mejor) return []   // no cabe nada simétrico: se quedan donde estaban
    return mejor.map(p => ({ i: p.i, x: (p.x + p.w / 2) / W, y: (p.y + p.h / 2) / H }))
}
