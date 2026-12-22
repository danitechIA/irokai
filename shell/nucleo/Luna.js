.pragma library
// Moon phase for a day (0 new · 0.5 full), from a known new moon (6 Jan 2000 18:14 UTC). One place for everyone: "Hoy" and the
// weather panel each had their own sums and could name the same night differently. Taken at 21:00, when you'd look at it.
var NOMBRES = ["Luna nueva", "Creciente", "Cuarto creciente", "Gibosa creciente", "Luna llena", "Gibosa menguante", "Cuarto menguante", "Menguante"]
function fase(d) {
    var n = new Date(d.getFullYear(), d.getMonth(), d.getDate(), 21)
    var p = (n.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000 / 29.530588853
    return p - Math.floor(p)
}
function luz(f) { return (1 - Math.cos(2 * Math.PI * f)) / 2 }
// The four phases that are a moment (new, quarters, full) only name their night and the next one; an eighth of the cycle each
// called the moon full two nights early and skipped straight to the next new one
function nombre(f) {
    var c = Math.round(f * 4), dias = (f * 4 - c) / 4 * 29.530588853, cerca = dias > -0.5 && dias <= 1     // (not before: proxima() still announces it)
    return NOMBRES[cerca ? (c % 4) * 2 : Math.floor(f * 4) * 2 + 1]
}
// what comes next, a full or a new moon: {llena, dias} (on the night of one, the other)
function proxima(d) {
    var f = fase(d), m = 29.530588853, hasta = [0.5, 1, 1.5]
    for (var i = 0; i < 3; i++) { var n = Math.round((hasta[i] - f) * m); if (n >= 1) return { llena: hasta[i] !== 1, dias: n } }
}
