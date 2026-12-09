pragma Singleton
import QtQuick
import Quickshell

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
                    x.descanso = !x.descanso; x.quedan = x.descanso ? x.pausa : x.trabajo; x.hasta = ahora + x.quedan * 1000
                    Quickshell.execDetached(["notify-send", "-a", "Irokai", x.descanso ? "Descanso" : "A trabajar", x.descanso ? "Levántate y estira un poco" : "Otra ronda de concentración"])
                }
                n[k] = x
            }
            raiz.estados = n
        }
    }
}
