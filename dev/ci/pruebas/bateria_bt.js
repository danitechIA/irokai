// node: BateriaBT.revisar
const fs = require("fs"), path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../../../shell/servicios/BateriaBT.js"), "utf8").replace(".pragma library", "")
const B = new Function(src + "; return { revisar }")()
const d = (nivel, extra) => Object.assign({ id: "a", nombre: "JBL", conectado: true, hay: true, nivel: nivel }, extra || {})
const pasos = []
let av = {}
for (const n of [0.5, 0.14, 0.12, 0.05, 0.04, 0.4, 0.15]) { const r = B.revisar([d(n)], av); av = r.avisados; pasos.push(r.avisar.map(x => x.pc)) }
const sinBateria = B.revisar([d(0.1, { hay: false })], {}).avisar.length
const desconectado = B.revisar([d(0.1, { conectado: false })], { a: 15 })
console.log(JSON.stringify({ pasos, sinBateria, desconectadoOlvida: Object.keys(desconectado.avisados).length }))
