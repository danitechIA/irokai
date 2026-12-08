pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Avisos ligeros de Irokai (cambio de estética, modo, fondo…): «qs … ipc call aviso mostrar <título> <texto> <icono>»
Singleton {
    id: raiz
    property string titulo: ""
    property string texto: ""
    property string icono: "󰋽"
    property int n: 0                 // cambia en cada aviso (para reiniciar el temporizador)
    // nombres de iconos que usa el CLI (Tabler/Freedesktop) → glifos
    readonly property var glifos: ({ "palette": "󰏘", "moon": "󰖔", "sun": "󰖙", "device-gamepad-2": "󰊗", "input-gaming": "󰊗", "battery-eco": "󰌪",
        "movie": "󰕧", "video-x-generic": "󰕧", "photo": "󰸉", "wallpaper": "󰸉", "heart": "󰋑", "bell": "󰂚", "check": "󰄬", "alert-triangle": "󰀪",
        "download": "󰇚", "refresh": "󰑐", "player-record": "󰑋", "player-stop": "󰓛", "keyboard": "󰌌", "info-circle": "󰋽", "info": "󰋽",
        "battery": "󰁹", "battery-charging": "󰂄", "volume": "󰕾", "device-desktop": "󰍹", "lock": "󰌾", "sparkles": "󰙴", "preferences-desktop-theme": "󰏘" })
    // recortados: el aviso es de una línea (ver aviso/Toast.qml: un texto enorme tumbaba el escritorio)
    function mostrar(t, x, i) { titulo = String(t || "").slice(0, 160); texto = String(x || "").slice(0, 240); icono = glifos[i] || (i && i.length <= 2 ? i : "󰋽"); n++ }
    IpcHandler {
        target: "aviso"
        function mostrar(t: string, x: string, i: string): void { raiz.mostrar(t, x, i) }
    }
}
