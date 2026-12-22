import QtQuick
import QtQuick.Shapes
import "../nucleo"
import "../servicios"

// The next 24 hours as one line: the temperature draws a smooth curve, each hour with its icon above and, below, a small bar
// when rain is likely. Every hour is a column; the wheel or a drag moves through them, always stopping on a whole one.
Item {
    id: raiz
    property var horas: Tiempo.hay ? Tiempo.proximas(24) : []
    property color tono: Paleta.secundario
    readonly property int visibles: Math.max(4, Math.min(horas.length || 12, Math.floor(width / (62 * Estilo.escala))))
    readonly property real paso: width / visibles
    readonly property real bajo: horas.length ? Math.min(...horas.map(h => h.temp)) : 0
    readonly property real alto: horas.length ? Math.max(...horas.map(h => h.temp)) : 1
    readonly property bool llueve: horas.some(h => h.lluvia > 10)
    // rows, from top to bottom: hour, icon, temperature riding on the curve, rain
    readonly property real yIcono: Math.round(22 * Estilo.escala)
    readonly property real yCurva: yIcono + Math.round(48 * Estilo.escala)
    readonly property real altoCurva: Math.round(26 * Estilo.escala)
    readonly property real altoLluvia: llueve ? Math.round(20 * Estilo.escala) : 0
    implicitHeight: yCurva + altoCurva + 10 + altoLluvia
    // (a flat day stays in the middle instead of becoming a jagged line out of half a degree)
    function yDe(t) { const r = Math.max(4, alto - bajo), medio = (alto + bajo) / 2; return yCurva + altoCurva * (0.5 - (t - medio) / r) }
    function xDe(i) { return paso * (i + 0.5) }
    // smooth line through every point (Catmull-Rom as Bézier curves), flat at both ends
    readonly property string linea: {
        const p = horas.map((h, i) => [xDe(i), yDe(h.temp)])
        if (p.length < 2) return ""
        let s = "M 0 " + p[0][1] + " L " + p[0][0] + " " + p[0][1]
        for (let i = 0; i < p.length - 1; i++) {
            const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], d = p[Math.min(p.length - 1, i + 2)]
            s += " C " + (b[0] + (c[0] - a[0]) / 6) + " " + (b[1] + (c[1] - a[1]) / 6) + " " + (c[0] - (d[0] - b[0]) / 6) + " " + (c[1] - (d[1] - b[1]) / 6) + " " + c[0] + " " + c[1]
        }
        return s + " L " + paso * p.length + " " + p[p.length - 1][1]
    }

    Flickable {
        id: tira
        anchors.fill: parent; clip: true
        contentWidth: raiz.paso * raiz.horas.length; contentHeight: height
        flickableDirection: Flickable.HorizontalFlick; boundsBehavior: Flickable.StopAtBounds
        function ir(x) { desliza.to = Math.max(0, Math.min(contentWidth - width, Math.round(x / raiz.paso) * raiz.paso)); desliza.restart() }
        onMovementEnded: ir(contentX)
        NumberAnimation { id: desliza; target: tira; property: "contentX"; duration: Estilo.normal; easing.type: Easing.OutCubic }
        RuedaPasos { onPaso: (d) => tira.ir((desliza.running ? desliza.to : tira.contentX) - d * raiz.paso * 2) }

        Rectangle {   // "now"
            x: 2; y: 0; width: raiz.paso - 4; height: parent.height; radius: Math.round(14 * Estilo.radio / 18)
            color: Paleta.alfa(raiz.tono, 0.18); visible: raiz.horas.length > 0
        }
        Shape {
            width: tira.contentWidth; height: tira.height; preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient { y1: raiz.yCurva; y2: raiz.yCurva + raiz.altoCurva + 10
                    GradientStop { position: 0; color: Paleta.alfa(raiz.tono, 0.28) } GradientStop { position: 1; color: Paleta.alfa(raiz.tono, 0) } }
                PathSvg { path: raiz.linea ? raiz.linea + " V " + (raiz.yCurva + raiz.altoCurva + 10) + " H 0 Z" : "" }
            }
            ShapePath { strokeColor: raiz.tono; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: raiz.linea } }
        }
        Repeater {
            model: raiz.horas
            Item {
                id: h
                required property var modelData
                required property int index
                readonly property bool ahora: index === 0
                x: index * raiz.paso; width: raiz.paso; height: tira.height
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: h.ahora ? Idioma.t("Ahora") : Reloj.deTexto(h.modelData.hora)
                    font.pixelSize: Estilo.textoPeq; color: h.ahora ? raiz.tono : Paleta.suave; font.bold: h.ahora }
                Icono { anchors.horizontalCenter: parent.horizontalCenter; y: raiz.yIcono; text: Tiempo.icono(h.modelData.codigo, h.modelData.dia); tam: 18
                    color: h.modelData.lluvia >= 50 ? Paleta.terciario : Paleta.texto }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: raiz.yDe(h.modelData.temp) - height - 5; text: Tiempo.grados(h.modelData.temp); font.weight: Font.DemiBold }
                Rectangle { visible: h.ahora; width: 9; height: 9; radius: 4.5; color: raiz.tono; border.width: 2; border.color: Paleta.texto
                    x: parent.width / 2 - 4.5; y: raiz.yDe(h.modelData.temp) - 4.5 }
                // rain: a bar as wide as it's likely, with its %, only when there's a real chance
                Column {
                    visible: h.modelData.lluvia > 10; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 3; spacing: 1
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: h.modelData.lluvia + "%"; font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.terciario; font.weight: Font.DemiBold }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: Math.max(4, (raiz.paso - 14) * h.modelData.lluvia / 100); height: 3; radius: 1.5; color: Paleta.terciario }
                }
            }
        }
    }
}
