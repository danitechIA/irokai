// Carga el t() de verdad de shell/nucleo/Idioma.qml con el diccionario inglés y traduce lo que dibujan las tablas:
// filas del Centro (centro_filas.js las genera), widgets, looks, acciones y atajos. Imprime JSON para test_idioma.py.
const fs = require("fs"), path = require("path"), cp = require("child_process")
const R = path.join(__dirname, "..", "..", "..")
const qml = fs.readFileSync(path.join(R, "shell/nucleo/Idioma.qml"), "utf8")
const mapa = JSON.parse(fs.readFileSync(path.join(R, "share/idiomas/en.json"), "utf8"))
const cuerpo = (ini, fin) => { const i = qml.indexOf(ini); if (i < 0) throw new Error("no encuentro " + ini); return qml.slice(i + ini.length, qml.indexOf(fin, i)) }
const huecos = new Function("mapa", cuerpo("readonly property var huecos: {", "\n    }\n"))(mapa)
const t = new Function("mapa", "huecos", "function t(s) {" + cuerpo("function t(s) {", "\n    }\n") + "}\nreturn t")(mapa, huecos)
const metodo = (n, extra) => { const m = new RegExp("function " + n + "\\(s\\) \\{").exec(qml); let i = m.index, j = i + m[0].length, p = 1; while (p) { const c = qml[j++]; p += c === "{" ? 1 : c === "}" ? -1 : 0 }
    return new Function(...Object.keys(extra), qml.slice(i, j) + "\nreturn " + n)(...Object.values(extra)) }
const Locale = { ShortFormat: 1 }, locale = { standaloneMonthName: (i) => ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sept", "Oct", "Nov", "Dec"][i] }
const hace = metodo("hace", { ingles: true, t, locale, Locale }), partes = metodo("partes", { ingles: true, hace })
const casos = JSON.parse(fs.readFileSync(0, "utf8"))
process.stdout.write(JSON.stringify(casos.map(s => [s, process.argv[2] === "--partes" ? partes(s) : t(s)])))
