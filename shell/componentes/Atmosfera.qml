import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../nucleo"
import "../nucleo/Luna.js" as Luna
import "../nucleo/Cielo.js" as Cielo
import "../servicios"

// "Atmosphere": today's sun arc (sunrise → sunset, with the sun where it is now), the moon phase and four
// gauges (wind, humidity, rain in the next hour, feels-like). Used by the "Hoy" panel; idea taken from the weather panel
// of "Anillos", drawn from scratch. The moon is computed here (synodic cycle), nothing is fetched online.
RowLayout {
    id: at
    spacing: 18
    readonly property var t: Tiempo.datos
    readonly property bool hay: Tiempo.hay && t !== null
    readonly property date ahora: Reloj.fecha
    function minutos(hhmm) { const p = (hhmm || "").split(":"); return p.length < 2 ? -1 : +p[0] * 60 + +p[1] }
    readonly property real sale: Tiempo.hoy ? minutos(Tiempo.hoy.sale) : 7 * 60
    readonly property real pone: Tiempo.hoy ? minutos(Tiempo.hoy.pone) : 20 * 60
    // the arc is the stretch you're in: by day the sun goes from sunrise to sunset; by night the moon, from sunset to sunrise
    // (it used to stay empty from dusk to dawn)
    readonly property var tramo: Cielo.tramo(ahora.getHours() * 60 + ahora.getMinutes(), sale, pone)
    readonly property bool deDia: tramo.dia
    readonly property real avance: tramo.avance
    readonly property int quedan: tramo.quedan
    readonly property color astro: deDia ? Paleta.terciario : Paleta.secundario
    readonly property real fase: Luna.fase(ahora)
    readonly property real luz: Luna.luz(fase)      // 0..1 lit
    readonly property string faseNombre: Idioma.t(Luna.nombre(fase))

    // sun (or moon) arc, with what's left in the middle
    Item {
        id: arco
        implicitWidth: 196; implicitHeight: 90
        readonly property real cx: 98
        readonly property real cy: 70
        readonly property real rx: 82
        readonly property real ry: 60
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Paleta.alfa(at.astro, 0.35); strokeWidth: 2; fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [2, 4]
                PathAngleArc { centerX: arco.cx; centerY: arco.cy; radiusX: arco.rx; radiusY: arco.ry; startAngle: 180; sweepAngle: 180 } }
            ShapePath { strokeColor: at.astro; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: arco.cx; centerY: arco.cy; radiusX: arco.rx; radiusY: arco.ry; startAngle: 180; sweepAngle: Math.max(0.5, 180 * at.avance) } }
        }
        Rectangle { width: 14; height: 14; radius: 7; color: at.astro
            x: arco.cx - Math.cos(Math.PI * at.avance) * arco.rx - 7; y: arco.cy - Math.sin(Math.PI * at.avance) * arco.ry - 7
            Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: Paleta.alfa(at.astro, 0.25); z: -1 } }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; y: 28; spacing: -1
            Texto { anchors.horizontalCenter: parent.horizontalCenter; font.weight: Font.DemiBold
                text: Idioma.duracion(at.quedan) }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.suave
                text: at.deDia ? Idioma.t("para el ocaso") : Idioma.t("para el amanecer") }
        }
        Rectangle { y: arco.cy; x: 6; width: parent.width - 12; height: 1; color: Paleta.alfa(Paleta.texto, 0.15) }
        component Hora: Row {
            property bool amanece
            spacing: 5
            Icono { anchors.verticalCenter: parent.verticalCenter; text: parent.amanece ? "󰖜" : "󰖛"; tam: 13; color: Paleta.suave }
            Texto { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave
                text: Tiempo.hoy ? Reloj.deTexto(parent.amanece ? Tiempo.hoy.sale : Tiempo.hoy.pone) : "—" }
        }
        Hora { anchors.left: parent.left; anchors.bottom: parent.bottom; amanece: at.deDia }
        Hora { anchors.right: parent.right; anchors.bottom: parent.bottom; amanece: !at.deDia }
    }
    Item { Layout.fillWidth: true }
    // moon
    ColumnLayout {
        spacing: 4
        LunaFase { Layout.alignment: Qt.AlignHCenter; width: 44; height: 44; f: at.fase }
        Texto { Layout.alignment: Qt.AlignHCenter; text: at.faseNombre; font.pixelSize: Math.round(11 * Estilo.escala) }
        Texto { Layout.alignment: Qt.AlignHCenter; text: Math.round(at.luz * 100) + "%"; font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.suave }
    }
    Item { Layout.fillWidth: true }
    // gauges
    Repeater {
        model: at.hay ? [
            { v: Math.min(1, at.t.actual.viento / 60), c: at.t.actual.viento + "", s: "km/h", e: Idioma.t("Viento"), tn: Paleta.secundario },
            { v: at.t.actual.humedad / 100, c: at.t.actual.humedad + "%", s: "", e: Idioma.t("Humedad"), tn: Paleta.acento },
            { v: (Tiempo.proximas(1)[0] || { lluvia: 0 }).lluvia / 100, c: (Tiempo.proximas(1)[0] || { lluvia: 0 }).lluvia + "%", s: "", e: Idioma.t("Lluvia"), tn: Paleta.terciario },
            { v: Math.max(0, Math.min(1, (at.t.actual.sensacion + 10) / 50)), c: Tiempo.grados(at.t.actual.sensacion), s: "", e: Idioma.t("Sensación"), tn: at.t.actual.sensacion > 30 ? Paleta.error : Paleta.secundario } ] : []
        Medidor { required property var modelData; tam: 70; valor: modelData.v; cifra: modelData.c; sub: modelData.s; etiqueta: modelData.e; tono: modelData.tn }
    }
}
