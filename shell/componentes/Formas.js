.pragma library
// Shared "expressive" shapes (SVG path for PathSvg). galleta: a circle with a wavy edge of n waves.
function galleta(tam, n, amplitud, margen) {
    const c = tam / 2, R = tam / 2 - (margen || 0), a0 = amplitud === undefined ? 0.055 : amplitud, pasos = 180
    let d = ""
    for (let i = 0; i <= pasos; i++) {
        const a = i / pasos * 2 * Math.PI, r = R * (1 - a0 + a0 * Math.cos(n * a))
        d += (i ? " L " : "M ") + (c + r * Math.sin(a)).toFixed(1) + " " + (c - r * Math.cos(a)).toFixed(1)
    }
    return d + " Z"
}
