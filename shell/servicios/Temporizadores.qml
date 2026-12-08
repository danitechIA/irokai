pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Hace.js" as Hace

// Temporizadores y alarmas rápidos (se crean desde el lanzador: «temporizador 10 min», «alarma 7:30»).
// Se guardan en ~/.local/state/irokai/temporizadores.json: sobreviven a reiniciar el escritorio; uno que venció
// mientras estaba apagado avisa al volver («terminó hace un rato»).
Singleton {
    id: raiz
    property var lista: []          // [{ id, fin (ms), nombre, etiqueta }], el más próximo primero
    property real ahora: Date.now()
    readonly property var proximo: lista.length ? lista[0] : null
    readonly property string archivo: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/temporizadores.json"

    function poner(l) { lista = l.slice().sort((a, b) => a.fin - b.fin); fichero.setText(JSON.stringify(lista)) }
    function anadir(ms, nombre, etiqueta) {
        const t = { id: Date.now() + "-" + Math.floor(Math.random() * 1000), fin: Date.now() + ms, nombre: nombre || "", etiqueta: etiqueta || "" }
        poner(lista.concat([t])); ahora = Date.now()
        Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "alarm-symbolic", "-t", "3000", "󰔛 " + (etiqueta || "Temporizador"),
                                 "Te aviso a las " + Qt.formatTime(new Date(t.fin), "HH:mm") + ". Para quitarlo: lanzador → «temporizadores»"])
        return t
    }
    function quitar(id) { poner(lista.filter(t => t.id !== id)) }
    function sonar(t, tarde) {
        Quickshell.execDetached(["sh", "-c", 'for i in 1 2 3; do pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null || break; done'])
        Quickshell.execDetached(["notify-send", "-a", "Irokai", "-u", "critical", "-i", "alarm-symbolic",
                                 t.nombre ? "󰔛 " + t.nombre : (t.etiqueta.indexOf("Alarma") === 0 ? "󰀠 Alarma" : "󰔛 Se acabó el tiempo"),
                                 (t.etiqueta || "Temporizador") + (tarde ? " · terminó hace " + Hace.hace(t.fin, raiz.ahora).replace(/^ayer /, "ayer a las ") + " (el PC estaba suspendido o apagado)" : "")])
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
        function poner(segundos: string, nombre: string): void { // como mucho 30 días (con 1e400 el fin era «Infinity» y la hora «Invalid Date»; auditoría de robustez)
            const s = parseFloat(segundos); const n = String(nombre || "").slice(0, 80)
            if (s > 0 && s <= 2592000) raiz.anadir(s * 1000, n, n) }
        function quitarTodos(): void { raiz.poner([]) }
        function lista(): string { return JSON.stringify(raiz.lista) }
    }
}
