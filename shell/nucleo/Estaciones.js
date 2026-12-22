.pragma library
// Seasons for the texts of the day (kanji, poem): an entry about a season only comes out in its season.

// 0 spring · 1 summer · 2 autumn · 3 winter, changing around the 21st; the other way round south of the equator
function de(fecha, lat) {
    const m = fecha.getMonth(), d = fecha.getDate()
    let e = Math.floor(((m + (d >= 21 ? 1 : 0)) % 12) / 3)      // 21 Dec–20 Mar → 0
    e = (e + 3) % 4
    return (lat || 0) < 0 ? (e + 2) % 4 : e
}
// Entry of the day; cual(entry) → its season, or -1 for any time of the year
function delDia(lista, dia, estacion, cual) {
    const l = lista.filter(x => { const c = cual(x); return c < 0 || c === estacion })
    return l[dia % l.length]
}
const DE = { "春": 0, "桜": 0, "花の雪": 0, "夏": 1, "秋": 2, "冬": 3, "雪": 3 }
// By how the entry starts: "冬の音" → winter
function porTitulo(x) { for (const k in DE) if (x[0].indexOf(k) === 0) return DE[k]; return -1 }
