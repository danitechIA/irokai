import QtQuick
import "../nucleo"

// Deslizador de cristal: pista gruesa redondeada, parte llena del acento, sin bola (como el Centro de control de macOS)
Item {
    id: raiz
    property real valor: 0
    property color tinte: Paleta.acento
    property bool apagado: false        // silenciado: la parte llena en gris (antes no se notaba)
    signal movido(real v)
    implicitHeight: 24; implicitWidth: 160
    function fijar(v) { raiz.movido(Math.max(0, Math.min(1, v))) }
    Rectangle {
        anchors.fill: parent; radius: height / 2; color: Paleta.velo(0.1); clip: true
        Rectangle {
            height: parent.height; radius: height / 2
            width: Math.max(height, parent.width * Math.min(1, raiz.valor))
            color: raiz.apagado ? Paleta.velo(0.28) : raiz.tinte
            Behavior on color { ColorAnimation { duration: Estilo.rapido } }
            Behavior on width { enabled: !zona.pressed; NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
        }
    }
    scale: zona.pressed ? 1.02 : 1
    Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
    ZonaRueda {
        id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onPressed: (m) => raiz.fijar(m.x / width)
        onPositionChanged: (m) => { if (pressed) raiz.fijar(m.x / width) }
        // por encima del 100 % (el volumen llega a 150 % con las teclas) subir con la rueda lo bajaba al 100 %
        onPaso: (s) => { if (s > 0 && raiz.valor >= 1) return; raiz.fijar(raiz.valor + s * 0.05) }
    }
}
