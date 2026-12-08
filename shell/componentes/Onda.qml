import QtQuick
import "../nucleo"

// Barra de progreso ondulada (lo que ya ha sonado ondula; lo que falta, recto): idea de Material 3 Expressive («Pastillas», «Burbujas»),
// dibujo propio. Se puede pulsar o arrastrar para ir a otro punto. Solo se mueve con «activo» y a la vista.
Item {
    id: o
    property real avance: 0            // 0..1
    property bool activo: false
    property color tono: Paleta.acento
    property real amplitud: 3.5
    signal buscar(real fraccion)
    implicitHeight: 22
    property real fase: 0
    readonly property real v: Math.max(0, Math.min(1, arrastre.pressed ? arrastre.f : avance))
    Timer { interval: 40; repeat: true; running: o.activo && o.visible && Rendimiento.efectos; onTriggered: { o.fase = (o.fase + 0.35) % (Math.PI * 2); lienzo.requestPaint() } }
    onVChanged: lienzo.requestPaint()
    onWidthChanged: lienzo.requestPaint()
    onTonoChanged: lienzo.requestPaint()
    Canvas {
        id: lienzo
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d"); c.reset()
            const y = height / 2, x1 = Math.max(0, o.v * width), a = o.activo ? o.amplitud : o.amplitud * 0.4
            c.lineCap = "round"; c.lineWidth = 3
            c.strokeStyle = Qt.rgba(o.tono.r, o.tono.g, o.tono.b, 0.25)
            c.beginPath(); c.moveTo(Math.min(width, x1 + 6), y); c.lineTo(width, y); c.stroke()
            c.strokeStyle = o.tono; c.beginPath()
            for (let x = 0; x <= x1; x += 2) { const yy = y + Math.sin(x / 6 + o.fase) * a; x ? c.lineTo(x, yy) : c.moveTo(x, yy) }
            c.stroke()
        }
    }
    Rectangle { x: o.v * o.width - 2; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 16; radius: 2; color: o.tono }
    MouseArea {
        id: arrastre
        property real f: 0
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onPressed: (m) => f = Math.max(0, Math.min(1, m.x / width))
        onPositionChanged: (m) => { if (pressed) f = Math.max(0, Math.min(1, m.x / width)) }
        onReleased: o.buscar(f)
    }
}
