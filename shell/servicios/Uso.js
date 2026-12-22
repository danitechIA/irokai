.pragma library
// Screen time, the sums (Uso.qml does the clock and the file). A day is {class: seconds}; everything stays on this computer.
const DIAS = 14
function clave(f) { const p = (n) => (n < 10 ? "0" : "") + n; return f.getFullYear() + "-" + p(f.getMonth() + 1) + "-" + p(f.getDate()) }
// n days before the date, by the calendar (not by 24 h: the clock-change days have 23 or 25)
function antes(f, n) { return new Date(f.getFullYear(), f.getMonth(), f.getDate() - n, 12) }
function sumar(dias, dia, clase, s) {
    const r = Object.assign({}, dias), d = Object.assign({}, r[dia])
    d[clase] = (Object.prototype.hasOwnProperty.call(d, clase) ? d[clase] : 0) + s; r[dia] = d
    return r
}
// what the file may hold: only days with the right shape, sane numbers, and no older than DIAS
function limpiar(j, hoy) {
    const r = {}, limite = clave(antes(hoy, DIAS - 1)), tope = clave(hoy)
    const dias = j && typeof j === "object" && j.dias && typeof j.dias === "object" ? j.dias : {}
    for (const k of Object.keys(dias)) {
        if (!/^\d{4}-\d\d-\d\d$/.test(k) || k < limite || k > tope || !dias[k] || typeof dias[k] !== "object") continue
        const d = {}
        for (const c of Object.keys(dias[k])) { const v = dias[k][c]; if (typeof v === "number" && v > 0 && v <= 90000) d[c] = Math.round(v) }
        r[k] = d
    }
    return r
}
function total(d) { let t = 0; for (const c of Object.keys(d || {})) t += d[c]; return t }
// the last seven days, oldest first: [{clave, fecha, total}]
function semana(dias, hoy) {
    const r = []
    for (let i = 6; i >= 0; i--) { const f = antes(hoy, i), k = clave(f); r.push({ clave: k, fecha: f, total: total(dias[k]) }) }
    return r
}
function primeras(d, n) { return Object.keys(d || {}).map(c => ({ clase: c, s: d[c] })).sort((a, b) => b.s - a.s).slice(0, n) }
function texto(s) { const m = Math.floor(s / 60); return m < 1 ? "< 1 min" : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "") }
