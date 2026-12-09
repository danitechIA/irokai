import QtQuick
import QtQuick.Shapes
import "../nucleo"

// Irokai's mascot (original drawing, shapes only): a "bread" kitten that sleeps (closed eyes and zZ) when nothing is
// playing and sways to the music. Takes the look's tone. Inspired by the cats on the "Riel" and "Anillos" panels, but
// it's Irokai's own character, no one else's artwork.
Item {
    id: g
    property color tono: Paleta.acento
    property color tinta: Paleta.fondo
    property bool despierto: false
    property real tam: 120
    implicitWidth: tam; implicitHeight: tam * 0.72
    readonly property real k: tam / 120
    property real vaiven: 0
    SequentialAnimation on vaiven {
        running: g.despierto && g.visible && Rendimiento.efectos; loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 420; easing.type: Easing.InOutSine }
        NumberAnimation { to: -1; duration: 840; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 420; easing.type: Easing.InOutSine }
    }
    Item {
        id: cuerpo
        width: g.tam; height: g.tam * 0.72
        rotation: g.vaiven * 4; transformOrigin: Item.Bottom
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            // tail
            ShapePath { strokeColor: g.tono; strokeWidth: 9 * g.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                startX: 100 * g.k; startY: 74 * g.k
                PathQuad { x: 112 * g.k; y: 46 * g.k; controlX: 122 * g.k; controlY: 70 * g.k } }
            // ears
            ShapePath { fillColor: g.tono; strokeColor: "transparent"
                startX: 22 * g.k; startY: 34 * g.k
                PathLine { x: 28 * g.k; y: 8 * g.k } PathLine { x: 46 * g.k; y: 26 * g.k } }
            ShapePath { fillColor: g.tono; strokeColor: "transparent"
                startX: 62 * g.k; startY: 26 * g.k
                PathLine { x: 80 * g.k; y: 8 * g.k } PathLine { x: 86 * g.k; y: 34 * g.k } }
        }
        // the loaf (body and head in one piece)
        Rectangle { x: 12 * g.k; y: 20 * g.k; width: 92 * g.k; height: 64 * g.k; radius: 30 * g.k; color: g.tono }
        // eyes: little curves when asleep, dots when awake
        Repeater {
            model: [38, 70]
            Item {
                required property var modelData
                x: modelData * g.k - 6 * g.k; y: 42 * g.k; width: 12 * g.k; height: 8 * g.k
                Rectangle { anchors.centerIn: parent; visible: g.despierto; width: 7 * g.k; height: 9 * g.k; radius: width / 2; color: g.tinta }
                Shape { anchors.fill: parent; visible: !g.despierto; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: g.tinta; strokeWidth: 2.5 * g.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        startX: 0; startY: 2 * g.k
                        PathQuad { x: 12 * g.k; y: 2 * g.k; controlX: 6 * g.k; controlY: 9 * g.k } } }
            }
        }
        // "ω" mouth and cheeks
        Shape { x: 46 * g.k; y: 54 * g.k; width: 16 * g.k; height: 8 * g.k; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: g.tinta; strokeWidth: 2 * g.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                startX: 0; startY: 1 * g.k
                PathQuad { x: 8 * g.k; y: 1 * g.k; controlX: 4 * g.k; controlY: 7 * g.k }
                PathQuad { x: 16 * g.k; y: 1 * g.k; controlX: 12 * g.k; controlY: 7 * g.k } } }
        Rectangle { x: 24 * g.k; y: 54 * g.k; width: 10 * g.k; height: 5 * g.k; radius: height / 2; color: Paleta.alfa(Paleta.terciario, 0.7) }
        Rectangle { x: 74 * g.k; y: 54 * g.k; width: 10 * g.k; height: 5 * g.k; radius: height / 2; color: Paleta.alfa(Paleta.terciario, 0.7) }
    }
    // zZ while asleep
    Texto { visible: !g.despierto; x: g.tam * 0.84; y: -g.tam * 0.08; text: "z"; color: g.tono; font.pixelSize: 14 * g.k; font.bold: true }
    Texto { visible: !g.despierto; x: g.tam * 0.94; y: -g.tam * 0.2; text: "Z"; color: g.tono; font.pixelSize: 19 * g.k; font.bold: true }
    // notes while listening
    Texto { visible: g.despierto; x: g.tam * 0.9; y: -g.tam * 0.12 + g.vaiven * 4; text: "♪"; color: g.tono; font.pixelSize: 18 * g.k }
}
