import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// «Hoy» con cara de revista (Centro → Barra → «Panel Hoy»): una sola tarjeta horizontal, como un panel de control de
// escritorio de r/unixporn. Izquierda: el tiempo y la hora en vertical; centro: tu foto (o el sello) y el calendario;
// anillos de CPU, RAM y temperatura; derecha: la música con la carátula en un anillo de progreso. Abajo, la fecha larga.
// Idea tomada de los escritorios de «Anillos» (código propio). Cada zona usa un tono de la paleta (lenguaje visual de Irokai).
Item {
    id: raiz
    implicitWidth: 900; implicitHeight: fila.implicitHeight + pie.implicitHeight + 18
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    readonly property date f: Reloj.fecha
    readonly property var p: Musica.actual
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    readonly property var dias: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property int semana: {   // semana ISO
        const d = new Date(Date.UTC(f.getFullYear(), f.getMonth(), f.getDate())); const n = d.getUTCDay() || 7
        d.setUTCDate(d.getUTCDate() + 4 - n); const ini = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
        return Math.ceil(((d - ini) / 86400000 + 1) / 7)
    }
    readonly property int diaAno: Math.round((new Date(f.getFullYear(), f.getMonth(), f.getDate()) - new Date(f.getFullYear(), 0, 0)) / 86400000)
    readonly property string hh: Qt.formatDateTime(f, Ajustes.a.reloj24 ? "HH" : "hh")
    readonly property string mm: Qt.formatDateTime(f, "mm")
    property string activo: ""
    function leerActivo() { activo = Sistema.encendido() }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: raiz.visible; onTriggered: raiz.leerActivo() }

    RowLayout {
        id: fila
        width: parent.width; spacing: 22

        // ── Tiempo y hora en vertical
        ColumnLayout {
            Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire); Layout.preferredWidth: 150
            RowLayout {
                spacing: Math.round(8 * Estilo.aire)
                Icono { text: raiz.hayT ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 38; color: Paleta.secundario }
                ColumnLayout { spacing: 0
                    Texto { text: raiz.hayT ? raiz.t.actual.temp + "°C" : "—"; font.pixelSize: 22; font.weight: Font.Bold; color: Paleta.secundario }
                    Texto { text: raiz.hayT ? Tiempo.texto(raiz.t.actual.codigo) : "Sin datos"; font.pixelSize: Estilo.textoPeq; color: Paleta.suave } }
            }
            Item { implicitHeight: 6 }
            Texto { Layout.alignment: Qt.AlignHCenter; text: raiz.hh; font.pixelSize: 54; font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
            Column { Layout.alignment: Qt.AlignHCenter; spacing: 5
                Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 3; color: Paleta.acento } } }
            Texto { Layout.alignment: Qt.AlignHCenter; text: raiz.mm; font.pixelSize: 54; font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
            Texto { Layout.alignment: Qt.AlignHCenter; visible: !Ajustes.a.reloj24; text: Qt.formatDateTime(raiz.f, "AP"); color: Paleta.acento; font.weight: Font.DemiBold }
        }

        // ── Foto o sello y calendario
        ColumnLayout {
            Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire)
            Item {
                Layout.alignment: Qt.AlignHCenter; implicitWidth: 78; implicitHeight: 78
                Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.acento; visible: foto.status !== Image.Ready
                    Texto { anchors.centerIn: parent; text: Sistema.kanji; color: Paleta.sobreAcento; font.pixelSize: 24; font.bold: true } }
                Image { id: foto; anchors.fill: parent; visible: false; asynchronous: true; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectCrop
                    source: Irokai.cara ? Irokai.url(Irokai.cara) : "" }
                Rectangle { id: mascara; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: foto; visible: foto.status === Image.Ready
                    maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 2; border.color: Paleta.alfa(Paleta.acento, 0.6) }
            }
            Rectangle {   // «activo 2 h»: desde cuándo está encendido el ordenador
                Layout.alignment: Qt.AlignHCenter; implicitWidth: filaActivo.implicitWidth + 20; implicitHeight: 24; radius: 12
                color: Paleta.alfa(Paleta.acento, 0.14); border.width: 1; border.color: Paleta.alfa(Paleta.acento, 0.3)
                RowLayout { id: filaActivo; anchors.centerIn: parent; spacing: 6
                    Icono { text: "󰔟"; tam: 13; color: Paleta.acento }
                    Texto { text: "activo " + raiz.activo; font.pixelSize: Estilo.textoPeq } }
            }
            Calendario { Layout.preferredWidth: 300; Layout.preferredHeight: 250 }
        }

        // ── Anillos del sistema, con su cifra dentro
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter; spacing: 6
            Medidor { tam: 74; valor: Sistema.cpu; etiqueta: "CPU"; tono: Paleta.acento }
            Medidor { tam: 74; valor: Sistema.ram; etiqueta: "RAM"; tono: Paleta.secundario }
            Medidor { tam: 74; valor: Sistema.temperatura / 100; cifra: Math.round(Sistema.temperatura) + "°"; etiqueta: "TEMP"
                tono: Sistema.temperatura > 85 ? Paleta.error : Paleta.terciario }
        }

        // ── Música: carátula dentro de un anillo de progreso
        ColumnLayout {
            Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter; spacing: Math.round(12 * Estilo.aire)
            Mascota { Layout.alignment: Qt.AlignHCenter; visible: raiz.p === null; tam: 132; despierto: false }
            Item {
                id: disco
                visible: raiz.p !== null
                Layout.alignment: Qt.AlignHCenter; implicitWidth: 132; implicitHeight: 132
                readonly property real avance: raiz.p && raiz.p.length > 0 ? raiz.p.position / raiz.p.length : 0
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Paleta.alfa(Paleta.terciario, 0.2); strokeWidth: 4; fillColor: "transparent"
                        PathAngleArc { centerX: 66; centerY: 66; radiusX: 63; radiusY: 63; startAngle: 120; sweepAngle: 300 } }
                    ShapePath { strokeColor: Paleta.terciario; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 66; centerY: 66; radiusX: 63; radiusY: 63; startAngle: 120; sweepAngle: Math.max(1, 300 * disco.avance) } }
                }
                Rectangle { anchors.centerIn: parent; width: 104; height: 104; radius: 26; color: Paleta.alfa(Paleta.terciario, 0.15); clip: true
                    Image { anchors.fill: parent; source: raiz.p && raiz.p.trackArtUrl ? raiz.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(208, 208); asynchronous: true; visible: status === Image.Ready }
                    Icono { anchors.centerIn: parent; text: "󰝚"; tam: 40; color: Paleta.terciario; visible: !raiz.p || !raiz.p.trackArtUrl } }
                // la posición del reproductor avanza sola solo si alguien la pide
                Timer { interval: 1000; repeat: true; running: raiz.visible && raiz.p !== null && raiz.p.isPlaying; onTriggered: raiz.p.positionChanged() }
            }
            Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: raiz.p ? raiz.p.trackTitle : "Nada sonando"; font.weight: Font.Bold; font.pixelSize: 15 }
            Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: raiz.p ? raiz.p.trackArtist : "Pon música y sale aquí"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter; spacing: Math.round(8 * Estilo.aire); visible: raiz.p !== null
                Boton { icono: "󰒮"; onPulsado: raiz.p.previous() }
                Boton { icono: raiz.p && raiz.p.isPlaying ? "󰏤" : "󰐊"; activo: true; implicitWidth: 56; onPulsado: raiz.p.togglePlaying() }
                Boton { icono: "󰒭"; onPulsado: raiz.p.next() }
            }
        }
    }
    Texto {
        id: pie
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
        color: Paleta.suave; font.pixelSize: Estilo.textoPeq
        text: raiz.dias[raiz.f.getDay()] + " " + raiz.f.getDate() + " de " + raiz.meses[raiz.f.getMonth()] + " de " + raiz.f.getFullYear()
              + "  ·  semana " + raiz.semana + "  ·  día " + raiz.diaAno + " del año"
    }
}
