// node: Hex.texto (portapapeles): textos cortados a mitad de un carácter no se pierden
const fs = require("fs"), path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../../../shell/servicios/Hex.js"), "utf8").replace(".pragma library", "")
const H = new Function(src + "; return { texto }")()
const hex = s => Buffer.from(s, "utf8").toString("hex")
const out = {}
out.normal = H.texto(hex("hola ñandú 🎌\nlínea 2"))
const h = hex("adiós 🎌"); out.cortado1 = H.texto(h.slice(0, -2)); out.cortado3 = H.texto(h.slice(0, -6))
out.impar = H.texto(hex("abc") + "e")
out.vacio = H.texto("")
console.log(JSON.stringify(out))
