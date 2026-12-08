import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Cambiador de apps (Super+Tab, como Cmd+Tab en macOS): una fila de iconos de las apps abiertas, la más reciente primero.
// Mantén Super y pulsa Tab para avanzar (Shift+Tab o ← para volver); suelta Super para ir. También clic, ← →, Enter y Esc.
Panel {
    id: panel
    nombre: "cambiador"
    signal refrescar()
    Timer { interval: 500; repeat: true; running: panel.abierto && panel.miniaturas; onTriggered: panel.refrescar() }
    desde: "centro"; oscurecer: 0.18
    readonly property var apps: Ventanas.apps
    // con muchas apps encogen para caber (antes la fila se salía del panel y la elegida podía quedar fuera de la vista)
    readonly property int tam: Math.max(36, Math.min(apps.length > 9 ? 72 : 92, Math.floor((screen.width - 80 - 36) / Math.max(1, apps.length) - 10 - 16)))
    // por ventanas (estilo Windows): miniatura en vivo de cada una, con su icono pequeño encima
    // solo ventanas con tamaño de verdad: una de 0×0 pedía un búfer vacío y podía tumbar el escritorio (auditoría de robustez)
    function conTamano(v) { const o = v ? v.lastIpcObject : null; return !!o && !!o.size && o.size[0] >= 16 && o.size[1] >= 16 }
    readonly property bool miniaturas: Ajustes.a.cambiadorModo === "ventanas" && apps.length <= 8
    readonly property int anchoCelda: miniaturas ? 220 : tam + 16
    readonly property int altoCelda: miniaturas ? 140 : tam + 16
    ancho: Math.min(screen.width - 80, fila.implicitWidth + 36); alto: altoCelda + 74
    readonly property int sel: apps.length ? Math.max(0, Math.min(apps.length - 1, Ventanas.paso)) : -1
    onAbriendo: caja.forceActiveFocus()
    caja.Keys.onPressed: (k) => {
        if (k.key === Qt.Key_Right || k.key === Qt.Key_Tab) Ventanas.siguiente()
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Backtab) Ventanas.anterior()
        else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter || k.key === Qt.Key_Space) Ventanas.ir(panel.sel)
        else if (k.key === Qt.Key_Q && panel.apps[panel.sel]) { Hypr.cerrar(panel.apps[panel.sel].ventana.address) }
        else return
        k.accepted = true
    }
    // soltar Super (con el que se abrió) = ir a la app elegida
    caja.Keys.onReleased: (k) => {
        if (k.key === Qt.Key_Super_L || k.key === Qt.Key_Super_R || k.key === Qt.Key_Meta) { Ventanas.ir(panel.sel); k.accepted = true }
    }

    Tarjeta { anchors.fill: parent; radius: 28 }
    Texto { anchors.centerIn: parent; visible: panel.apps.length === 0; text: "No hay apps abiertas"; color: Paleta.suave }
    Row {
        id: fila
        x: 18; y: 18; spacing: Math.round(10 * Estilo.aire)
        Repeater {
            model: panel.apps
            Item {
                id: app
                required property var modelData
                required property int index
                readonly property bool elegida: index === panel.sel
                width: panel.anchoCelda; height: panel.altoCelda
                Rectangle { anchors.fill: parent; radius: 20; color: app.elegida ? Paleta.alfa(Paleta.texto, 0.16) : zona.containsMouse ? Paleta.alfa(Paleta.texto, 0.07) : "transparent"
                    border.width: app.elegida ? 1 : 0; border.color: Paleta.alfa(Paleta.texto, 0.22)
                    Behavior on color { ColorAnimation { duration: 90 } } }
                ClippingRectangle {
                    visible: panel.miniaturas; anchors.fill: parent; anchors.margins: 8; radius: 12; color: Paleta.capa
                    // (una captura y luego 2 por segundo, no cada fotograma: ver vista/Vista.qml)
                    ScreencopyView { id: copiaApp; anchors.fill: parent; captureSource: panel.miniaturas && panel.abierto && app.modelData.ventana && panel.conTamano(app.modelData.ventana) ? app.modelData.ventana.wayland : null
                        live: false; paintCursor: false; constraintSize: Qt.size(width * 2, height * 2)
                        Connections { target: panel; function onRefrescar() { if (copiaApp.captureSource && copiaApp.hasContent) copiaApp.captureFrame() } } }
                    IconImage { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 6; implicitSize: 30
                        source: Irokai.icono(app.modelData.icono, "application-x-executable") }
                }
                IconImage {
                    visible: !panel.miniaturas
                    anchors.centerIn: parent; implicitSize: panel.tam
                    source: Irokai.icono(app.modelData.icono, "application-x-executable")
                    scale: app.elegida ? 1.0 : 0.9; Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
                // cuántas ventanas tiene (si más de una)
                Rectangle { visible: app.modelData.n > 1; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4
                    width: 20; height: 20; radius: 10; color: Paleta.acento
                    Texto { anchors.centerIn: parent; text: app.modelData.n; font.pixelSize: 11; font.bold: true; color: Paleta.sobreNeon } }
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: Ventanas.ir(app.index)
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(zona, m)) Ventanas.paso = app.index } }
            }
        }
    }
    // nombre de la app elegida y título de su ventana
    Column {
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; spacing: 0
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: panel.apps[panel.sel] ? panel.apps[panel.sel].nombre : ""; font.weight: Font.DemiBold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, panel.ancho - 40); elide: Text.ElideRight
            text: panel.apps[panel.sel] ? panel.apps[panel.sel].titulo : ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
    }
}
