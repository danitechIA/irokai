import QtQuick
import Quickshell.Widgets
import "../nucleo"

// Your picture (~/.face) with rounded corners (a circle by default); without one, your initial on the accent
Item {
    id: raiz
    property string fuente: ""
    property string inicial: "?"
    property int tam: 36
    property real radio: tam / 2
    implicitWidth: tam; implicitHeight: tam
    Rectangle {
        anchors.fill: parent; radius: raiz.radio; color: Paleta.alfa(Paleta.acento, 0.3); visible: raiz.fuente === "" || foto.status === Image.Error || foto.status === Image.Null
        Texto { anchors.centerIn: parent; text: raiz.inicial; font.pixelSize: Math.round(raiz.tam * 0.5); font.weight: Font.DemiBold; color: Paleta.texto }
    }
    ClippingRectangle {
        anchors.fill: parent; radius: raiz.radio; color: "transparent"; visible: foto.status === Image.Ready
        Image {
            id: foto; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; autoTransform: true
            sourceSize: Qt.size(raiz.tam * 2, raiz.tam * 2); asynchronous: false; cache: true; source: raiz.fuente
        }
    }
}
