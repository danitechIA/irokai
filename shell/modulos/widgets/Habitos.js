.pragma library
// Habits: {n: name, d: ["2026-12-22", …]} with the days it was done (tested with node in CI).
// Days are local dates counted on the calendar, not in blocks of 24 h: on the night the clocks change a day lasts 23 or 25.
function clave(f) { return f.getFullYear() + "-" + ("0" + (f.getMonth() + 1)).slice(-2) + "-" + ("0" + f.getDate()).slice(-2) }
function antes(k, n) { const p = k.split("-").map(Number); return clave(new Date(p[0], p[1] - 1, p[2] - n, 12)) }
function semana(k) { const p = k.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2], 12).getDay() }
// the last n days, today at the end
function ultimos(hoy, n) { const r = []; for (let i = n - 1; i >= 0; i--) r.push(antes(hoy, i)); return r }
// days in a row up to today; a today not done yet doesn't break it (there's still time)
function racha(d, hoy) {
    let n = 0
    for (let k = d.indexOf(hoy) >= 0 ? hoy : antes(hoy, 1); d.indexOf(k) >= 0; k = antes(k, 1)) n++
    return n
}
// what's in the file, whatever is in it: valid names and dates, no repeats, newest first, about a year
function limpiar(l) {
    if (!Array.isArray(l)) return []
    return l.filter(x => x && typeof x.n === "string" && x.n.trim()).slice(0, 20).map(x => ({ n: x.n.slice(0, 60),
        d: (Array.isArray(x.d) ? x.d : []).filter((k, i, a) => typeof k === "string" && /^\d{4}-\d\d-\d\d$/.test(k) && a.indexOf(k) === i).sort().reverse().slice(0, 400) }))
}
function alternar(l, i, k) { return limpiar(l.map((x, j) => j !== i ? x : { n: x.n, d: x.d.indexOf(k) >= 0 ? x.d.filter(y => y !== k) : x.d.concat([k]) })) }
