.pragma library
// "ahora", "12 min", "3 h", "ayer 18:40", "4 dic": how long ago something happened (notifications, clipboard)
function hace(h, ahora) {
    const ya = ahora === undefined ? Date.now() : ahora
    const m = Math.floor((ya - h) / 60000), d = new Date(h), hoy = new Date(ya)
    if (m < 1) return "ahora"
    if (m < 60) return m + " min"
    const dias = Math.round((new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000)
    if (dias === 0) return Math.floor(m / 60) + " h"
    const hm = String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0")
    if (dias === 1) return "ayer " + hm
    return d.getDate() + " " + ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"][d.getMonth()]
}
