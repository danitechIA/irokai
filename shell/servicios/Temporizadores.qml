pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Hace.js" as Hace
import "../nucleo"

// Quick timers and alarms (created from the launcher: "temporizador 10 min", "alarma 7:30").
// Saved in ~/.local/state/irokai/temporizadores.json, so they survive a desktop restart; one that expired
// while it was off rings on return ("terminó hace un rato").
Singleton {
    id: raiz
    property var lista: []          // [{ id, fin (ms), nombre, etiqueta }], soonest first
    property real ahora: Date.now()
    readonly property var proximo: lista.length ? lista[0] : null
    readonly property string archivo: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/temporizadores.json"

    function poner(l) { lista = l.slice().sort((a, b) => a.fin - b.fin); fichero.setText(JSON.stringify(lista)) }
    function anadir(ms, nombre, etiqueta) {
        const t = { id: Date.now() + "-" + Math.floor(Math.random() * 1000), fin: Date.now() + ms, nombre: nombre || "", etiqueta: etiqueta || "" }
        poner(lista.concat([t])); ahora = Date.now()
        Avisador.avisar(60, ["-i", "alarm-symbolic", "-t", "4000"], Idioma.t("Quitar"), etiqueta || Idioma.t("Temporizador"), Idioma.t("Te aviso a las ") + Reloj.horaDe(new Date(t.fin)), () => raiz.quitar(t.id))
        return t
    }
    function quitar(id) { poner(lista.filter(t => t.id !== id)) }
    function sonar(t, tarde) {
        Quickshell.execDetached(["sh", "-c", 'for i in 1 2 3; do pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null || break; done'])
        Avisador.avisar(3600, ["-i", "alarm-symbolic", "-u", "critical"], Idioma.t("5 min más"),
                                 t.nombre || (t.etiqueta.indexOf("Alarma") === 0 ? Idioma.t("Alarma") : Idioma.t("Se acabó el tiempo")),
                                 (t.nombre && t.nombre === t.etiqueta ? Idioma.t("Se acabó el tiempo") : Idioma.t(t.etiqueta || "Temporizador")) + (tarde ? Idioma.t(" · terminó hace ") + (Idioma.ingles ? Idioma.hace(Hace.hace(t.fin, raiz.ahora)) : Hace.hace(t.fin, raiz.ahora).replace(/^ayer /, "ayer a las ")) + Idioma.t(" (el PC estaba suspendido o apagado)") : ""),
               () => raiz.anadir(300000, t.nombre, t.etiqueta))
    }
    Timer {
        interval: 1000; repeat: true; running: raiz.lista.length > 0
        onTriggered: {
            raiz.ahora = Date.now()
            const vencidos = raiz.lista.filter(t => t.fin <= raiz.ahora)
            if (!vencidos.length) return
            for (const t of vencidos) raiz.sonar(t, raiz.ahora - t.fin > 60000)
            raiz.poner(raiz.lista.filter(t => t.fin > raiz.ahora))
        }
    }
    FileView {
        id: fichero; path: raiz.archivo; atomicWrites: true; printErrors: false
        onLoaded: { try { const l = JSON.parse(text()); if (Array.isArray(l)) raiz.lista = l.filter(t => t && t.fin > 0).sort((a, b) => a.fin - b.fin) } catch (e) {} }
    }
    IpcHandler {
        target: "temporizador"
        function poner(segundos: string, nombre: string): void { // 30 days at most (with 1e400 the end was "Infinity" and the time "Invalid Date")
            const s = parseFloat(segundos); const n = String(nombre || "").slice(0, 80)
            if (s > 0 && s <= 2592000) raiz.anadir(s * 1000, n, n) }
        function quitarTodos(): void { raiz.poner([]) }
        function lista(): string { return JSON.stringify(raiz.lista) }
    }
}
