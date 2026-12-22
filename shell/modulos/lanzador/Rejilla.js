.pragma library
// Keyboard movement over the app grids. "tramos" are the grids on screen from top to bottom: [{ n: items, cols: columns }]
// (the start menu has two: pinned in 6 columns and recommended in 2). Returns the new index over all of them.
function mover(i, dir, tramos) {
    const ts = tramos.filter(t => t.n > 0)
    const total = ts.reduce((s, t) => s + t.n, 0)
    if (!total) return 0
    i = Math.max(0, Math.min(total - 1, i))
    if (dir === "izquierda") return Math.max(0, i - 1)
    if (dir === "derecha") return Math.min(total - 1, i + 1)
    let ini = 0, k = 0
    while (i >= ini + ts[k].n) { ini += ts[k].n; k++ }
    const t = ts[k], p = i - ini, col = p % t.cols, fila = Math.floor(p / t.cols), ultima = Math.floor((t.n - 1) / t.cols)
    // from one grid to the next: the column that sits in the same place on screen
    const enOtra = (o, f) => Math.min(o.n - 1, f * o.cols + Math.floor((col + 0.5) / t.cols * o.cols))
    if (dir === "abajo") {
        if (fila < ultima) return ini + Math.min(t.n - 1, p + t.cols)
        return k + 1 < ts.length ? ini + t.n + enOtra(ts[k + 1], 0) : i
    }
    if (fila > 0) return i - t.cols
    if (k === 0) return i
    const a = ts[k - 1]
    return ini - a.n + enOtra(a, Math.floor((a.n - 1) / a.cols))
}
