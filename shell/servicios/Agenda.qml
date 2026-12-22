pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Events from your iCal calendars (Centre → Settings → Calendars). share/calendario.py downloads them every 15 min to
// ~/.cache/irokai/eventos.json; they're read here, marked on the calendar and announced before each one.
// IPC: calendario actualizar | proximos
Singleton {
    id: raiz
    readonly property var cals: Ajustes.a.calendarios || []
    readonly property bool hay: cals.length > 0
    property var eventos: []
    property var avisados: ({})
    readonly property string cache: Quickshell.env("HOME") + "/.cache/irokai/eventos.json"
    // if a download is already running, run again when it finishes (otherwise one calendar change right after another got lost)
    property bool otraVez: false
    function actualizar() { if (!hay) { eventos = []; return } if (bajar.running) otraVez = true; else bajar.running = true }
    onCalsChanged: Qt.callLater(actualizar)
    Process { id: bajar; command: ["python3", Irokai.share + "/calendario.py"]
        onExited: { archivo.reload(); if (raiz.otraVez) { raiz.otraVez = false; running = true } } }
    Timer { interval: 15 * 60 * 1000; repeat: true; running: raiz.hay; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    // when the network comes back (e.g. a laptop waking up without Wi-Fi), right away instead of waiting for the quarter hour
    Connections { target: Red; function onTipoChanged() { if (Red.tipo !== "ninguna" && raiz.hay) vuelta.restart() } }
    Timer { id: vuelta; interval: 5000; onTriggered: raiz.actualizar() }
    FileView { id: archivo; path: raiz.cache; printErrors: false
        onLoaded: { try { raiz.eventos = raiz.hay ? (JSON.parse(text()).eventos || []) : [] } catch (e) { raiz.eventos = [] } } }

    // a single day's events (for the calendar and "Hoy")
    function delDia(d) {
        const k = Qt.formatDate(d, "yyyy-MM-dd")
        return eventos.filter(e => e.inicio.slice(0, 10) === k || (e.todoDia && e.inicio.slice(0, 10) <= k && e.fin.slice(0, 10) > k))
    }
    // join its video call (calendario.py only keeps https links to known services)
    function entrar(e) { if (/^https:\/\//.test(e.enlace || "")) Quickshell.execDetached(["xdg-open", e.enlace]) }
    function proximos(n) { const ahora = Date.now() / 1000; return eventos.filter(e => e.ts + (e.todoDia ? 86400 : 0) >= ahora).slice(0, n) }

    // Reminder before each event (Centre → Settings → "Remind before")
    Timer {
        interval: 30000; repeat: true; running: raiz.hay && Ajustes.a.calendarioAviso > 0
        onTriggered: {
            const ahora = Date.now() / 1000, antes = Ajustes.a.calendarioAviso * 60
            for (const e of raiz.eventos) {
                if (e.todoDia || e.ts < ahora || e.ts - ahora > antes || raiz.avisados[e.ts + e.titulo]) continue
                raiz.avisados[e.ts + e.titulo] = true
                Avisador.avisar(Ajustes.a.calendarioAviso * 60 + 600, ["-a", "Calendario", "-i", "x-office-calendar", "-h", "string:x-irokai:cita", "-t", "30000"], e.enlace ? Idioma.t("Entrar") : "", e.titulo,
                    Idioma.t("A las ") + Reloj.deTexto(e.inicio.slice(11, 16)) + (e.lugar ? " · " + e.lugar : ""), () => raiz.entrar(e))
            }
        }
    }
    IpcHandler {
        target: "calendario"
        function actualizar(): void { raiz.actualizar() }
        function proximos(): string { return raiz.proximos(10).map(e => e.inicio.slice(0, 16).replace("T", " ") + "  " + e.titulo).join("\n") }
    }
}
