import QtQuick
import "../../nucleo"
import "../../componentes"

// Control Centre control (macOS style). Shapes:
// "fila":   circle with the icon (coloured when on) + name and state; goes inside a Modulo
// "cuadro": square button with the icon in a circle and the name below
// Click = on/off; the arrow (conMas) = more options.
Item {
    id: raiz
    property string icono
    property string titulo
    property string estado: ""
    property bool activo: false
    property bool conMas: false
    property string forma: "fila"
    readonly property alias encima: zona.containsMouse
    signal pulsado()
    signal mas()
    implicitHeight: forma === "cuadro" ? 84 : 46
    scale: zona.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Estilo.rapido } }

    // Square background (the row has none: the Modulo is already the card)
    Rectangle { visible: raiz.forma === "cuadro"; anchors.fill: parent; radius: Math.round(16 * Estilo.radio / 18)
        color: Paleta.velo(zona.containsMouse ? 0.13 : 0.08); border.width: 1; border.color: Paleta.velo(0.08)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } } }

    Rectangle {
        id: circulo
        width: raiz.forma === "cuadro" ? 34 : 32; height: width; radius: width / 2
        x: raiz.forma === "cuadro" ? (raiz.width - width) / 2 : 6
        y: raiz.forma === "cuadro" ? (dosLineas ? 7 : 12) : (raiz.height - height) / 2
        color: raiz.activo ? Paleta.acento : Paleta.velo(0.14)
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
        Icono { anchors.centerIn: parent; text: raiz.icono; tam: 16; color: raiz.activo ? Paleta.sobreAcento : Paleta.texto }
    }
    Column {
        visible: raiz.forma === "fila"
        x: circulo.x + circulo.width + 8; anchors.verticalCenter: parent.verticalCenter
        width: raiz.width - x - (raiz.conMas ? 25 : 6)          // (with the arrow, "No molestar" got cut off)
        Texto { text: raiz.titulo; font.weight: Font.DemiBold; font.pixelSize: Math.round(13 * Estilo.escala); width: parent.width; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
        Texto { text: raiz.estado; visible: text !== ""; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave; width: parent.width; elide: Text.ElideRight }
    }
    // a long name goes on two lines instead of being cut ("Presentac…")
    readonly property bool dosLineas: rotulo.lineCount > 1
    Texto {
        id: rotulo
        visible: raiz.forma === "cuadro"
        anchors.horizontalCenter: parent.horizontalCenter; y: circulo.y + circulo.height + (raiz.dosLineas ? 5 : 8)
        width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; wrapMode: Text.WordWrap; maximumLineCount: 2; lineHeight: 0.95
        text: raiz.titulo; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.texto
    }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pulsado() }
    Rectangle {
        visible: raiz.conMas; width: 22; height: 26; radius: Math.round(11 * Estilo.radioPeq / 12)
        anchors.right: parent.right; anchors.rightMargin: 2; anchors.verticalCenter: parent.verticalCenter
        color: zonaMas.containsMouse ? Paleta.velo(0.12) : "transparent"
        Icono { anchors.centerIn: parent; text: "󰅂"; tam: 13; color: Paleta.suave }
        // (up to the edge and the whole height: missing the little arrow by a few pixels switched the thing on or off)
        MouseArea { id: zonaMas; anchors.fill: parent; anchors.leftMargin: -4; anchors.rightMargin: -8; anchors.topMargin: -10; anchors.bottomMargin: -10; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.mas() }
    }
}
