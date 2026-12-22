pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../compositor"
import "Distro.js" as D
import "Teclas.js" as T

// What the status icons say, once for every bar and panel. Each bar shape had its own copy of these conditions and
// they disagreed: one showed "volume_up" at 1 %, another couldn't tell a muted sink from a missing one.
// Icons are Material names (componentes/IconoM.qml turns them into Nerd Font ones without that font).
Singleton {
    id: raiz
    // the distribution's seal, for the bars that carry one
    property string distro: D.PINGUINO
    FileView { path: "/etc/os-release"; printErrors: false; blockLoading: true; onLoaded: raiz.distro = D.sello(text()) }

    readonly property string red: Red.tipo === "cable" ? "lan" : Red.tipo !== "wifi" ? "signal_wifi_off"
        : ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.max(0, Math.min(4, Math.floor(Red.senal / 20)))]
    readonly property string bluetooth: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
    readonly property string avisos: Notificaciones.silencio ? "notifications_off" : Notificaciones.lista.length ? "notifications_unread" : "notifications"
    function volumen(nodo): string {
        const a = nodo ? nodo.audio : null
        return !a || a.muted ? "volume_off" : a.volume > 0.5 ? "volume_up" : a.volume > 0 ? "volume_down" : "volume_mute"
    }
    function micro(nodo): string { const a = nodo ? nodo.audio : null; return !a || a.muted ? "mic_off" : "mic" }

    readonly property bool hayBateria: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery
    readonly property int bateriaPct: hayBateria ? Math.round(UPower.displayDevice.percentage * 100) : 0
    readonly property bool cargando: hayBateria && (UPower.displayDevice.state === UPowerDeviceState.Charging || UPower.displayDevice.state === UPowerDeviceState.PendingCharge)
    readonly property bool bateriaBaja: hayBateria && !cargando && bateriaPct <= 15
    readonly property string bateria: !hayBateria ? "" : cargando ? "battery_charging_full" : bateriaPct > 95 ? "battery_full" : "battery_" + Math.min(6, Math.round(bateriaPct * 0.06)) + "_bar"

    // Keyboard layout: Hyprland tells it when asked and on each change; the other engines keep it themselves
    property string _teclado: ""
    readonly property string teclado: Escena.hyprland ? _teclado : (Escena.m ? Escena.m.teclado || "" : "")
    readonly property string tecladoCorto: T.corto(teclado)
    Process { running: Escena.hyprland; command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { const k = JSON.parse(text).keyboards; const p = k.find(x => x.main) || k[0]; if (p) raiz._teclado = p.active_keymap } catch (e) {} } } }
    Connections { target: Escena; function onRawEvent(e) { if (e.name === "activelayout") raiz._teclado = e.data.split(",").slice(1).join(",") } }
}
