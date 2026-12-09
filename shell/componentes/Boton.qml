import QtQuick
import "../nucleo"

// Glass button: transparent at rest, softly lit on hover; active = filled with the accent
Item {
    id: raiz
    property string icono: ""
    property string texto: ""
    property bool activo: false
    property real tamIcono: 16
    property color colorActivo: Paleta.acento
    property color sobreActivo: colorActivo === Paleta.acento ? Paleta.sobreAcento : colorActivo === Paleta.secundario ? Paleta.sobreSecundario
                              : colorActivo === Paleta.terciario ? Paleta.sobreTerciario : Paleta.sobreAcento
    property bool izquierda: false
    property bool mayusculas: false
    property color color: "transparent"
    // on a background that's always dark (lock screen): white veil and light text even with a light palette
    property bool sobreOscuro: false
    function velo(a) { return sobreOscuro ? Qt.rgba(1, 1, 1, a) : Paleta.velo(a) }
    readonly property color colorTexto: sobreOscuro ? "#f2f2f2" : Paleta.texto
    property real radius: 12
    signal pulsado()
    signal pulsadoDerecho()
    implicitWidth: fila.implicitWidth + (texto ? 28 : 18)
    implicitHeight: 34
    readonly property bool encima: zona.containsMouse
    Rectangle {
        anchors.fill: parent; radius: Math.min(raiz.radius, height / 2)
        color: raiz.activo ? raiz.colorActivo : raiz.encima ? raiz.velo(0.09) : (raiz.color.a > 0 ? raiz.color : raiz.velo(0.035))
        border.width: 1; border.color: raiz.activo ? "transparent" : raiz.velo(raiz.encima ? 0.12 : 0.05)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
    }
    scale: zona.pressed ? 0.96 : 1
    Behavior on scale { SpringAnimation { spring: 5; damping: 0.4 } }
    Row {
        id: fila; spacing: 8
        anchors.centerIn: raiz.izquierda ? undefined : parent
        x: 14; anchors.verticalCenter: parent.verticalCenter
        Icono { text: raiz.icono; tam: raiz.tamIcono; visible: raiz.icono !== ""; color: raiz.activo ? raiz.sobreActivo : raiz.colorTexto; anchors.verticalCenter: parent.verticalCenter }
        Texto { text: raiz.texto; visible: raiz.texto !== ""; font.weight: Font.Medium
            color: raiz.activo ? raiz.sobreActivo : raiz.colorTexto; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
        id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => m.button === Qt.RightButton ? raiz.pulsadoDerecho() : raiz.pulsado()
    }
}
