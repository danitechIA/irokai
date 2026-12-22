.pragma library
// The same notification again (same app, title and text) isn't a second card: it takes the place of the first and says "×2".
// Used for the history (entries) and, through igual(), for the ones on screen.
var RATO = 600000      // ten minutes; the same text the next day is news again

function igual(a, b) { return a.app === b.app && a.titulo === b.titulo && a.cuerpo === b.cuerpo && (a.titulo !== "" || a.cuerpo !== "") }

// history with `e` on top: the equal one from a while ago leaves and its count goes to the new one
function poner(lista, e) {
    const antes = lista.find(x => igual(x, e) && e.hora - x.hora < RATO)
    if (!antes) return [e].concat(lista)
    e.veces = (antes.veces || 1) + 1
    return [e].concat(lista.filter(x => x !== antes))
}
