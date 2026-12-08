import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../nucleo"
import "../servicios"

// «Atmósfera»: el arco del sol de hoy (amanecer → atardecer, con el sol donde está ahora), la fase de la luna y cuatro
// medidores (viento, humedad, lluvia en la próxima hora, sensación). La usa el panel «Hoy»; idea del panel del tiempo de
// «Anillos», dibujo propio. La luna se calcula aquí (ciclo sinódico), sin pedir nada a internet.
RowLayout {
    id: at
    spacing: 18
    readonly property var t: Tiempo.datos
    readonly property bool hay: Tiempo.hay && t !== null
    readonly property date ahora: Reloj.fecha
    function minutos(hhmm) { const p = (hhmm || "").split(":"); return p.length < 2 ? -1 : +p[0] * 60 + +p[1] }
    readonly property real sale: hay && t.dias.length ? minutos(t.dias[0].sale) : 7 * 60
    readonly property real pone: hay && t.dias.length ? minutos(t.dias[0].pone) : 20 * 60
    readonly property real dia: Math.max(0, Math.min(1, (ahora.getHours() * 60 + ahora.getMinutes() - sale) / Math.max(1, pone - sale)))
    readonly property bool deDia: ahora.getHours() * 60 + ahora.getMinutes() >= sale && ahora.getHours() * 60 + ahora.getMinutes() < pone
    // edad de la luna en días (0 = nueva, ~14,8 = llena), desde una luna nueva conocida (6/1/2000 18:14 UTC)
    readonly property real edad: { const d = (ahora.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000; return ((d % 29.530588) + 29.530588) % 29.530588 }
    readonly property real luz: (1 - Math.cos(edad / 29.530588 * 2 * Math.PI)) / 2      // 0..1 iluminada
    readonly property string faseNombre: edad < 1.85 ? "Luna nueva" : edad < 5.54 ? "Creciente" : edad < 9.23 ? "Cuarto creciente" : edad < 12.92 ? "Gibosa creciente"
        : edad < 16.61 ? "Luna llena" : edad < 20.3 ? "Gibosa menguante" : edad < 23.99 ? "Cuarto menguante" : edad < 27.68 ? "Menguante" : "Luna nueva"

    // arco del sol
    Item {
        implicitWidth: 150; implicitHeight: 86
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Paleta.alfa(Paleta.terciario, 0.35); strokeWidth: 2; fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [2, 4]
                PathAngleArc { centerX: 75; centerY: 70; radiusX: 62; radiusY: 54; startAngle: 180; sweepAngle: 180 } }
            ShapePath { strokeColor: Paleta.terciario; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 75; centerY: 70; radiusX: 62; radiusY: 54; startAngle: 180; sweepAngle: Math.max(0.5, 180 * at.dia) } }
        }
        Rectangle { visible: at.deDia; width: 14; height: 14; radius: 7; color: Paleta.terciario
            x: 75 - Math.cos(Math.PI * at.dia) * 62 - 7; y: 70 - Math.sin(Math.PI * at.dia) * 54 - 7
            Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: Paleta.alfa(Paleta.terciario, 0.25); z: -1 } }
        Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 15; x: 6; width: 138; height: 1; color: Paleta.alfa(Paleta.texto, 0.15) }
        Texto { anchors.left: parent.left; anchors.bottom: parent.bottom; text: "󰖜 " + (at.hay ? at.t.dias[0].sale : "—"); font.pixelSize: 11; color: Paleta.suave }
        Texto { anchors.right: parent.right; anchors.bottom: parent.bottom; text: (at.hay ? at.t.dias[0].pone : "—") + " 󰖛"; font.pixelSize: 11; color: Paleta.suave }
    }
    // luna
    ColumnLayout {
        spacing: 4
        Item {
            Layout.alignment: Qt.AlignHCenter; implicitWidth: 44; implicitHeight: 44
            Rectangle { anchors.fill: parent; radius: 22; color: Paleta.alfa(Paleta.texto, 0.12) }
            // la parte iluminada: un círculo claro tapado por otro oscuro desplazado según la fase
            Item {
                anchors.fill: parent; clip: true
                Rectangle { anchors.fill: parent; radius: 22; color: Paleta.texto; opacity: 0.85 }
                Rectangle { width: 44; height: 44; radius: 22; color: Paleta.fondo
                    // creciente: la luz entra por la derecha (la sombra se va a la izquierda); menguante, al revés
                    x: (at.edad < 14.765 ? -1 : 1) * 44 * at.luz
                    visible: at.luz < 0.97 }
            }
        }
        Texto { Layout.alignment: Qt.AlignHCenter; text: at.faseNombre; font.pixelSize: 11 }
        Texto { Layout.alignment: Qt.AlignHCenter; text: Math.round(at.luz * 100) + "%"; font.pixelSize: 10; color: Paleta.suave }
    }
    Item { Layout.fillWidth: true }
    // medidores
    Repeater {
        model: at.hay ? [
            { v: Math.min(1, at.t.actual.viento / 60), c: at.t.actual.viento + "", s: "km/h", e: "Viento", tn: Paleta.secundario },
            { v: at.t.actual.humedad / 100, c: at.t.actual.humedad + "%", s: "", e: "Humedad", tn: Paleta.acento },
            { v: (Tiempo.proximas(1)[0] || { lluvia: 0 }).lluvia / 100, c: (Tiempo.proximas(1)[0] || { lluvia: 0 }).lluvia + "%", s: "", e: "Lluvia", tn: Paleta.terciario },
            { v: Math.max(0, Math.min(1, (at.t.actual.sensacion + 10) / 50)), c: at.t.actual.sensacion + "°", s: "", e: "Sensación", tn: at.t.actual.sensacion > 30 ? Paleta.error : Paleta.secundario } ] : []
        Medidor { required property var modelData; tam: 70; valor: modelData.v; cifra: modelData.c; sub: modelData.s; etiqueta: modelData.e; tono: modelData.tn }
    }
}
