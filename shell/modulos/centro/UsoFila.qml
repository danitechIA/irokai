import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S

// Screen time in the Centre: today's total, the week in bars and the apps that took the most (servicios/Uso.qml)
Item {
    id: raiz
    property color tinte: Paleta.acento
    readonly property real mayor: Math.max(3600, ...S.Uso.semana.map(d => d.total))     // at least an hour of scale: 5 minutes isn't a full bar
    implicitHeight: col.implicitHeight + 28
    Rectangle { anchors.fill: parent; radius: Math.round(16 * Estilo.radio / 18); color: Paleta.velo(0.045) }
    ColumnLayout {
        id: col; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 } spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(18 * Estilo.aire)
            ColumnLayout { spacing: 0; Layout.alignment: Qt.AlignTop; Layout.preferredWidth: Math.round(150 * Estilo.escala)
                Texto { text: Idioma.t("Hoy"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                Texto { text: S.Uso.texto(S.Uso.totalHoy); font.pixelSize: Math.round(24 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.texto } }
            Row {
                id: barras; Layout.fillWidth: true; Layout.preferredHeight: 92; spacing: Math.round(8 * Estilo.aire)
                Repeater { model: S.Uso.semana
                    Item { required property var modelData; required property int index
                        readonly property bool esHoy: index === 6
                        width: (barras.width - 6 * barras.spacing) / 7; height: barras.height
                        Rectangle { anchors { bottom: dia.top; bottomMargin: 4; horizontalCenter: parent.horizontalCenter } width: Math.min(34, parent.width)
                            height: modelData.total ? Math.max(4, (barras.height - dia.height - 4) * modelData.total / raiz.mayor) : 2
                            radius: Math.min(6 * Estilo.radio / 18, height / 2); color: esHoy ? raiz.tinte : Paleta.alfa(raiz.tinte, modelData.total ? 0.4 : 0.18) }
                        Texto { id: dia; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                            text: Idioma.fecha(modelData.fecha, "ddd").slice(0, 3); font.pixelSize: Estilo.textoPeq; color: esHoy ? Paleta.texto : Paleta.suave } } } }
        }
        Texto { visible: !S.Uso.primeras.length; text: Idioma.t("Aún no hay nada de hoy: aparecerá en cuanto uses una app un rato"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        Repeater { model: S.Uso.primeras
            RowLayout { id: ap; required property var modelData; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Texto { text: S.Apps.nombre(ap.modelData.clase); Layout.preferredWidth: Math.round(150 * Estilo.escala); elide: Text.ElideRight; color: Paleta.texto }
                Rectangle { Layout.fillWidth: true; implicitHeight: 6; radius: Math.min(3, Estilo.radio / 6); color: Paleta.velo(0.08)
                    Rectangle { height: 6; radius: parent.radius; color: raiz.tinte; width: Math.max(6, parent.width * ap.modelData.s / Math.max(1, S.Uso.primeras[0].s)) } }
                Texto { text: S.Uso.texto(ap.modelData.s); horizontalAlignment: Text.AlignRight; Layout.preferredWidth: Math.round(80 * Estilo.escala); color: Paleta.suave; font.pixelSize: Estilo.textoPeq } } }
    }
}
