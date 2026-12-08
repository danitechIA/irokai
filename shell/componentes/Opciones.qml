import QtQuick
import "../nucleo"

// Elegir una opción: pastillas si caben (≤4), o «‹ valor ›» para recorrerlas si son más
Item {
    id: raiz
    property var opciones: []      // textos
    property var valores: []       // valores reales
    property var actual
    property color tinte: Paleta.neon
    signal elegido(var valor)
    readonly property int idx: Math.max(0, valores.indexOf(actual))
    implicitHeight: 32
    implicitWidth: opciones.length <= 4 ? pastillas.implicitWidth : 200
    Row {
        id: pastillas; visible: raiz.opciones.length <= 4; spacing: 4; anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: raiz.opciones
            Boton { required property string modelData; required property int index; texto: modelData; implicitHeight: 30
                activo: raiz.valores[index] === raiz.actual; colorActivo: raiz.tinte; onPulsado: raiz.elegido(raiz.valores[index]) }
        }
    }
    Rectangle {
        visible: raiz.opciones.length > 4; anchors.fill: parent; radius: Estilo.radioPeq; color: Paleta.capaAlta
        Boton { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; icono: "󰅁"; implicitHeight: 30; implicitWidth: 30
            onPulsado: raiz.elegido(raiz.valores[(raiz.idx - 1 + raiz.valores.length) % raiz.valores.length]) }
        Texto { anchors.centerIn: parent; text: raiz.opciones[raiz.idx] || ""; width: parent.width - 70; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
        Boton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icono: "󰅂"; implicitHeight: 30; implicitWidth: 30
            onPulsado: raiz.elegido(raiz.valores[(raiz.idx + 1) % raiz.valores.length]) }
    }
}
