// Tempo.js: temporizadores y alarmas escritos en el lanzador. Lo usa test_temporizadores.py.
const fs = require("fs"), path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../../../shell/modulos/lanzador/Tempo.js"), "utf8").replace(/^\.pragma.*$/m, "")
const T = new Function(src + "; return { leer, queda }")()
const ahora = new Date(2026, 11, 2, 20, 0, 0).getTime()
let mal = 0
function igual(a, b, n) { if (JSON.stringify(a) !== JSON.stringify(b)) { console.error("✘", n, JSON.stringify(a), "≠", JSON.stringify(b)); mal++ } }
const l = (x) => { const r = T.leer(x, ahora); return r ? [r.ms, r.nombre, r.etiqueta] : null }
igual(l("temporizador 10 min"), [600000, "", "Temporizador de 10 min"], "minutos")
igual(l("t 5"), [300000, "", "Temporizador de 5 min"], "número solo = minutos")
igual(l("Timer 1h 30m pasta"), [5400000, "pasta", "Temporizador de 1 h 30 min · pasta"], "horas y nombre")
igual(l("temporizador 1 hora y 20 minutos"), [4800000, "", "Temporizador de 1 h 20 min"], "con y")
igual(l("t 90s"), [90000, "", "Temporizador de 1 min 30 s"], "segundos")
igual(l("t 2,5 min"), [150000, "", "Temporizador de 2 min 30 s"], "decimal")
igual(l("alarma 21:15 cena"), [4500000, "cena", "Alarma a las 21:15 · cena"], "alarma hoy")
igual(l("alarma 7"), [11 * 3600000, "", "Alarma a las 07:00"], "alarma mañana")
igual(l("recuérdame a las 20:30 para llamar"), [1800000, "llamar", "Alarma a las 20:30 · llamar"], "recuérdame")
igual(l("t"), null, "vacío"); igual(l("temporizador pasta"), null, "sin tiempo"); igual(l("terminal"), null, "otra cosa")
igual(l("t 0"), null, "cero"); igual(l("t 999 h"), null, "demasiado"); igual(l("alarma 25:00"), null, "hora imposible")
igual(T.queda(65000), "1:05", "queda"); igual(T.queda(3725000), "1:02:05", "queda h")
if (mal) process.exit(1)
console.log("✔ temporizadores del lanzador")
