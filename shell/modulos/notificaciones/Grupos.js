.pragma library
// Notification centre: each app shows at most MAX notifications; the rest fold into a "Ver N más" row ("Ver menos" when
// expanded), so an app that sends lots (a chat) doesn't fill the panel and bury the others.
const MAX = 3

// agrupada: list already sorted by app (Notificaciones.agrupada) · desplegadas: fully expanded apps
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
