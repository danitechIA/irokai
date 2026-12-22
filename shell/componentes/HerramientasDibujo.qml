import QtQuick
import "../nucleo"

// Toolbar of a Dibujo: tools, colours, thickness, undo and redo, plus whatever each window adds at the end.
// Above it, the name and key of the piece under the pointer.
Rectangle {
    id: raiz
    required property Dibujo dibujo
    property bool conZona: false             // the screenshot editor also has "choose the area"
    default property alias extra: finales.data
    property string pista: ""
    property bool pistaAbajo: false
    // (a laptop with a large scale has 1200 px or less: it shrinks instead of leaving the screen)
    scale: parent ? Math.min(1, (parent.width - 16) / width) : 1; transformOrigin: Item.Top
    readonly property bool letraLibre: scale < 0.999
    width: fila.implicitWidth + 20; height: 48; radius: Math.round(24 * Estilo.radio / 18)
    color: Paleta.alfa(Paleta.fondo, 0.94); border.width: 1; border.color: Paleta.brilloBorde
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }   // clicks between buttons don't draw
    function senalar(encima, texto) { if (encima) pista = texto; else if (pista === texto) pista = "" }

    component Raya: Rectangle { width: 1; height: 26; color: Paleta.velo(0.15); anchors.verticalCenter: parent.verticalCenter }
    Row {
        id: fila; anchors.centerIn: parent; spacing: 4
        Repeater {
            model: (raiz.conZona ? [["zona", "󰆞", Idioma.t("Zona"), "V"]] : []).concat([["lapiz", "󰏫", Idioma.t("Lápiz"), "P"], ["resaltar", "󰸱", Idioma.t("Resaltador"), "M"], ["flecha", "󰁜", Idioma.t("Flecha"), "F"],
                ["rect", "󰹞", Idioma.t("Rectángulo"), "R"], ["circulo", "󰝦", Idioma.t("Círculo"), "C"], ["texto", "󰊄", Idioma.t("Texto"), "T"], ["numero", "󰎤", Idioma.t("Número"), "N"]])
                .concat(raiz.dibujo.fuente ? [["tapar", "󰈉", Idioma.t("Tapar"), "B"]] : [])
            Boton { required property var modelData; icono: modelData[1]; activo: raiz.dibujo.herramienta === modelData[0]; implicitWidth: 36; anchors.verticalCenter: parent.verticalCenter
                onEncimaChanged: raiz.senalar(encima, modelData[2] + " · " + modelData[3])
                onPulsado: { raiz.dibujo.fijarTexto(); raiz.dibujo.herramienta = modelData[0] } }
        }
        Raya {}
        Repeater {
            model: raiz.dibujo.colores
            Item { id: muestra; required property string modelData; required property int index; width: 26; height: 36; anchors.verticalCenter: parent.verticalCenter
                readonly property bool puesta: Qt.colorEqual(raiz.dibujo.tinta, modelData)
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: Math.round(13 * Estilo.radioPeq / 12); color: "transparent"; border.width: 2; border.color: Paleta.acento; visible: muestra.puesta }
                Rectangle { anchors.centerIn: parent; width: muestra.puesta ? 18 : 20; height: width; radius: Math.round(10 * Estilo.radioPeq / 12); color: muestra.modelData; border.width: 1; border.color: Paleta.velo(0.4) }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: raiz.senalar(containsMouse, Idioma.t("Color") + " · " + (muestra.index + 1))
                    onClicked: raiz.dibujo.tinta = muestra.modelData } }
        }
        Raya {}
        Repeater {
            model: raiz.dibujo.grosores
            Rectangle { id: punto; required property int modelData; width: 28; height: 28; radius: Math.round(14 * Estilo.radioPeq / 12); anchors.verticalCenter: parent.verticalCenter
                color: raiz.dibujo.grosor === modelData ? Paleta.velo(0.16) : "transparent"
                Rectangle { anchors.centerIn: parent; width: punto.modelData + 4; height: width; radius: width / 2; color: Paleta.texto }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: raiz.senalar(containsMouse, Idioma.t("Grosor") + " · + −")
                    onClicked: raiz.dibujo.grosor = punto.modelData } }
        }
        Raya {}
        Boton { icono: "󰕌"; implicitWidth: 36; anchors.verticalCenter: parent.verticalCenter; opacity: raiz.dibujo.trazos.length || raiz.dibujo.borrados.length ? 1 : 0.4
            onEncimaChanged: raiz.senalar(encima, Idioma.t("Deshacer") + " · Ctrl+Z"); onPulsado: raiz.dibujo.deshacer() }
        Boton { icono: "󰑎"; implicitWidth: 36; anchors.verticalCenter: parent.verticalCenter; opacity: raiz.dibujo.deshechos.length ? 1 : 0.4
            onEncimaChanged: raiz.senalar(encima, Idioma.t("Rehacer") + " · Ctrl+Y"); onPulsado: raiz.dibujo.rehacer() }
        Row { id: finales; spacing: 4; anchors.verticalCenter: parent.verticalCenter }
    }
    Rectangle {
        visible: raiz.pista !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: raiz.pistaAbajo ? parent.height + 6 : -height - 6
        width: rotulo.implicitWidth + 20; height: 26; radius: Math.min(height / 2, Estilo.radioPeq); color: raiz.color; border.width: 1; border.color: raiz.border.color
        Texto { id: rotulo; anchors.centerIn: parent; text: raiz.pista; font.pixelSize: Estilo.textoPeq }
    }
}
