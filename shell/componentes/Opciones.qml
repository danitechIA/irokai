import QtQuick
import QtQuick.Controls
import "../nucleo"

// Pick an option. Up to 4: a segmented track whose selection glides to the one you pick. More: a button with the current
// value that drops down the whole list (it used to be "‹ value ›", going one by one: 17 clicks to see every bar shape).
Item {
    id: raiz
    property var opciones: []      // labels
    property var valores: []       // actual values
    property var actual
    property color tinte: Paleta.neon
    property color sobreTinte: Qt.colorEqual(tinte, Paleta.secundario) ? Paleta.sobreSecundario : Qt.colorEqual(tinte, Paleta.terciario) ? Paleta.sobreTerciario : Paleta.sobreAcento
    signal elegido(var valor)
    readonly property int idx: Math.max(0, valores.indexOf(actual))
    readonly property bool lista: opciones.length > 4
    readonly property int radio: Math.round(10 * Estilo.radioPeq / 12)
    implicitHeight: 32
    implicitWidth: lista ? 210 : pastillas.implicitWidth + 6

    // ── segmented track ──
    Rectangle {
        visible: !raiz.lista; anchors.fill: parent; radius: raiz.radio; color: Paleta.velo(0.05); border.width: 1; border.color: Paleta.velo(0.06)
        Rectangle {
            readonly property Item destino: pastillas.elegida
            visible: !!destino; x: 3 + (destino ? destino.x : 0); y: 3; width: destino ? destino.width : 0; height: parent.height - 6
            radius: Math.max(0, raiz.radio - 3); color: raiz.tinte
            Behavior on x { enabled: raiz.visible && pastillas.listo; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaNormal } }
            Behavior on width { enabled: raiz.visible && pastillas.listo; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaNormal } }
        }
        Row {
            id: pastillas
            property Item elegida: null
            property bool listo: false
            Component.onCompleted: Qt.callLater(() => { if (pastillas) pastillas.listo = true })
            x: 3; y: 3; height: parent.height - 6
            Repeater {
                model: raiz.lista ? [] : raiz.opciones
                Item {
                    id: op
                    required property string modelData
                    required property int index
                    readonly property bool activa: raiz.valores[index] === raiz.actual
                    onActivaChanged: marcar()
                    Component.onCompleted: marcar()
                    function marcar() { if (activa) pastillas.elegida = op; else if (pastillas.elegida === op) pastillas.elegida = null }
                    width: rotulo.implicitWidth + 24; height: pastillas.height
                    Rectangle { anchors.fill: parent; radius: Math.max(0, raiz.radio - 3); color: Paleta.velo(zo.containsMouse && !op.activa ? 0.07 : 0); Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                    Texto { id: rotulo; anchors.centerIn: parent; scale: zo.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                        text: op.modelData; font.weight: op.activa ? Font.DemiBold : Font.Normal; color: op.activa ? raiz.sobreTinte : zo.containsMouse ? Paleta.texto : Paleta.suave }
                    MouseArea { id: zo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.elegido(raiz.valores[op.index]) }
                }
            }
        }
    }

    // ── drop-down ──
    Rectangle {
        visible: raiz.lista; anchors.fill: parent; radius: raiz.radio; color: Paleta.velo(zl.containsMouse || menu.visible ? 0.1 : 0.05)
        border.width: 1; border.color: menu.visible ? raiz.tinte : Paleta.velo(0.08)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Behavior on border.color { ColorAnimation { duration: Estilo.rapido } }
        scale: zl.pressed ? 0.98 : 1; Behavior on scale { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
        Texto { anchors.verticalCenter: parent.verticalCenter; x: 12; width: parent.width - 42; elide: Text.ElideRight; text: raiz.opciones[raiz.idx] || "" }
        Icono { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 10; text: "󰅀"; tam: 16; color: Paleta.suave; rotation: menu.visible ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Estilo.rapido } } }
        MouseArea { id: zl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { if (menu.visible) menu.close(); else if (Date.now() - menu.cerrado > 200) menu.open() } }
    }
    TextMetrics { id: medida; font.family: Estilo.fuente; font.pixelSize: Estilo.texto; text: raiz.lista ? raiz.opciones.reduce((a, b) => String(b).length > a.length ? String(b) : a, "") : "" }
    Popup {
        id: menu
        property real cerrado: 0      // (the click that closes it from outside also lands on the button: don't reopen)
        onClosed: cerrado = Date.now()
        width: Math.max(raiz.width, Math.min(380, medida.width + 64)); x: raiz.width - width; y: raiz.height + 6
        height: Math.min(320, filas.implicitHeight + 12); padding: 6; margins: 10
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onOpened: elecciones.contentY = Math.max(0, Math.min(elecciones.contentHeight - elecciones.height, raiz.idx * 34 - 100))
        transformOrigin: Popup.Top        // it grows out of its button
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Estilo.rapido; easing.type: Easing.OutCubic }
                            NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Estilo.rapido; easing.type: Easing.OutCubic } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Math.round(Estilo.rapido * 0.7) }
                           NumberAnimation { property: "scale"; to: 0.97; duration: Math.round(Estilo.rapido * 0.7) } }
        background: Rectangle { radius: raiz.radio + 4; color: Paleta.capaAlta; border.width: 1; border.color: Paleta.velo(0.14) }
        contentItem: Flickable {
            id: elecciones; clip: true; contentHeight: filas.implicitHeight; boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column { id: filas; width: elecciones.width
                Repeater {
                    model: raiz.lista && menu.visible ? raiz.opciones : []
                    Rectangle {
                        id: el
                        required property string modelData
                        required property int index
                        readonly property bool activa: raiz.valores[index] === raiz.actual
                        width: filas.width; height: 34; radius: raiz.radio - 2
                        color: activa ? Paleta.alfa(raiz.tinte, 0.18) : Paleta.velo(ze.containsMouse ? 0.08 : 0)
                        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                        Texto { x: 10; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: el.modelData; font.weight: el.activa ? Font.DemiBold : Font.Normal }
                        Icono { visible: el.activa; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰄬"; tam: 15; color: raiz.tinte }
                        // stays open: with bar shapes or fonts you try one after another and see it change behind
                        MouseArea { id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.elegido(raiz.valores[el.index]) }
                    }
                }
            }
        }
    }
}
