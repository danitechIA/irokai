import QtQuick
import QtQuick.Layouts
import "../nucleo"
import "../servicios"

// The coming days, one per row: icon, chance of rain, and a bar from the low to the high. The bar spans the week's coldest
// to warmest (as on phones); a fixed −5…40 °C range made every bar a similar sliver.
ColumnLayout {
    id: raiz
    property int cuantos: 7
    spacing: 6
    readonly property var dias: Tiempo.dias.slice(0, cuantos)     // (from today on, even with yesterday's saved forecast)
    readonly property real bajo: dias.length ? Math.min(...dias.map(d => d.min)) : 0
    readonly property real alto: dias.length ? Math.max(...dias.map(d => d.max)) : 1
    readonly property real rango: Math.max(1, alto - bajo)
    // the day column fits its longest word ("Today" in bold ran over its icon) and the figures grow with the text
    TextMetrics { id: hoy; text: Idioma.t("Hoy"); font.family: Estilo.fuente; font.pixelSize: Estilo.texto; font.weight: Font.Bold }
    readonly property int anchoDia: Math.max(Math.round(38 * Estilo.escala), Math.ceil(hoy.advanceWidth) + 4)
    readonly property int anchoGrados: Math.round(28 * Math.max(1, Estilo.escala))
    Repeater {
        model: raiz.dias
        RowLayout {
            required property var modelData
            required property int index
            Layout.fillWidth: true; spacing: 6; implicitHeight: 26
            Texto { text: index === 0 ? Idioma.t("Hoy") : Idioma.fecha(new Date(modelData.fecha + "T12:00"), "ddd")
                Layout.preferredWidth: raiz.anchoDia; font.capitalization: Font.Capitalize; font.weight: index === 0 ? Font.Bold : Font.Normal }
            Icono { text: Tiempo.icono(modelData.codigo); tam: 17; Layout.preferredWidth: 22; horizontalAlignment: Text.AlignHCenter }
            Texto { text: modelData.lluvia > 10 ? modelData.lluvia + "%" : ""; color: Paleta.terciario; font.pixelSize: Estilo.textoPeq; Layout.preferredWidth: Math.round(32 * Math.max(1, Estilo.escala)) }
            Texto { text: Tiempo.grados(modelData.min); color: Paleta.suave; Layout.preferredWidth: raiz.anchoGrados; horizontalAlignment: Text.AlignRight }
            Rectangle {
                Layout.fillWidth: true; Layout.minimumWidth: 40; implicitHeight: 6; radius: 3; color: Paleta.velo(0.10)
                Rectangle { x: Math.min(parent.width - width, parent.width * Math.max(0, (modelData.min - raiz.bajo) / raiz.rango))
                    width: Math.max(8, parent.width * (modelData.max - modelData.min) / raiz.rango); height: 6; radius: 3
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Paleta.terciario } GradientStop { position: 1; color: Paleta.secundario } } }
            }
            Texto { text: Tiempo.grados(modelData.max); Layout.preferredWidth: raiz.anchoGrados; horizontalAlignment: Text.AlignRight; font.weight: Font.DemiBold }
        }
    }
}
