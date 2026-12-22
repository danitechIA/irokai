import QtQuick
import "../nucleo"

// Glass slider: thick rounded track, accent-filled part, no knob (like the macOS Control Centre)
Item {
    id: raiz
    property real valor: 0
    property color tinte: Paleta.acento
    property bool apagado: false        // muted: the filled part turns grey
    property real paso: 0.05            // one wheel step or arrow key
    signal movido(real v)
    implicitHeight: 24; implicitWidth: 160
    function fijar(v) { raiz.movido(Math.max(0, Math.min(1, v))) }
    Rectangle {
        anchors.fill: parent; radius: height / 2; color: Paleta.velo(0.1); clip: true
        Rectangle {
            height: parent.height; radius: height / 2; opacity: raiz.valor > 0.004 ? 1 : 0       // (at 0 it looked like 7 %)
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
        // above 100 % (volume goes up to 150 % with the keys) scrolling up used to drop it back to 100 %
        onPaso: (s) => { if (s > 0 && raiz.valor >= 1) return; raiz.fijar(raiz.valor + s * raiz.paso) }
    }
}
