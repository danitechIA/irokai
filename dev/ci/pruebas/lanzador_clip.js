// node: Hace.hace y Clip.sub (subtítulo de las copias del portapapeles en el lanzador)
const fs = require("fs"), path = require("path")
const raiz = path.join(__dirname, "../../..")
const lee = f => fs.readFileSync(path.join(raiz, f), "utf8").replace(/^\.(pragma|import).*$/gm, "")
const Hace = new Function(lee("shell/servicios/Hace.js") + "; return { hace }")()
const Clip = new Function("Hace", lee("shell/modulos/lanzador/Clip.js") + "; return { sub }")(Hace)
const ya = new Date(2026, 11, 2, 12, 0).getTime()
const out = {
    ahora: Hace.hace(ya - 20000, ya), min: Hace.hace(ya - 5 * 60000, ya), h: Hace.hace(ya - 2 * 3600000, ya),
    ayer: Hace.hace(new Date(2026, 11, 1, 8, 5).getTime(), ya), fecha: Hace.hace(new Date(2026, 10, 29, 9).getTime(), ya),
}
const realNow = Date.now
Date.now = () => ya
out.sub1 = Clip.sub({ tipo: "texto", valor: "a\nb\nc", fijado: false, hora: ya - 5 * 60000 })
out.sub2 = Clip.sub({ tipo: "texto", valor: "x", fijado: true, hora: new Date(2026, 10, 29, 9).getTime() })
out.sub3 = Clip.sub({ tipo: "imagen", valor: "/a.png", fijado: false, hora: ya })
out.sub4 = Clip.sub({ tipo: "texto", valor: "viejo sin hora", fijado: false })
Date.now = realNow
console.log(JSON.stringify(out))
