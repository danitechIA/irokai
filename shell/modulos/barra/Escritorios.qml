import QtQuick
import "../../componentes"
import Quickshell.Hyprland
import "../../nucleo"
import "../../servicios"

// Escritorios: un punto por escritorio; el activo se estira en cápsula del acento con muelle
Item {
    id: raiz
    property var monitor
    readonly property int ultimoUsado: Hyprland.workspaces.values.reduce((m, w) => w.id > 0 ? Math.max(m, w.id) : m, 1)
    readonly property int n: Math.max(Ajustes.a.barraEscritoriosMin, Math.min(10, ultimoUsado))
    readonly property string estilo: Ajustes.a.barraEscritorios
    readonly property var kanjis: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    implicitWidth: fila.implicitWidth
    implicitHeight: 20
    Row {
        id: fila; spacing: 6; anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: raiz.n
            Rectangle {
                id: p
                required property int index
                readonly property int num: index + 1
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                readonly property bool usado: ws !== undefined && ws.toplevels.values.length > 0
                readonly property bool esActivo: num === raiz.activo
                readonly property bool conTexto: raiz.estilo === "numeros" || raiz.estilo === "kanji"
                width: conTexto ? (esActivo ? 30 : 20) : (esActivo ? 26 : 8); height: conTexto ? 20 : 8; radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: conTexto ? (esActivo ? Paleta.acento : "transparent") : esActivo ? Paleta.acento : ws !== undefined && ws.urgent ? Paleta.error : usado ? Paleta.alfa(Paleta.texto, 0.7) : Paleta.alfa(Paleta.texto, 0.22)
                Text { visible: p.conTexto; anchors.centerIn: parent; text: raiz.estilo === "kanji" ? raiz.kanjis[p.index] : p.num
                    color: p.esActivo ? Paleta.sobreAcento : p.usado ? Paleta.texto : Paleta.suave; font.pixelSize: 12; font.bold: p.esActivo; font.family: Estilo.fuente }
                scale: zona.containsMouse && !esActivo ? 1.35 : 1
                Behavior on width { enabled: Ajustes.a.escritoriosMuelle; SpringAnimation { spring: 3.5; damping: 0.32 } }
                Behavior on color { ColorAnimation { duration: Estilo.normal } }
                Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                MouseArea { id: zona; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Hypr.irEscritorio(p.num) }
            }
        }
    }
    ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.NoButton      // (con touchpad, un paso por gesto y no 8)
        onPaso: (s) => Hypr.irEscritorio(s > 0 ? "m-1" : "m+1") }
}
