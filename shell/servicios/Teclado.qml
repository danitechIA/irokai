pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"

// Caps Lock, to warn while typing a password (lock screen, admin password). Hyprland knows it per keyboard (hyprctl devices);
// anywhere else, the keyboards' own lights say it. Only polled while someone asks for it (usuarios > 0).
Singleton {
    id: raiz
    property int usuarios: 0
    property bool bloqMayus: false
    function pedir(si) { usuarios = Math.max(0, usuarios + (si ? 1 : -1)); if (!usuarios) bloqMayus = false }
    function leer(texto) {
        if (!Escena.hyprland) return /[1-9]/.test(texto)
        try { return (JSON.parse(texto).keyboards || []).some(k => k.capsLock === true) } catch (e) { return false }
    }
    Timer { interval: 700; repeat: true; triggeredOnStart: true; running: raiz.usuarios > 0; onTriggered: if (!consulta.running) consulta.running = true }
    Process { id: consulta
        command: Escena.hyprland ? ["hyprctl", "devices", "-j"] : ["sh", "-c", "cat /sys/class/leds/*capslock/brightness 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: raiz.bloqMayus = raiz.leer(text) } }
}
