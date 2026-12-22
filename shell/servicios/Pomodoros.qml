pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// State of each Pomodoro widget (by uid), shared: if the widget appears on both displays, it's the same timer
// (with separate copies each one counted on its own and the alert fired twice).
Singleton {
    id: raiz
    property var estados: ({})      // uid → { corriendo, descanso, quedan, trabajo, pausa }
    function de(uid, trabajo) { return estados[uid] || { corriendo: false, descanso: false, quedan: trabajo, trabajo: trabajo, pausa: 300 } }
    function poner(uid, e) { const n = Object.assign({}, estados); n[uid] = e; estados = n }
    // with an end time (wall clock): doesn't drift or stall if the PC suspends
    function alternar(uid, trabajo, pausa) {
        const e = Object.assign({}, de(uid, trabajo)); e.corriendo = !e.corriendo; e.trabajo = trabajo; e.pausa = pausa
        if (e.corriendo) e.hasta = Date.now() + e.quedan * 1000
        else { if (e.hasta) e.quedan = Math.max(1, Math.ceil((e.hasta - Date.now()) / 1000)); delete e.hasta }
        poner(uid, e)
    }
    function reiniciar(uid, trabajo) { poner(uid, { corriendo: false, descanso: false, quedan: trabajo, trabajo: trabajo, pausa: de(uid, trabajo).pausa }) }
    function ajustarTrabajo(uid, trabajo) { const e = de(uid, trabajo); if (!e.corriendo && !e.descanso) poner(uid, Object.assign({}, e, { quedan: trabajo, trabajo: trabajo })) }
    // skip to the break, or back to work
    function saltar(uid, trabajo, pausa) {
        const e = Object.assign({}, de(uid, trabajo)); e.trabajo = trabajo; e.pausa = pausa; e.descanso = !e.descanso; e.quedan = e.descanso ? pausa : trabajo
        if (e.corriendo) e.hasta = Date.now() + e.quedan * 1000; else delete e.hasta
        poner(uid, e)
    }
    // the one that is running, for the bar and the lock screen: { quedan, descanso } or null
    readonly property var enMarcha: { for (const k in estados) if (estados[k].corriendo) return estados[k]; return null }
    readonly property bool trabajando: Object.keys(estados).some(k => estados[k].corriendo && !estados[k].descanso)
    readonly property bool callando: trabajando && Ajustes.a.enfoqueSilencio
    // rounds finished today (~/.local/state/irokai/enfoque.json)
    property var registro: ({})
    readonly property var hoy: registro.dia === Qt.formatDate(Reloj.fecha, "yyyy-MM-dd") ? registro : ({ rondas: 0, minutos: 0 })
    function contar(segundos) {
        const d = Qt.formatDate(new Date(), "yyyy-MM-dd"), r = registro.dia === d ? registro : { rondas: 0, minutos: 0 }
        registro = { dia: d, rondas: r.rondas + 1, minutos: r.minutos + Math.round(segundos / 60) }
        fichero.setText(JSON.stringify(registro))
    }
    FileView { id: fichero; path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/enfoque.json"; atomicWrites: true; printErrors: false
        onLoaded: { try { const r = JSON.parse(text()); if (r && r.dia && r.rondas >= 0 && r.minutos >= 0) raiz.registro = r } catch (e) {} } }
    readonly property bool alguno: Object.keys(estados).some(k => estados[k].corriendo)
    Timer {
        interval: 1000; repeat: true; running: raiz.alguno
        onTriggered: {
            const n = Object.assign({}, raiz.estados)
            for (const k in n) {
                const e = n[k]; if (!e.corriendo) continue
                const ahora = Date.now(), hasta = e.hasta || (ahora + e.quedan * 1000)
                const x = Object.assign({}, e, { hasta: hasta, quedan: Math.ceil((hasta - ahora) / 1000) })
                if (x.quedan <= 0) {
                    if (!x.descanso) raiz.contar(x.trabajo)
                    x.descanso = !x.descanso; x.quedan = x.descanso ? x.pausa : x.trabajo; x.hasta = ahora + x.quedan * 1000
                    Avisador.avisar(120, ["-h", "string:x-irokai:ronda"], Idioma.t("Saltar"), x.descanso ? Idioma.t("Descanso") : Idioma.t("A trabajar"), x.descanso ? Idioma.t("Levántate y estira un poco") : Idioma.t("Otra ronda de concentración"),
                        ((uid, toca) => () => { const y = raiz.estados[uid]; if (y && y.corriendo && y.descanso === toca) raiz.saltar(uid, y.trabajo, y.pausa) })(k, x.descanso))       // (only if that round is still the one running)
                }
                n[k] = x
            }
            raiz.estados = n
        }
    }
}
