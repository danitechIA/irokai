import QtQuick
import "../nucleo"

// Interruptor como en macOS/iOS: cápsula con una bola blanca que se desliza con muelle
Item {
    id: raiz
    property bool marcado: false
    property color tinte: Paleta.acento
    property color sobreTinte: Paleta.sobreAcento
    signal cambiado(bool v)
    implicitWidth: 46; implicitHeight: 26
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: raiz.marcado ? raiz.tinte : Paleta.velo(0.14)
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
        Rectangle {
            width: 22; height: 22; radius: 11; y: 2
            x: raiz.marcado ? raiz.width - width - 2 : 2
            color: "white"
            Behavior on x { SpringAnimation { spring: 4; damping: 0.35 } }
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.cambiado(!raiz.marcado) }
}
