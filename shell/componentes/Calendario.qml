import QtQuick
import QtQuick.Layouts
import "../nucleo"
import "../servicios"

// Calendario del mes con flechas, empieza en lunes y marca hoy
ColumnLayout {
    id: raiz
    // «hoy» sigue al reloj (cambia a medianoche aunque el escritorio lleve días encendido); el texto solo cambia una vez al día
    readonly property string hoyTxt: Reloj.fecha.toDateString()
    property int mes: Reloj.fecha.getMonth()
    property int anio: Reloj.fecha.getFullYear()
    property bool semanas: false         // nº de semana a la izquierda
    // día elegido con un clic (para ver sus eventos); vacío = ninguno
    property string elegido: ""
    signal diaPulsado(date d)
    property color acento: Paleta.neon
    spacing: 6
    RowLayout {
        Layout.fillWidth: true
        Texto { text: Qt.locale("es_ES").standaloneMonthName(raiz.mes) + " " + raiz.anio; font.bold: true; Layout.fillWidth: true; font.capitalization: Font.Capitalize }
        Boton { icono: "󰅁"; implicitHeight: 26; onPulsado: { if (raiz.mes === 0) { raiz.mes = 11; raiz.anio-- } else raiz.mes-- } }
        Boton { icono: "󰃭"; implicitHeight: 26; onPulsado: { raiz.mes = Reloj.fecha.getMonth(); raiz.anio = Reloj.fecha.getFullYear() } }
        Boton { icono: "󰅂"; implicitHeight: 26; onPulsado: { if (raiz.mes === 11) { raiz.mes = 0; raiz.anio++ } else raiz.mes++ } }
    }
    RowLayout {
    Layout.fillWidth: true; spacing: 0
    // números de semana (ISO), uno por fila
    Column {
        visible: raiz.semanas; Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 22
        Texto { width: 22; text: "S"; horizontalAlignment: Text.AlignHCenter; color: Paleta.alfa(Paleta.suave, 0.6); font.pixelSize: Estilo.textoPeq }
        Repeater { model: 6
            Item { required property int index; width: 22; height: 28
                readonly property int desfase: (new Date(raiz.anio, raiz.mes, 1).getDay() + 6) % 7
                readonly property int sem: { const d = new Date(Date.UTC(raiz.anio, raiz.mes, index * 7 - desfase + 1)); const n = d.getUTCDay() || 7
                    d.setUTCDate(d.getUTCDate() + 4 - n); return Math.ceil(((d - new Date(Date.UTC(d.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7) }
                Texto { anchors.centerIn: parent; text: parent.sem; color: Paleta.alfa(raiz.acento, 0.7); font.pixelSize: Estilo.textoPeq } } }
    }
    Grid {
        columns: 7; Layout.fillWidth: true
        readonly property real celda: (raiz.width - (raiz.semanas ? 22 : 0)) / 7
        Repeater { model: ["L", "M", "X", "J", "V", "S", "D"]
            Texto { required property string modelData; text: modelData; width: parent.celda; horizontalAlignment: Text.AlignHCenter; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int desfase: (new Date(raiz.anio, raiz.mes, 1).getDay() + 6) % 7
                readonly property date dia: new Date(raiz.anio, raiz.mes, index - desfase + 1)
                readonly property bool esHoy: dia.toDateString() === raiz.hoyTxt
                width: parent.celda; height: 28
                readonly property bool esElegido: raiz.elegido === dia.toDateString()
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: raiz.acento; visible: parent.esHoy }
                Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: "transparent"; border.width: 2; border.color: raiz.acento; visible: parent.esElegido && !parent.esHoy }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: { raiz.elegido = raiz.elegido === parent.dia.toDateString() ? "" : parent.dia.toDateString(); raiz.diaPulsado(parent.dia) } }
                // punto bajo los días con eventos de tus calendarios
                Rectangle { visible: Agenda.hay && Agenda.delDia(parent.dia).length > 0 && !parent.esHoy; width: 4; height: 4; radius: 2; color: Paleta.terciario
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 1 }
                Texto { anchors.centerIn: parent; text: parent.dia.getDate()
                    color: parent.esHoy ? Paleta.sobreNeon : parent.dia.getMonth() === raiz.mes ? Paleta.texto : Paleta.alfa(Paleta.suave, 0.4) }
            }
        }
    }
    }
}
