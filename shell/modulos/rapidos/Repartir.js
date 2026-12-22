.pragma library
// Splits a list into even rows of at most "max": 5 → 3 + 2, 6 → 3 + 3, 7 → 4 + 3 (never a lone one after a full row)
function filas(lista, max) {
    const n = lista.length, f = Math.ceil(n / max), r = []
    for (let i = 0, k = 0; k < f; k++) { const c = Math.ceil((n - i) / (f - k)); r.push(lista.slice(i, i + c)); i += c }
    return r
}
