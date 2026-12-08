.pragma library
// Centro de avisos: cada app enseña como mucho MAX avisos; el resto se pliega en una fila «Ver N más» (y «Ver menos» al
// desplegarla). Antes una app que mandaba muchos (un chat) llenaba el panel y tapaba a las demás.
const MAX = 3

// agrupada: lista ya ordenada por app (Notificaciones.agrupada) · desplegadas: apps abiertas del todo
function vista(agrupada, desplegadas) {
    const cuenta = {}
    for (const n of agrupada) cuenta[n.app] = (cuenta[n.app] || 0) + 1
    const r = [], vistos = {}
    for (const n of agrupada) {
        const k = (vistos[n.app] = (vistos[n.app] || 0) + 1)
        const abierta = desplegadas.indexOf(n.app) >= 0
        if (k <= MAX || abierta) r.push(n)
        if (cuenta[n.app] > MAX) {
            if (!abierta && k === MAX) r.push({ app: n.app, id: "mas:" + n.app, mas: cuenta[n.app] - MAX })
            if (abierta && k === cuenta[n.app]) r.push({ app: n.app, id: "menos:" + n.app, menos: true })
        }
    }
    return r
}
