pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state for the bar's "Grabar" piece. "irokai grabar" starts/stops wf-recorder and tells the shell
// over IPC (grabacion empezar|parar); at startup the shell reads the pid file once, in case it was restarted mid-recording.
// While recording, a 2 s check notices if wf-recorder died on its own. Nothing runs while not recording.
Singleton {
    id: raiz
    readonly property string pidf: Quickshell.env("HOME") + "/.local/state/irokai/.grabando"
    property bool activa: false
    property real inicio: 0              // ms since epoch
    property int segundos: 0
    readonly property string tiempo: {
        const s = segundos, h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = s % 60
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : String(m).padStart(2, "0")) + ":" + String(x).padStart(2, "0")
    }
    function alternar() { Quickshell.execDetached(["irokai", "grabar"]) }

    // start time = when the pid file was written (survives a shell restart)
    Process { id: leer; running: true; command: ["sh", "-c", 'f="$1"; [ -f "$f" ] && kill -0 "$(cat "$f")" 2>/dev/null && stat -c %Y "$f"', "_", raiz.pidf]
        stdout: StdioCollector { onStreamFinished: { const t = parseInt(text); if (t > 0) { raiz.inicio = t * 1000; raiz.activa = true } else raiz.activa = false } } }
    Timer { running: raiz.activa; interval: 1000; repeat: true; triggeredOnStart: true
        onTriggered: raiz.segundos = Math.max(0, Math.round((Date.now() - raiz.inicio) / 1000)) }
    Timer { running: raiz.activa; interval: 2000; repeat: true; onTriggered: if (!leer.running) leer.running = true }

    IpcHandler {
        target: "grabacion"
        function empezar(): void { raiz.inicio = Date.now(); raiz.segundos = 0; raiz.activa = true }
        function parar(): void { raiz.activa = false }
        function estado(): string { return raiz.activa ? "grabando " + raiz.tiempo : "parada" }
    }
}
