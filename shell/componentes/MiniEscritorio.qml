import QtQuick
import "../nucleo"

// Drawn thumbnail of a desktop (look cards and example desktops in the Centre): where the bar goes and its shape,
// the frame, the dock, the look's colours and the widgets in place. Built from rectangles (not a
// screenshot): cheap, works for any combination and can be seen before applying it. 16:9.
Item {
    id: m
    property var aj: ({})            // the look's settings
    property var colores: ["#88aaff", "#ffffff", "#222233"]
    // the first one is always a colour (a wallpaper without computed colours yet gave "Unable to assign [undefined] to QColor")
    readonly property color c0: (colores && colores.length && colores[0]) ? colores[0] : "#88aaff"
    property var widgets: []
    implicitHeight: Math.round(width * 9 / 16)
    readonly property real e: width / 1920                 // scale relative to a 1920 px screen
    readonly property string pos: aj.barraPosicion || "arriba"
    readonly property bool lado: pos === "izquierda" || pos === "derecha"
    readonly property string cara: aj.barraCara && aj.barraCara !== "auto" ? aj.barraCara : aj.barraFlotante ? "islas" : "menus"
    // each bar face is drawn with one of six shapes: attached, floating (rounded end to end), pieces
    // (three capsules per area), capsule (a single centred one), notch (hanging in the middle) or thin (veil)
    readonly property string forma: ({ menus: "pegada", mono: "pegada", texto: "pegada", tareas: "pegada", riel: "pegada",
        islas: "flotante", colores: "flotante", grupos: "flotante",
        pildoras: "piezas", pastillas: "piezas", burbujas: "piezas", hojas: "piezas",
        capsula: "capsula", muesca: "muesca", fina: "fina", linea: "fina" })[cara] || "pegada"
    readonly property bool flota: forma === "flotante" || forma === "piezas" || forma === "capsula"
    readonly property real grosor: Math.max(4, (aj.barraAlto || 32) * e * 1.6)
    readonly property real marco: aj.marcoPantalla ? Math.max(3, (aj.marcoGrosor || 10) * e * 1.8) : 0
    readonly property color barraColor: Qt.rgba(0.08, 0.08, 0.1, aj.cristal === false ? 0.85 : 0.55)

    Rectangle {
        id: lienzo
        anchors.fill: parent; radius: 8; clip: true
        // "wallpaper": gradient in the look's colours with a soft hill
        gradient: Gradient { orientation: Gradient.Vertical
            GradientStop { position: 0; color: Qt.darker(m.c0, 1.6) }
            GradientStop { position: 1; color: Qt.darker(m.colores[2] || m.c0, 1.2) } }
        Rectangle { width: parent.width * 1.4; height: width; radius: width / 2; x: -parent.width * 0.2; y: parent.height * 0.62
            color: Qt.rgba(1, 1, 1, 0.06) }
        Rectangle { width: parent.width * 0.16; height: width; radius: width / 2; x: parent.width * 0.7; y: parent.height * 0.18
            color: Qt.alpha(m.colores[1] || "#ffffff", 0.35) }

        // frame: border with rounded inner corners (two rectangles: the inner one transparent with a thick border)
        Rectangle {
            visible: m.marco > 0; anchors.fill: parent; anchors.margins: -m.marco * 0.6
            color: "transparent"; radius: m.marco * 2.4; border.width: m.marco * 1.6; border.color: m.barraColor
        }

        // widgets in place (boxes of the usual size; no box means just lines of text)
        Repeater {
            model: m.widgets || []
            Item {
                required property var modelData
                readonly property bool borde: !!modelData.borde && modelData.borde !== "libre"
                readonly property real w: borde ? lienzo.width : ({ dia: 0.26, fecha: 0.22, poema: 0.06, letra: 0.3, barras: 0.3, reloj: 0.14, calendario: 0.14, tiempo: 0.15, sistema: 0.14, musica: 0.17, orbita: 0.12, tareas: 0.15, notas: 0.14 })[modelData.tipo] * lienzo.width || lienzo.width * 0.12
                readonly property real h: borde ? lienzo.height * 0.09 : ({ poema: 0.36, letra: 0.12, dia: 0.13, fecha: 0.18, barras: 0.08, orbita: 0.2, calendario: 0.22, musica: 0.1 })[modelData.tipo] * lienzo.height || lienzo.height * 0.13
                width: w; height: h
                x: borde ? 0 : Math.max(2, Math.min(lienzo.width - w - 2, (modelData.x || 0.5) * lienzo.width - w / 2))
                y: borde ? (modelData.borde === "arriba" ? 0 : lienzo.height - h) : Math.max(2, Math.min(lienzo.height - h - 2, (modelData.y || 0.5) * lienzo.height - h / 2))
                readonly property bool caja: !borde && modelData.fondo !== false && m.aj.widgetsCaja !== "nada" && modelData.tipo !== "poema" && modelData.tipo !== "letra"
                Rectangle { anchors.fill: parent; visible: parent.caja; radius: 3; color: Qt.rgba(0.1, 0.1, 0.12, 0.55); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12) }
                // music bars: a few small bars; everything else: two lines of "text"
                Row { visible: parent.modelData.tipo === "barras"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 1
                    Repeater { model: 18; Rectangle { required property int index; width: 2; height: 2 + Math.abs(Math.sin(index * 0.7)) * parent.parent.h * 0.9; color: m.c0; anchors.bottom: parent.bottom } } }
                Column { visible: parent.modelData.tipo !== "barras"; anchors.centerIn: parent; spacing: 2
                    Rectangle { width: parent.parent.w * 0.6; height: Math.max(2, parent.parent.h * 0.22); radius: 1; color: m.c0 }
                    Rectangle { width: parent.parent.w * 0.4; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.5) } }
            }
        }

        // an open panel (quick settings, next to the bar): its corners, its border and whether it's attached to the bar
        Rectangle {
            id: panelMini
            readonly property bool pegado: !!m.aj.panelOrejas || !!m.aj.panelPegado
            readonly property real hueco: pegado ? 0 : 4
            width: parent.width * 0.2; height: parent.height * 0.34
            x: m.pos === "derecha" ? parent.width - width - m.grosor - hueco : m.pos === "izquierda" ? m.grosor + hueco : parent.width - width - 6
            y: m.pos === "abajo" ? parent.height - height - m.grosor - hueco : m.lado ? 6 : m.grosor + hueco
            radius: Math.max(0, (m.aj.radio === undefined ? 16 : m.aj.radio) * m.e * 1.6)
            topLeftRadius: pegado && m.pos === "arriba" ? 0 : radius; topRightRadius: pegado && m.pos === "arriba" ? 0 : radius
            bottomLeftRadius: pegado && m.pos === "abajo" ? 0 : radius; bottomRightRadius: pegado && m.pos === "abajo" ? 0 : radius
            color: Qt.alpha(Qt.darker(m.colores[2] || "#222233", 1.6), m.aj.cristal === false ? 0.92 : 0.7)
            border.width: m.aj.panelBorde === "acento" ? 1.5 : m.aj.panelBorde === "luz" ? 0.8 : 0
            border.color: m.aj.panelBorde === "acento" ? m.c0 : Qt.rgba(1, 1, 1, 0.3)
            Column { anchors.fill: parent; anchors.margins: parent.width * 0.1; spacing: parent.height * 0.06
                Repeater { model: 3; Rectangle { required property int index; width: panelMini.width * (index === 0 ? 0.5 : 0.8); height: Math.max(2, panelMini.height * 0.08); radius: 1
                    color: index === 0 ? m.c0 : Qt.rgba(1, 1, 1, 0.35) } } }
        }

        // dock
        Rectangle {
            visible: m.aj.dockVisible !== false && !m.aj.dockAutoOcultar && m.pos !== "abajo"
            width: parent.width * 0.3; height: m.grosor * 1.3; radius: height / 2
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: m.marco + 3
            color: m.barraColor; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.15)
            Row { anchors.centerIn: parent; spacing: 3
                Repeater { model: 6; Rectangle { required property int index; width: m.grosor * 0.7; height: width; radius: width / 3; color: Qt.alpha(m.colores[index % 3] || "#fff", 0.9) } } }
        }

        // bar: attached (menus), veil (thin), a floating island or three pills
        Item {
            id: barra
            readonly property real g: m.grosor
            readonly property real hueco: m.flota ? 3 + m.marco * 0.3 : 0
            x: m.pos === "derecha" ? parent.width - g - hueco : hueco
            y: m.pos === "abajo" ? parent.height - g - hueco : hueco
            width: m.lado ? g : parent.width - 2 * hueco
            height: m.lado ? parent.height - 2 * hueco : g
            Rectangle { visible: m.forma === "pegada" || m.forma === "flotante"; anchors.fill: parent; radius: m.forma === "flotante" ? Math.min(m.grosor / 2, 4) : 0; color: m.barraColor }
            Rectangle { visible: m.forma === "fina"; anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.25) }
            Rectangle {   // capsule or notch: a single piece in the middle of the edge
                visible: m.forma === "capsula" || m.forma === "muesca"
                readonly property real largo: (m.lado ? barra.height : barra.width) * (m.forma === "capsula" ? 0.5 : 0.3)
                width: m.lado ? barra.g : largo; height: m.lado ? largo : barra.g
                x: m.lado ? 0 : (barra.width - largo) / 2; y: m.lado ? (barra.height - largo) / 2 : 0
                radius: barra.g / 2; color: m.barraColor
                border.width: m.forma === "capsula" ? 1 : 0; border.color: m.c0
            }
            Repeater {   // pills: three capsules (start, centre, end)
                model: m.forma === "piezas" ? 3 : 0
                Rectangle {
                    required property int index
                    readonly property real largo: (m.lado ? barra.height : barra.width) * (index === 1 ? 0.16 : 0.22)
                    width: m.lado ? barra.g : largo; height: m.lado ? largo : barra.g; radius: barra.g / 2; color: m.barraColor
                    x: m.lado ? 0 : index === 0 ? 0 : index === 1 ? (barra.width - largo) / 2 : barra.width - largo
                    y: m.lado ? (index === 0 ? 0 : index === 1 ? (barra.height - largo) / 2 : barra.height - largo) : 0
                }
            }
            // dots: workspaces at the start, the time at the end
            Rectangle { visible: m.forma !== "capsula" && m.forma !== "muesca"; width: m.lado ? barra.g * 0.35 : barra.g * 1.4; height: m.lado ? barra.g * 1.4 : barra.g * 0.35; radius: 2; color: m.c0
                x: m.lado ? (barra.g - width) / 2 : barra.g * 0.8; y: m.lado ? barra.g * 0.8 : (barra.g - height) / 2 }
            Rectangle { visible: m.forma !== "capsula" && m.forma !== "muesca"; width: m.lado ? barra.g * 0.5 : barra.g * 1.8; height: m.lado ? barra.g * 1.0 : barra.g * 0.35; radius: 1; color: Qt.rgba(1, 1, 1, 0.75)
                x: m.lado ? (barra.g - width) / 2 : barra.width - width - barra.g * 0.8; y: m.lado ? (barra.height - height) / 2 : (barra.g - height) / 2 }
        }
    }
}
