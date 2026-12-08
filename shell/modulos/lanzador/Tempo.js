.pragma library
// Temporizadores rápidos desde el lanzador: «temporizador 10 min», «t 1h 30m pasta», «alarma 19:30», «timer 90s».
// leer(texto, ahora) → null | { ms, nombre, etiqueta }   (probado en dev/ci/pruebas/lanzador_tempo.js)
const UNIDAD = { h: 3600, hora: 3600, horas: 3600, m: 60, min: 60, mins: 60, minuto: 60, minutos: 60, s: 1, seg: 1, segs: 1, segundo: 1, segundos: 1 }
function plano(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").trim() }
function duracion(seg) {
    const h = Math.floor(seg / 3600), m = Math.floor(seg % 3600 / 60), s = Math.round(seg % 60)
    return [h ? h + " h" : "", m ? m + " min" : "", s ? s + " s" : ""].filter(x => x).join(" ") || "0 s"
}
function leer(texto, ahora) {
    const t = plano(texto)
    const m = t.match(/^(temporizador|timer|t|cuenta atras|alarma|recordatorio|recuerdame|avisame)\s+(.+)$/)
    if (!m) return null
    let resto = m[2]
    const ya = ahora === undefined ? Date.now() : ahora
    // alarma a una hora: «19:30», «7:05», «a las 8»
    const hm = resto.match(/^(?:a las\s+)?(\d{1,2})(?::(\d{2}))?(?:\s+|$)(.*)$/)
    if ((m[1] === "alarma" || /^a las\s/.test(resto) || /^\d{1,2}:\d{2}/.test(resto)) && hm && +hm[1] < 24 && (!hm[2] || +hm[2] < 60)) {
        const d = new Date(ya); d.setHours(+hm[1], +(hm[2] || 0), 0, 0)
        if (d.getTime() <= ya) d.setDate(d.getDate() + 1)
        const nombre = hm[3].replace(/^(para|:)\s*/, "").trim()
        return { ms: d.getTime() - ya, nombre: nombre, etiqueta: "Alarma a las " + hm[1].padStart(2, "0") + ":" + (hm[2] || "00") + (nombre ? " · " + nombre : "") }
    }
    if (m[1] === "alarma" || /^\d{1,2}:\d{2}/.test(resto)) return null      // («alarma 25:00»: hora imposible)
    let seg = 0, alguna = false
    for (;;) {
        const p = resto.match(/^(\d+(?:[.,]\d+)?)\s*([a-z]+)?\s*(?:y\s+)?/)
        if (!p) break
        const u = p[2] === undefined ? (alguna ? null : "min") : (UNIDAD[p[2]] ? p[2] : null)
        if (!u) break
        seg += parseFloat(p[1].replace(",", ".")) * UNIDAD[u]; alguna = true
        resto = resto.slice(p[0].length)
    }
    if (!alguna || seg < 1 || seg > 7 * 86400) return null
    const nombre = resto.replace(/^(para|:)\s*/, "").trim()
    return { ms: Math.round(seg * 1000), nombre: nombre, etiqueta: "Temporizador de " + duracion(seg) + (nombre ? " · " + nombre : "") }
}
function queda(ms) {
    const s = Math.max(0, Math.ceil(ms / 1000)), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60
    return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(x).padStart(2, "0")
}
