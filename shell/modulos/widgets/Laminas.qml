import QtQuick
import "../../nucleo"
import "../../componentes"

// One card of a flip clock: when "valor" changes, the top half falls over the bottom one
Item {
    id: raiz
    property string valor: ""
    property color tinta: Paleta.texto
    property string antes: ""
    property string ahora: ""
    onValorChanged: { if (!ahora || !visible) { ahora = antes = valor; return } antes = ahora; ahora = valor; caida.restart() }
    component Mitad: Item {
        id: m
        property string t: ""
        property bool arriba: true
        width: raiz.width; height: Math.floor(raiz.height / 2) - 1; clip: true
        Rectangle { y: m.arriba ? 0 : -raiz.height + m.height; width: raiz.width; height: raiz.height; radius: Math.min(Estilo.radio, raiz.height * 0.12)
            color: Paleta.capa; border.width: 1; border.color: Paleta.brilloBorde
            Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.rgba(0, 0, 0, m.arriba ? 0.12 : 0) }
            Texto { anchors.centerIn: parent; width: parent.width * 0.84; height: parent.height * 0.9; fontSizeMode: Text.Fit; minimumPixelSize: 12
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: m.t; font.pixelSize: raiz.height * 0.72; font.weight: Font.Bold; font.family: Estilo.fuenteTitulo; color: raiz.tinta } }
    }
    Rectangle { anchors.centerIn: parent; width: parent.width - 2; height: 8; color: Qt.darker(Paleta.capa, 1.9) }   // (the slit: dark, not the wallpaper)
    Mitad { t: raiz.ahora }
    Mitad { t: caida.running ? raiz.antes : raiz.ahora; arriba: false; y: raiz.height - height }
    Mitad { id: cae; visible: caida.running && giroA.angle > -90; t: raiz.antes
        transform: Rotation { id: giroA; axis { x: 1; y: 0; z: 0 } origin.x: cae.width / 2; origin.y: cae.height + 1 } }
    Mitad { id: llega; visible: caida.running && !cae.visible; t: raiz.ahora; arriba: false; y: raiz.height - height
        transform: Rotation { id: giroB; axis { x: 1; y: 0; z: 0 } origin.x: llega.width / 2; origin.y: -1 } }
    SequentialAnimation {
        id: caida
        ScriptAction { script: { giroA.angle = 0; giroB.angle = 90 } }
        NumberAnimation { target: giroA; property: "angle"; to: -90; duration: Estilo.lento * 0.7; easing.type: Easing.InQuad }
        NumberAnimation { target: giroB; property: "angle"; to: 0; duration: Estilo.lento * 0.7; easing.type: Easing.OutBounce }
    }
}
