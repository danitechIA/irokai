pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Eventos de tus calendarios iCal (Centro → Ajustes → Calendarios). Los baja share/calendario.py cada 15 min a
// ~/.cache/irokai/eventos.json; aquí se leen, se marcan en el calendario y se avisa antes de cada uno.
// IPC: calendario actualizar | proximos
Singleton {
    id: raiz
    readonly property var cals: Ajustes.a.calendarios || []
    readonly property bool hay: cals.length > 0
    property var eventos: []
    property var avisados: ({})
    readonly property string cache: Quickshell.env("HOME") + "/.cache/irokai/eventos.json"
    // si ya está bajando, se repite al terminar (si no, un cambio de calendarios seguido de otro se perdía)
    property bool otraVez: false
    function actualizar() { if (!hay) { eventos = []; return } if (bajar.running) otraVez = true; else bajar.running = true }
    onCalsChanged: Qt.callLater(actualizar)
    Process { id: bajar; command: ["python3", Irokai.share + "/calendario.py"]
        onExited: { archivo.reload(); if (raiz.otraVez) { raiz.otraVez = false; running = true } } }
    Timer { interval: 15 * 60 * 1000; repeat: true; running: raiz.hay; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    // al volver la red (p. ej. el portátil se despierta sin wifi), al momento en vez de esperar al cuarto de hora
    Connections { target: Red; function onTipoChanged() { if (Red.tipo !== "ninguna" && raiz.hay) vuelta.restart() } }
    Timer { id: vuelta; interval: 5000; onTriggered: raiz.actualizar() }
    FileView { id: archivo; path: raiz.cache; printErrors: false
        onLoaded: { try { raiz.eventos = raiz.hay ? (JSON.parse(text()).eventos || []) : [] } catch (e) { raiz.eventos = [] } } }

    // los de un día (para el calendario y «Hoy»)
    function delDia(d) {
        const k = Qt.formatDate(d, "yyyy-MM-dd")
        return eventos.filter(e => e.inicio.slice(0, 10) === k || (e.todoDia && e.inicio.slice(0, 10) <= k && e.fin.slice(0, 10) > k))
    }
    function proximos(n) { const ahora = Date.now() / 1000; return eventos.filter(e => e.ts + (e.todoDia ? 86400 : 0) >= ahora).slice(0, n) }

    // Aviso antes de cada evento (Centro → Ajustes → «Avisar antes»)
    Timer {
        interval: 30000; repeat: true; running: raiz.hay && Ajustes.a.calendarioAviso > 0
        onTriggered: {
            const ahora = Date.now() / 1000, antes = Ajustes.a.calendarioAviso * 60
            for (const e of raiz.eventos) {
                if (e.todoDia || e.ts < ahora || e.ts - ahora > antes || raiz.avisados[e.ts + e.titulo]) continue
                raiz.avisados[e.ts + e.titulo] = true
                Quickshell.execDetached(["notify-send", "-a", "Calendario", "-i", "x-office-calendar", e.titulo,
                    "A las " + e.inicio.slice(11, 16) + (e.lugar ? " · " + e.lugar : "")])
            }
        }
    }
    IpcHandler {
        target: "calendario"
        function actualizar(): void { raiz.actualizar() }
        function proximos(): string { return raiz.proximos(10).map(e => e.inicio.slice(0, 16).replace("T", " ") + "  " + e.titulo).join("\n") }
    }
}
