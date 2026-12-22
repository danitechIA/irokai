pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth as BT
import "BateriaBT.js" as BB
import "../nucleo"

Singleton {
    id: raiz
    readonly property var adaptador: BT.Bluetooth.defaultAdapter
    readonly property bool disponible: adaptador !== null
    readonly property bool encendido: disponible && adaptador.enabled
    readonly property var dispositivos: disponible ? adaptador.devices.values : []
    readonly property bool conectado: dispositivos.some(d => d.connected)
    // what's connected, for the quick settings button; with a single device, its battery too
    readonly property string nombres: { const c = dispositivos.filter(d => d.connected)
        return c.length === 1 ? c.map(d => d.name + (d.batteryAvailable ? " · " + Math.round(d.battery * 100) + " %" : ""))[0] : c.map(d => d.name).join(", ") }
    function alternar() { if (disponible) adaptador.enabled = !adaptador.enabled }
    // Joining a device. A new one was only told to connect, never paired: nothing happened and nothing was said.
    // New: pair → trust (so it comes back by itself next time) → connect
    property var enCurso: null        // the device being joined
    property string fallo: ""         // address of the last one that couldn't be joined
    function conectar(d) {
        if (enCurso || !d || d.connected) return
        fallo = ""; enCurso = d; plazo.restart()
        if (d.paired) d.connect(); else d.pair()
    }
    // (a gamepad showed as a mouse and a speaker as headphones)
    function icono(d) {
        const i = d.icon || ""
        for (const [k, g] of [["gaming", "󰊴"], ["keyboard", "󰌌"], ["input", "󰍽"], ["headset", "󰋋"], ["headphone", "󰋋"], ["audio", "󰓃"], ["phone", "󰏲"], ["computer", "󰌢"]]) if (i.indexOf(k) >= 0) return g
        return "󰂯"
    }
    function olvidar(d) { if (fallo === d.address) fallo = ""; if (enCurso === d) enCurso = null; d.forget() }
    function acabar(bien) {
        const d = enCurso; if (!d) return
        if (!bien) { fallo = d.address; if (d.pairing) d.cancelPair() }
        enCurso = null; plazo.stop(); revisar.stop(); unir.stop()
    }
    Connections {
        target: raiz.enCurso
        function onPairedChanged() { const d = raiz.enCurso; if (d && d.paired) { d.trusted = true; revisar.stop(); unir.restart() } }
        function onConnectedChanged() { const d = raiz.enCurso; if (d && d.connected && d.paired && !unir.running) raiz.acabar(true) }
        function onPairingChanged() { if (raiz.enCurso && !raiz.enCurso.pairing) revisar.restart() }
        function onStateChanged() { if (raiz.enCurso && raiz.enCurso.state === BT.BluetoothDeviceState.Disconnected) revisar.restart() }
    }
    // (pairing leaves some devices linked but without their sound: bluetoothctl asks for the rest, connect() refuses)
    Timer { id: unir; interval: 600; onTriggered: { const d = raiz.enCurso; if (!d) return
        if (d.connected) { Quickshell.execDetached(["bluetoothctl", "connect", d.address]); raiz.acabar(true) } else d.connect() } }
    // BlueZ says "not pairing any more" a moment before "paired": wait before calling it a failure
    Timer { id: revisar; interval: 1500; onTriggered: { const d = raiz.enCurso
        if (d && !d.connected && !d.pairing && d.state === BT.BluetoothDeviceState.Disconnected && !unir.running) raiz.acabar(false) } }
    Timer { id: plazo; interval: 30000; onTriggered: raiz.acabar(false) }
    // headphones (or mouse, keyboard…) running low: notice at 15 % and 5 % (BateriaBT.js)
    property var avisados: ({})
    Timer {
        interval: 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: {
            const ds = dispositivos.map(d => ({ id: d.address, nombre: d.name, conectado: d.connected, hay: d.batteryAvailable, nivel: d.battery }))
            const r = BB.revisar(ds, avisados)
            avisados = r.avisados
            for (const a of r.avisar)
                Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "battery-caution", "-u", a.pc <= 5 ? "critical" : "normal",
                                         a.nombre + Idioma.t(": poca batería"), Idioma.t("Queda un ") + a.pc + " %" + (a.pc <= 5 ? Idioma.t(" · cárgalo pronto") : "")])
        }
    }
}
