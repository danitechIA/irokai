// Acciones de las apps en el lanzador (modulos/lanzador/Directo.js)
const fs = require("fs"), path = require("path"), assert = require("assert")
const f = path.join(__dirname, "../../../shell/modulos/lanzador/Directo.js")
const D = new Function(fs.readFileSync(f, "utf8").replace(".pragma library", "") + "; return { preparar, buscar }")()
const plano = s => (s || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
const ac = n => ({ name: n, command: ["x"] })
const zorro = { name: "Firefox", actions: [ac("Nueva ventana"), ac("Nueva ventana privada")] }
const correo = { name: "Correo", actions: [ac("Redactar mensaje"), { name: "Sin orden", command: [] }] }
const l = D.preparar([zorro, correo, { name: "Nada" }], plano)
const n = (q, p) => D.buscar(l, q, p).map(x => x.accion.name)
assert.strictEqual(l.length, 3)                                                    // (sin orden: fuera)
assert.deepStrictEqual(n("privada"), ["Nueva ventana privada"])
assert.deepStrictEqual(n("firefox priv"), ["Nueva ventana privada"])
assert.deepStrictEqual(n("firefox", zorro), ["Nueva ventana", "Nueva ventana privada"])
assert.deepStrictEqual(n("firefox"), [])                                           // si no es la primera, no estorba
assert.deepStrictEqual(n("redactar"), ["Redactar mensaje"])
assert.deepStrictEqual(n("fi", zorro), [])                                         // con dos letras, todavía no
assert.deepStrictEqual(n("correo priv"), [])                                       // la acción es de otra app
