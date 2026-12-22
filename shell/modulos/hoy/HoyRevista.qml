import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Hoy" as a magazine (Centre → Bar → "Panel Hoy"): a single horizontal card, like a desktop control panel
// from r/unixporn. Left: weather and the time written vertically; centre: your picture (or the seal) and the calendar;
// CPU, RAM and temperature rings; right: music with the artwork in a progress ring. At the bottom, the long date.
// Idea from the "Anillos" desktops (our own code). Each area uses a palette tone (Irokai's visual language).
Item {
    id: raiz
    implicitWidth: 900; implicitHeight: fila.implicitHeight + pie.implicitHeight + 18
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    readonly property date f: Reloj.fecha
    readonly property var p: Musica.actual
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    readonly property var dias: [Idioma.t("Domingo"), Idioma.t("Lunes"), Idioma.t("Martes"), Idioma.t("Miércoles"), Idioma.t("Jueves"), Idioma.t("Viernes"), Idioma.t("Sábado")]
    readonly property int semana: {   // ISO week
        const d = new Date(Date.UTC(f.getFullYear(), f.getMonth(), f.getDate())); const n = d.getUTCDay() || 7
        d.setUTCDate(d.getUTCDate() + 4 - n); const ini = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
        return Math.ceil(((d - ini) / 86400000 + 1) / 7)
    }
    readonly property int diaAno: Math.round((new Date(f.getFullYear(), f.getMonth(), f.getDate()) - new Date(f.getFullYear(), 0, 0)) / 86400000)
    readonly property string hh: Reloj.horasDe(f)
    readonly property string mm: Qt.formatDateTime(f, "mm")
    property string activo: ""
    function leerActivo() { activo = Sistema.encendido() }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: raiz.visible; onTriggered: raiz.leerActivo() }

    RowLayout {
        id: fila
        width: parent.width; spacing: 22

        // ── Weather and vertical time
        ColumnLayout {
            Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire); Layout.preferredWidth: 150
            RowLayout {
                spacing: Math.round(12 * Estilo.aire)
                Icono { text: raiz.hayT ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 38; color: Paleta.secundario }
                ColumnLayout { spacing: 0
                    Texto { text: raiz.hayT ? Tiempo.grados(raiz.t.actual.temp, true) : "—"; font.pixelSize: Math.round(22 * Estilo.escala); font.weight: Font.Bold; color: Paleta.secundario }
                    Texto { text: raiz.hayT ? Tiempo.texto(raiz.t.actual.codigo) : Idioma.t("Sin datos"); font.pixelSize: Estilo.textoPeq; color: Paleta.suave } }
            }
            Item { implicitHeight: 6 }
            Texto { Layout.alignment: Qt.AlignHCenter; text: raiz.hh; font.pixelSize: Math.round(54 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
            Column { Layout.alignment: Qt.AlignHCenter; spacing: 5
                Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 3; color: Paleta.acento } } }
            Texto { Layout.alignment: Qt.AlignHCenter; text: raiz.mm; font.pixelSize: Math.round(54 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
            Texto { Layout.alignment: Qt.AlignHCenter; visible: !Ajustes.a.reloj24; text: Qt.formatDateTime(raiz.f, "AP"); color: Paleta.acento; font.weight: Font.DemiBold }
        }

        // ── Picture or seal, and calendar
        ColumnLayout {
            Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire)
            Item {
                Layout.alignment: Qt.AlignHCenter; implicitWidth: 78; implicitHeight: 78
                Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.acento; visible: foto.status !== Image.Ready
                    Texto { anchors.centerIn: parent; text: Sistema.kanji; color: Paleta.sobreAcento; font.pixelSize: Math.round(24 * Estilo.escala); font.bold: true } }
                Image { id: foto; anchors.fill: parent; visible: false; asynchronous: true; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectCrop
                    source: Irokai.cara ? Irokai.url(Irokai.cara) : "" }
                Rectangle { id: mascara; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: foto; visible: foto.status === Image.Ready
                    maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 2; border.color: Paleta.alfa(Paleta.acento, 0.6) }
            }
            Rectangle {   // "activo 2 h": how long the computer has been on
                Layout.alignment: Qt.AlignHCenter; implicitWidth: filaActivo.implicitWidth + 20; implicitHeight: 24; radius: Math.round(12 * Estilo.radioPeq / 12)
                color: Paleta.alfa(Paleta.acento, 0.14); border.width: 1; border.color: Paleta.alfa(Paleta.acento, 0.3)
                RowLayout { id: filaActivo; anchors.centerIn: parent; spacing: 6
                    Icono { text: "󰔟"; tam: 13; color: Paleta.acento }
                    Texto { text: Idioma.t("activo ") + raiz.activo; font.pixelSize: Estilo.textoPeq } }
            }
            Calendario { Layout.preferredWidth: 300; Layout.preferredHeight: Math.max(250, implicitHeight) }
        }

        // ── System rings, with their number inside
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter; spacing: 6
            Medidor { tam: 74; valor: Sistema.cpu; etiqueta: "CPU"; tono: Paleta.acento }
            Medidor { tam: 74; valor: Sistema.ram; etiqueta: "RAM"; tono: Paleta.secundario }
            Medidor { tam: 74; valor: Sistema.temperatura / 100; cifra: Math.round(Sistema.temperatura) + "°"; etiqueta: "TEMP"
                tono: Sistema.temperatura > 85 ? Paleta.error : Paleta.terciario }
        }

        // ── Music: artwork inside a progress ring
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
                Rectangle { anchors.centerIn: parent; width: 104; height: 104; radius: Math.round(26 * Estilo.radio / 18); color: Paleta.alfa(Paleta.terciario, 0.15); clip: true
                    Image { anchors.fill: parent; source: raiz.p && raiz.p.trackArtUrl ? raiz.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(208, 208); asynchronous: true; visible: status === Image.Ready }
                    Icono { anchors.centerIn: parent; text: "󰝚"; tam: 40; color: Paleta.terciario; visible: !raiz.p || !raiz.p.trackArtUrl } }
                // the player position only advances on its own if someone asks for it
                Timer { interval: 1000; repeat: true; running: raiz.visible && raiz.p !== null && raiz.p.isPlaying; onTriggered: raiz.p.positionChanged() }
            }
            Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: raiz.p ? raiz.p.trackTitle : Idioma.t("Nada sonando"); font.weight: Font.Bold; font.pixelSize: Math.round(15 * Estilo.escala) }
            Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: raiz.p ? raiz.p.trackArtist : Idioma.t("Pon música y sale aquí"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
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
        text: (Idioma.ingles ? Idioma.fecha(raiz.f, "dddd d MMMM yyyy") : raiz.dias[raiz.f.getDay()] + " " + raiz.f.getDate() + " de " + raiz.meses[raiz.f.getMonth()] + " de " + raiz.f.getFullYear())
              + Idioma.t("  ·  semana ") + raiz.semana + Idioma.t("  ·  día ") + raiz.diaAno + Idioma.t(" del año")
    }
}
