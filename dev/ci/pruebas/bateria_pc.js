// BateriaPc.js: umbrales 20/10/5, una vez por descarga, se rearma al cargar. Lo usa test_bateria_pc.py.
const fs = require("fs"), path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../../../shell/servicios/BateriaPc.js"), "utf8").replace(/^\.pragma.*$/m, "")
const { revisar, resumen } = new Function(src + "; return { revisar, resumen }")()
let av = 101; const pasos = []
for (const [pc, bat] of [[50, true], [20, true], [19, true], [10, true], [9, true], [4, true], [3, true], [30, false], [18, true]]) {
    const r = revisar(pc, bat, av, 75); av = r.avisado; pasos.push(r.aviso ? [r.aviso.pc, r.aviso.urgente] : [])
}
const t = revisar(15, true, 101, 75).aviso.texto
const res = [resumen({ pc: 100, estado: "llena", salud: 71.8, seg: 0 }), resumen({ pc: 43, estado: "descargando", salud: -1, seg: 11400 }), resumen({ pc: 20, estado: "cargando", salud: 55, seg: 2400 })]
const horas = [240, 119.6 * 60 / 60, 25].map(m => resumen({ pc: 50, estado: "descargando", salud: -1, seg: m * 60 }))
console.log(JSON.stringify({ pasos, t, res, horas }))
