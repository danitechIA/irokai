pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth as BT
import "BateriaBT.js" as BB

Singleton {
    readonly property var adaptador: BT.Bluetooth.defaultAdapter
    readonly property bool disponible: adaptador !== null
    readonly property bool encendido: disponible && adaptador.enabled
    readonly property var dispositivos: disponible ? adaptador.devices.values : []
    readonly property bool conectado: dispositivos.some(d => d.connected)
    function alternar() { if (disponible) adaptador.enabled = !adaptador.enabled }
    // auriculares (o ratón, teclado…) con poca batería: aviso al 15 % y al 5 % (BateriaBT.js)
    property var avisados: ({})
    Timer {
        interval: 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: {
            const ds = dispositivos.map(d => ({ id: d.address, nombre: d.name, conectado: d.connected, hay: d.batteryAvailable, nivel: d.battery }))
            const r = BB.revisar(ds, avisados)
            avisados = r.avisados
            for (const a of r.avisar)
                Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "battery-caution", "-u", a.pc <= 5 ? "critical" : "normal",
                                         a.nombre + ": poca batería", "Queda un " + a.pc + " %" + (a.pc <= 5 ? " · cárgalo pronto" : "")])
        }
    }
}
