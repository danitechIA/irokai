pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "Sonido.js" as J

// Devices, apps that are playing, and who is using the microphone or a video stream. One place for the Sound view and all the bars.
Singleton {
    id: raiz
    readonly property var salidas: Pipewire.nodes.values.filter(J.esSalida)
    readonly property var micros: Pipewire.nodes.values.filter(J.esMicro)
    readonly property var corrientes: Pipewire.nodes.values.filter(n => n.isStream)
    readonly property var apps: corrientes.filter(J.suena)
    readonly property var escuchan: J.nombres(corrientes.filter(J.escucha))
    readonly property var video: J.nombres(corrientes.filter(J.video))
    readonly property bool enUso: escuchan.length > 0 || video.length > 0
    PwObjectTracker { objects: raiz.corrientes.filter(n => raiz.sueltos.indexOf(n.id) < 0) }
    // Quickshell loses the volume of about 2 in 5 apps that start playing while it runs: "0 %" and a bar that did nothing.
    // Letting go of the node and following it again reads it properly
    property var sueltos: []
    property int repasos: 0
    onCorrientesChanged: { repasos = 0; repasar.restart() }
    Timer { id: repasar; interval: 1000; onTriggered: {
        const malos = J.sinVolumen(raiz.corrientes); if (!malos.length || raiz.repasos >= 5) return
        raiz.repasos++; raiz.sueltos = malos; volver.restart() } }
    Timer { id: volver; interval: 60; onTriggered: { raiz.sueltos = []; repasar.restart() } }
    // keys of the quick settings, whatever their face: ↑/↓ volume, M mute, ←/→ brightness
    function tecla(k) {
        const a = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        const v = k.key === Qt.Key_Up ? 0.05 : k.key === Qt.Key_Down ? -0.05 : 0, b = k.key === Qt.Key_Right ? 0.05 : k.key === Qt.Key_Left ? -0.05 : 0
        if (v && a) { a.muted = false; a.volume = Math.max(0, Math.min(Math.max(1, a.volume), a.volume + v)) }      // (boosted above 100 % it isn't cut down)
        else if (b && Pantalla.hayBrillo) Pantalla.fijarBrillo(Pantalla.brillo + b)
        else if (k.key === Qt.Key_M && a) a.muted = !a.muted
        else return false
        return true
    }
    function iconoSalida(n) { return J.iconoSalida(n) }
    function nombre(n) { return J.nombre(n) }
    function icono(n) {
        const _ = DesktopEntries.applications.values.length      // (the list of apps may load after the first question)
        for (const p of J.pistas(n)) { const d = DesktopEntries.heuristicLookup(p); if (d && d.icon) return Irokai.icono(d.icon, "application-x-executable") }
        return ""
    }
}
