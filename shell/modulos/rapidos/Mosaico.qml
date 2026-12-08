import QtQuick
import "../../nucleo"
import "../../componentes"

// Control del Centro de control (estilo macOS). Formas:
//   "fila":   círculo con el icono (de color si está encendido) + nombre y estado; va dentro de un Modulo
//   "cuadro": botón cuadrado con el icono en un círculo y el nombre debajo
// Clic = encender/apagar; la flecha (conMas) = más opciones.
Item {
    id: raiz
    property string icono
    property string titulo
    property string estado: ""
    property bool activo: false
    property bool conMas: false
    property string forma: "fila"
    signal pulsado()
    signal mas()
    implicitHeight: forma === "cuadro" ? 84 : 46
    scale: zona.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Estilo.rapido } }

    // Fondo del cuadro (la fila no lleva: el Modulo ya es la tarjeta)
    Rectangle { visible: raiz.forma === "cuadro"; anchors.fill: parent; radius: 16
        color: Paleta.velo(zona.containsMouse ? 0.13 : 0.08); border.width: 1; border.color: Paleta.velo(0.08)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } } }

    Rectangle {
        id: circulo
        width: raiz.forma === "cuadro" ? 34 : 32; height: width; radius: width / 2
        x: raiz.forma === "cuadro" ? (raiz.width - width) / 2 : 6
        y: raiz.forma === "cuadro" ? 12 : (raiz.height - height) / 2
        color: raiz.activo ? Paleta.acento : Paleta.velo(0.14)
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
        Icono { anchors.centerIn: parent; text: raiz.icono; tam: 16; color: raiz.activo ? Paleta.sobreAcento : Paleta.texto }
    }
    Column {
        visible: raiz.forma === "fila"
        x: circulo.x + circulo.width + 8; anchors.verticalCenter: parent.verticalCenter
        width: raiz.width - x - (raiz.conMas ? 25 : 6)          // (con la flecha, «No molestar» se cortaba)
        Texto { text: raiz.titulo; font.weight: Font.DemiBold; font.pixelSize: 13; width: parent.width; elide: Text.ElideRight }
        Texto { text: raiz.estado; visible: text !== ""; font.pixelSize: 11; color: Paleta.suave; width: parent.width; elide: Text.ElideRight }
    }
    Texto {
        visible: raiz.forma === "cuadro"
        anchors.horizontalCenter: parent.horizontalCenter; y: circulo.y + circulo.height + 8
        width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        text: raiz.titulo; font.pixelSize: 11; color: Paleta.texto
    }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pulsado() }
    Rectangle {
        visible: raiz.conMas; width: 22; height: 26; radius: 11
        anchors.right: parent.right; anchors.rightMargin: 2; anchors.verticalCenter: parent.verticalCenter
        color: zonaMas.containsMouse ? Paleta.velo(0.12) : "transparent"
        Icono { anchors.centerIn: parent; text: "󰅂"; tam: 13; color: Paleta.suave }
        MouseArea { id: zonaMas; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.mas() }
    }
}
