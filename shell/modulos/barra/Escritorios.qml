import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../componentes"
import "../../compositor"
import "../../nucleo"
import "../../servicios"

// Workspaces, in six shapes (barraEscritorios): dots · numbers · kanji · "apps" (the icons of what's open in each one) ·
// "goma" (still dots and one capsule that stretches as it travels) · "rayas" (thin lines). Red = a window there wants you.
Item {
    id: raiz
    property var monitor
    property bool vertical: false       // (the side bar: the same shapes, standing up)
    readonly property int base: Hypr.base(monitor)
    readonly property int n: Hypr.cuantos(monitor, Ajustes.a.barraEscritoriosMin)
    readonly property string estilo: Ajustes.a.barraEscritorios
    readonly property bool conTexto: estilo === "numeros" || estilo === "kanji"
    readonly property var kanjis: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    implicitWidth: vertical ? 20 : fila.implicitWidth
    implicitHeight: vertical ? fila.implicitHeight : 20

    // different apps of a workspace, in order of opening: ["firefox", "kitty"]
    function clases(ws) {
        const r = []
        for (const t of ws ? ws.toplevels.values : []) { const c = t.lastIpcObject && t.lastIpcObject.class; if (c && r.indexOf(c) < 0) r.push(c) }
        return r
    }

    Grid {
        id: fila; spacing: raiz.estilo === "goma" ? 0 : raiz.estilo === "apps" ? 4 : 6; anchors.centerIn: parent
        columns: raiz.vertical ? 1 : 99; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            model: raiz.n
            Rectangle {
                id: p
                required property int index
                readonly property int num: raiz.base + index + 1
                readonly property var ws: Escena.workspaces.values.find(w => w.id === num)
                readonly property bool usado: ws !== undefined && ws.toplevels.values.length > 0
                readonly property bool esActivo: num === raiz.activo
                readonly property bool reclama: ws !== undefined && !!ws.urgent && !esActivo
                // (a string, so the icons aren't created again each time any window changes its title)
                readonly property string apps: raiz.estilo === "apps" ? raiz.clases(ws).join("\n") : ""
                readonly property color marca: reclama ? Paleta.error : usado ? Paleta.alfa(Paleta.texto, 0.7) : Paleta.alfa(Paleta.texto, 0.22)
                property real largo: raiz.conTexto ? (esActivo ? 30 : 20) : raiz.estilo === "apps" ? (apps ? (raiz.vertical ? iconos.implicitHeight : iconos.implicitWidth) + 12 : esActivo ? 26 : 14)
                    : raiz.estilo === "goma" ? 18 : raiz.estilo === "rayas" ? (esActivo ? 26 : 14) : esActivo ? 26 : 8
                readonly property int grueso: raiz.conTexto || raiz.estilo === "apps" || raiz.estilo === "goma" ? 20 : raiz.estilo === "rayas" ? 4 : 8
                width: raiz.vertical ? grueso : largo; height: raiz.vertical ? largo : grueso; radius: grueso / 2
                color: raiz.conTexto ? (esActivo ? Paleta.acento : reclama ? Paleta.alfa(Paleta.error, 0.3) : "transparent")
                    : raiz.estilo === "goma" ? "transparent"
                    : raiz.estilo === "apps" ? (esActivo ? Paleta.alfa(Paleta.acento, apps ? 0.32 : 0) : reclama ? Paleta.alfa(Paleta.error, 0.35) : apps ? Paleta.velo(0.07) : "transparent")
                    : esActivo ? Paleta.acento : marca
                Text { visible: raiz.conTexto; anchors.centerIn: parent; text: raiz.estilo === "kanji" ? raiz.kanjis[p.index] : p.index + 1
                    color: p.esActivo ? Paleta.sobreAcento : p.reclama ? Paleta.error : p.usado ? Paleta.texto : Paleta.suave; font.pixelSize: 12; font.bold: p.esActivo || p.reclama; font.family: Estilo.fuente }
                Rectangle {     // the dot of "goma", and of an empty workspace in "apps"
                    visible: raiz.estilo === "goma" || (raiz.estilo === "apps" && !p.apps)
                    anchors.centerIn: parent; radius: 3; readonly property int l: raiz.estilo === "apps" && p.esActivo ? 22 : 6
                    width: raiz.vertical ? 6 : l; height: raiz.vertical ? l : 6
                    color: raiz.estilo === "apps" && p.esActivo ? Paleta.acento : p.marca
                }
                Grid {
                    id: iconos; anchors.centerIn: parent; spacing: 4; visible: !!p.apps
                    columns: raiz.vertical ? 1 : 99; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
                    Repeater {
                        model: p.apps ? p.apps.split("\n").slice(0, 4) : []
                        IconImage {
                            required property string modelData
                            readonly property var ficha: DesktopEntries.heuristicLookup(modelData)
                            implicitSize: 14; asynchronous: true
                            source: Irokai.icono(ficha ? ficha.icon : modelData, "application-x-executable"); opacity: p.esActivo || p.reclama ? 1 : 0.75
                        }
                    }
                    Text { readonly property int mas: p.apps ? p.apps.split("\n").length - 4 : 0
                        visible: mas > 0; text: "+" + mas; color: Paleta.suave; font.pixelSize: 10; font.family: Estilo.fuente }
                }
                scale: zona.containsMouse && !esActivo ? (raiz.estilo === "apps" && apps ? 1.08 : 1.35) : 1
                Behavior on largo { enabled: Ajustes.a.escritoriosMuelle; SpringAnimation { spring: 3.5; damping: 0.32 } }
                Behavior on color { ColorAnimation { duration: Estilo.normal } }
                Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                MouseArea { id: zona; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Hypr.irEscritorio(p.num, raiz.monitor) }
            }
        }
    }
    // "goma": the edge in front leaves first and the one behind catches up
    Rectangle {
        id: goma
        readonly property int i: Math.max(0, Math.min(raiz.n - 1, raiz.activo - raiz.base - 1))
        property int antes: 0
        property bool derecha: true
        property real a: i * 18 - 1
        property real b: i * 18 + 19
        onIChanged: { derecha = i > antes; antes = i }
        visible: raiz.estilo === "goma"; radius: 4; color: Paleta.acento
        readonly property real l: Math.max(8, b - a)
        x: raiz.vertical ? 6 : a; y: raiz.vertical ? a : 6; width: raiz.vertical ? 8 : l; height: raiz.vertical ? l : 8
        Behavior on a { enabled: goma.visible; NumberAnimation { duration: goma.derecha ? Estilo.lento : Estilo.rapido; easing.type: Easing.OutCubic } }
        Behavior on b { enabled: goma.visible; NumberAnimation { duration: goma.derecha ? Estilo.rapido : Estilo.lento; easing.type: Easing.OutCubic } }
    }
    ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.NoButton      // (with a touchpad, one step per gesture, not 8)
        onPaso: (s) => Hypr.irEscritorio(s > 0 ? "m-1" : "m+1", raiz.monitor) }
}
