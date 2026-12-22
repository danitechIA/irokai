.pragma library
// What the launcher finds inside the apps: their own actions ("Nueva ventana privada", "Nuevo correo"), from the .desktop files.
// Tested by dev/ci/pruebas/lanzador_directo.js

function palabras(s) { return s.split(/[\s\-_.,;:()«»]+/).filter(x => x) }

// apps → [{ app, accion, na: words of the app's name, nx: words of the action's }] (once: it is searched on every key)
function preparar(apps, plano) {
    const r = []
    for (const a of apps) for (const x of Array.from(a.actions || []))
        if (x && x.name && Array.from(x.command || []).length) r.push({ app: a, accion: x, na: palabras(plano(a.name)), nx: palabras(plano(x.name)) })
    return r
}

// every word typed starts one of the app's or the action's, and at least one is the action's: "privada", "firefox priv".
// With only the app's name typed ("firefox"), the actions of the first app found
function buscar(lista, q, primera, max) {
    const ps = palabras(q)
    if (q.length < 3 || !ps.length) return []
    const empieza = (l, p) => l.some(w => w.indexOf(p) === 0)
    const r = []
    for (const x of lista) {
        if (!ps.every(p => empieza(x.na, p) || empieza(x.nx, p))) { if (x.app !== primera) continue; r.push({ x: x, p: 0 }); continue }
        const suya = ps.some(p => !empieza(x.na, p))
        if (suya) r.push({ x: x, p: 2 + (ps.some(p => empieza(x.na, p)) ? 1 : 0) }); else if (x.app === primera) r.push({ x: x, p: 0 })
    }
    return r.map((o, i) => ({ o: o, i: i })).sort((a, b) => b.o.p - a.o.p || a.i - b.i).slice(0, max || 4).map(a => ({ app: a.o.x.app, accion: a.o.x.accion, directa: a.o.p > 0 }))
}
