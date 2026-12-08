.pragma library
.import "../../servicios/Hace.js" as Hace
// subtítulo de una copia del portapapeles en el lanzador: «󰐃 Fijado · hace 5 min · 3 líneas · 1200 letras»
function sub(e) {
    const p = []
    if (e.fijado) p.push("󰐃 Fijado")
    if (e.hora) { const h = Hace.hace(e.hora); p.push(h === "ahora" ? "ahora mismo" : /^\d+ (min|h)$/.test(h) ? "hace " + h : h) }
    if (e.tipo === "imagen") p.push("imagen")
    else {
        const l = String(e.valor).split("\n").length
        if (l > 1) p.push(l + " líneas")
        if (e.valor.length > 200) p.push(e.valor.length + " letras")
    }
    return p.join(" · ")
}
