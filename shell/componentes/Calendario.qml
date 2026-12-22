import QtQuick
import QtQuick.Layouts
import "../nucleo"
import "../servicios"

// Month calendar with arrows, starts on Monday and marks today
ColumnLayout {
    id: raiz
    // "today" follows the clock (it changes at midnight even after days of uptime); the text only changes once a day
    readonly property string hoyTxt: Reloj.fecha.toDateString()
    // how many months away from this one; the month itself always comes from the clock (once you had browsed, the widget
    // stayed in December when January came)
    property int salto: 0
    readonly property int total: Reloj.fecha.getFullYear() * 12 + Reloj.fecha.getMonth() + salto
    readonly property int mes: total % 12
    readonly property int anio: Math.floor(total / 12)
    property bool semanas: false         // week number on the left
    // day picked with a click (to see its events); empty = none
    property string elegido: ""
    signal diaPulsado(date d)
    property color acento: Paleta.neon
    readonly property int alto: Math.round(28 * Math.max(1, Estilo.escala))      // a row; with large text the ring around today cut its number
    property bool anillo: false      // today as a ring instead of a filled circle (unboxed on the wallpaper, where colours may be darkened)
    spacing: 6
    function pasarMes(n) { salto += n }
    // in any panel with a calendar: PageUp and PageDown change month, Home goes back to this one
    Shortcut { sequence: "PgUp"; enabled: raiz.visible; onActivated: raiz.pasarMes(-1) }
    Shortcut { sequence: "PgDown"; enabled: raiz.visible; onActivated: raiz.pasarMes(1) }
    Shortcut { sequence: "Home"; enabled: raiz.visible; onActivated: raiz.salto = 0 }
    // wheel over the calendar: next and previous month
    RuedaPasos { onPaso: (s) => raiz.pasarMes(-s) }
    RowLayout {
        Layout.fillWidth: true
        Texto { text: Idioma.locale.standaloneMonthName(raiz.mes) + " " + raiz.anio; font.bold: true; Layout.fillWidth: true; font.capitalization: Font.Capitalize }
        Boton { icono: "󰅁"; implicitHeight: 26; onPulsado: raiz.pasarMes(-1) }
        Boton { icono: "󰃭"; implicitHeight: 26; onPulsado: raiz.salto = 0 }
        Boton { icono: "󰅂"; implicitHeight: 26; onPulsado: raiz.pasarMes(1) }
    }
    RowLayout {
        Layout.fillWidth: true; spacing: 0
        // week numbers (ISO), one per row
        Column {
            visible: raiz.semanas; Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 22
            Texto { width: 22; text: Idioma.ingles ? "W" : "S"; horizontalAlignment: Text.AlignHCenter; color: Paleta.alfa(Paleta.suave, 0.6); font.pixelSize: Estilo.textoPeq }
            Repeater { model: 6
                Item { required property int index; width: 22; height: raiz.alto
                    readonly property int desfase: (new Date(raiz.anio, raiz.mes, 1).getDay() + 6) % 7
                    readonly property int sem: { const d = new Date(Date.UTC(raiz.anio, raiz.mes, index * 7 - desfase + 1)); const n = d.getUTCDay() || 7
                        d.setUTCDate(d.getUTCDate() + 4 - n); return Math.ceil(((d - new Date(Date.UTC(d.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7) }
                    Texto { anchors.centerIn: parent; text: parent.sem; color: Paleta.alfa(raiz.acento, 0.7); font.pixelSize: Estilo.textoPeq } } }
        }
        Grid {
            columns: 7; Layout.fillWidth: true
            readonly property real celda: (raiz.width - (raiz.semanas ? 22 : 0)) / 7
            Repeater { model: Idioma.ingles ? ["M", "T", "W", "T", "F", "S", "S"] : ["L", "M", "X", "J", "V", "S", "D"]
                Texto { required property string modelData; text: modelData; width: parent.celda; horizontalAlignment: Text.AlignHCenter; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
            Repeater {
                model: 42
                Item {
                    required property int index
                    readonly property int desfase: (new Date(raiz.anio, raiz.mes, 1).getDay() + 6) % 7
                    readonly property date dia: new Date(raiz.anio, raiz.mes, index - desfase + 1)
                    readonly property bool esHoy: dia.toDateString() === raiz.hoyTxt
                    width: parent.celda; height: raiz.alto
                    readonly property bool esElegido: raiz.elegido === dia.toDateString()
                    Rectangle { anchors.centerIn: parent; width: raiz.alto - 2; height: width; radius: width / 2; color: raiz.anillo ? "transparent" : raiz.acento; border.width: raiz.anillo ? 2 : 0; border.color: raiz.acento; visible: parent.esHoy }
                    Rectangle { anchors.centerIn: parent; width: raiz.alto; height: width; radius: width / 2; color: "transparent"; border.width: 2; border.color: raiz.acento; visible: parent.esElegido && !parent.esHoy }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { raiz.elegido = raiz.elegido === parent.dia.toDateString() ? "" : parent.dia.toDateString(); raiz.diaPulsado(parent.dia) } }
                    // dot under days that have events in your calendars
                    Rectangle { visible: Agenda.hay && Agenda.delDia(parent.dia).length > 0 && !parent.esHoy; width: 4; height: 4; radius: 2; color: Paleta.terciario
                        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 1 }
                    Texto { anchors.centerIn: parent; text: parent.dia.getDate()
                        color: parent.esHoy && !raiz.anillo ? Paleta.sobreNeon : parent.dia.getMonth() === raiz.mes ? Paleta.texto : Paleta.alfa(Paleta.suave, 0.4) }
                }
            }
        }
    }
}
