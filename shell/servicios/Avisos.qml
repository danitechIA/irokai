pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Lightweight Irokai notices (look, mode, wallpaper changed…): "qs … ipc call aviso mostrar <title> <text> <icon>"
Singleton {
    id: raiz
    property string titulo: ""
    property string texto: ""
    property string icono: "󰋽"
    property int n: 0                 // changes on every notice (to restart the timer)
    // icon names the CLI uses (Tabler/Freedesktop) → glyphs
    readonly property var glifos: ({ "palette": "󰏘", "moon": "󰖔", "sun": "󰖙", "device-gamepad-2": "󰊗", "input-gaming": "󰊗", "battery-eco": "󰌪",
        "movie": "󰕧", "video-x-generic": "󰕧", "photo": "󰸉", "wallpaper": "󰸉", "heart": "󰋑", "bell": "󰂚", "check": "󰄬", "alert-triangle": "󰀪",
        "download": "󰇚", "refresh": "󰑐", "player-record": "󰑋", "player-stop": "󰓛", "keyboard": "󰌌", "info-circle": "󰋽", "info": "󰋽",
        "battery": "󰁹", "battery-charging": "󰂄", "volume": "󰕾", "device-desktop": "󰍹", "lock": "󰌾", "sparkles": "󰙴", "preferences-desktop-theme": "󰏘" })
    // truncated: a notice is one line (see aviso/Toast.qml: a huge text brought the desktop down)
    function mostrar(t, x, i) { titulo = String(t || "").slice(0, 160); texto = String(x || "").slice(0, 240); icono = glifos[i] || (i && i.length <= 2 ? i : "󰋽"); n++ }
    IpcHandler {
        target: "aviso"
        function mostrar(t: string, x: string, i: string): void { raiz.mostrar(t, x, i) }
    }
}
