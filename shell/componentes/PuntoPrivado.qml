import QtQuick
import "../nucleo"
import "../servicios"

// Small dot in the bar's corner while an app listens to the microphone (orange) or takes video: camera or screen (green).
// For the bar shapes without pieces to place; the ones with pieces have "Privacidad". The dark ring keeps it visible on any wallpaper.
Rectangle {
    readonly property bool micro: Sonido.escuchan.length > 0
    width: 9; height: 9; radius: 4.5; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.45)
    color: micro ? "#ff9f0a" : "#30d158"
    visible: opacity > 0; opacity: Sonido.enUso ? 1 : 0; scale: opacity
    Behavior on opacity { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
}
