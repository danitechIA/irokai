import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Aviso HUD arriba en el centro de la pantalla enfocada: entra con glitch y una línea de carga que se vacía
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    anchors { top: true }
    margins { top: 52 }
    // con tope: un texto de 20.000 letras lo ensanchaba a 183.000 px, su sombra pedía una capa más grande que la textura
    // máxima de la gráfica y Mesa tumbaba el escritorio entero (auditoría de robustez, 05/12/2026)
    readonly property real maxAncho: Math.min(640, (screen ? screen.width : 1280) - 80)
    implicitWidth: Math.min(maxAncho, Math.max(300, fila.implicitWidth + 40)); implicitHeight: 58
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-osd"
    mask: Region {}
    visible: (mostrar || caja.opacity > 0) && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === modelData.name
    property bool mostrar: false
    Connections { target: Avisos; function onNChanged() { ventana.mostrar = true; carga.restart() } }
    NumberAnimation { id: carga; target: barra; property: "width"; from: caja.width - 36; to: 0; duration: 1800; onFinished: ventana.mostrar = false }
    Item {
        id: caja; anchors.fill: parent
        opacity: ventana.mostrar ? 1 : 0
        transform: Translate { id: desp }
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        Chaflan { anchors.fill: parent; corte: 100; relleno: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.8 : 0.97); borde: Paleta.velo(0.12); brillo: true }
        Row {
            id: fila; anchors.centerIn: parent; spacing: 14
            Item { width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 16; color: Paleta.acento }
                Icono { anchors.centerIn: parent; text: Avisos.icono; tam: 17; color: Paleta.sobreAcento } }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Texto { text: Avisos.titulo; font.weight: Font.DemiBold; color: Paleta.texto
                    width: Math.min(implicitWidth, ventana.maxAncho - 86); elide: Text.ElideRight; maximumLineCount: 1 }
                Texto { text: Avisos.texto; visible: text !== ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                    width: Math.min(implicitWidth, ventana.maxAncho - 86); elide: Text.ElideRight; maximumLineCount: 1 }
            }
        }
        Rectangle { id: barra; x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; height: 2; radius: 1; color: Paleta.alfa(Paleta.acento, 0.7) }
    }
}
