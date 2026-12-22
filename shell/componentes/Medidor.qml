import QtQuick
import QtQuick.Shapes
import "../nucleo"

// Round gauge (270° arc) with the number inside and a label below: used by the System panel's "gauges" face and the
// magazine-style "Hoy". Idea from the performance panels in "Riel" and "Anillos" (our own code).
Item {
    id: m
    property real valor: 0                 // 0..1
    property string cifra: Math.round(Math.max(0, Math.min(1, valor)) * 100) + "%"
    property string etiqueta: ""
    property string sub: ""
    property string icono: ""
    property color tono: Paleta.acento
    property real tam: 96
    property real grosor: Math.max(4, tam * 0.07)
    property real barrido: 270
    property real inicio: 90 + (360 - barrido) / 2      // where it begins, in degrees (-90 = at the top)
    implicitWidth: tam; implicitHeight: tam + (etiqueta ? 4 : 0)
    readonly property real r: (tam - grosor) / 2
    readonly property real v: Math.max(0, Math.min(1, valor))
    Shape {
        width: m.tam; height: m.tam; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: Paleta.alfa(m.tono, 0.26); strokeWidth: m.grosor; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: m.tam / 2; centerY: m.tam / 2; radiusX: m.r; radiusY: m.r; startAngle: m.inicio; sweepAngle: m.barrido } }
        ShapePath { strokeColor: m.tono; strokeWidth: m.grosor; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: m.tam / 2; centerY: m.tam / 2; radiusX: m.r; radiusY: m.r; startAngle: m.inicio
                sweepAngle: Math.max(0.5, m.barrido * m.v)
                Behavior on sweepAngle { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } } } }
    }
    Column {
        anchors.centerIn: parent; anchors.verticalCenterOffset: m.etiqueta ? -m.tam * 0.03 : 0; spacing: 0
        Icono { anchors.horizontalCenter: parent.horizontalCenter; visible: m.icono !== "" && m.tam < 70; text: m.icono; tam: m.tam * 0.3; color: m.tono }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; visible: m.tam >= 70; text: m.cifra; font.pixelSize: Math.round(m.tam * 0.22); font.weight: Font.DemiBold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; visible: m.sub !== "" && m.tam >= 70; text: m.sub; color: Paleta.suave; 
            // (never wider than the hole of the ring: "Concentración" touched it)
            font.pixelSize: Math.max(10, Math.round(m.tam * (m.tam > 150 ? 0.075 : 0.11))); width: Math.min(implicitWidth, m.tam * 0.72); elide: Text.ElideRight }
    }
    Texto { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: -2; visible: m.etiqueta !== ""
        text: m.etiqueta; color: m.tono; font.pixelSize: Math.max(10, Math.round(m.tam * 0.12)); font.weight: Font.DemiBold }
}
