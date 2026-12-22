import QtQuick
import Quickshell
import Quickshell.Io

// The same as EspaciosQuickshell.qml for a Quickshell without WindowManager: share/wayland_directo.py asks the compositor.
Scope {
    id: raiz
    property var grupos: ({})
    function activar(clave) { if (p.running) p.write(clave + "\n") }
    Process {
        id: p; running: true; stdinEnabled: true
        command: ["python3", (Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")) + "/share/wayland_directo.py", "espacios"]
        stdout: SplitParser { onRead: l => { try { raiz.grupos = JSON.parse(l) } catch (e) {} } }
        onExited: c => { if (c === 1) otra.start() }      // 2: this compositor has no workspaces
    }
    Timer { id: otra; interval: 3000; onTriggered: p.running = true }
}
