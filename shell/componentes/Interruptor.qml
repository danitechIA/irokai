import QtQuick
import "../nucleo"

// Switch as on macOS/iOS: a capsule with a knob that slides with a spring and stretches while pressed.
// The knob takes the colour that reads on the tint: with a white/grey accent (monochrome wallpapers) a white knob
// vanished into a white capsule ("white pills" in Arranque)
Item {
    id: raiz
    property bool marcado: false
    property color tinte: Paleta.acento
    property color sobreTinte: Paleta.sobreAcento
    signal cambiado(bool v)
    implicitWidth: 46; implicitHeight: 26
    readonly property bool claroTinte: (0.2126 * tinte.r + 0.7152 * tinte.g + 0.0722 * tinte.b) > 0.72
    Rectangle {
        id: capsula
        anchors.fill: parent; radius: height / 2
        color: raiz.marcado ? raiz.tinte : Paleta.velo(zona.containsMouse ? 0.2 : 0.14)
        border.width: 1; border.color: raiz.marcado ? Qt.rgba(0, 0, 0, 0.08) : Paleta.velo(0.1)
        Behavior on color { ColorAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        Rectangle {
            id: bola
            readonly property real ancho: zona.pressed ? 28 : 22
            width: ancho; height: 22; radius: 11; y: 2
            x: raiz.marcado ? raiz.width - width - 2 : 2
            color: raiz.marcado && raiz.claroTinte ? raiz.sobreTinte : "white"
            border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.12)
            Behavior on x { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.2 } }
            Behavior on width { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Estilo.normal } }
        }
    }
    MouseArea { id: zona; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.cambiado(!raiz.marcado) }
}
