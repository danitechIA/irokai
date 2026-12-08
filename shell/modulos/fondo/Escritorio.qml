import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// Fondo de una pantalla, con transición entre imágenes (dos capas que se alternan)
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Paleta.superficie
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "irokai-fondo"

    readonly property string ruta: Fondo.de(modelData.name)
    // la imagen, con el fundido entre la de antes y la nueva (Fundido.qml; probado en test_fondo_fundido.py)
    Fundido { anchors.fill: parent; ruta: ventana.ruta }
    // Fondo vivo «Aurora» (Diseño → Fondo): bandas de luz con los colores de tu paleta, encima de la imagen. A 8 fotogramas
    // por segundo (no a los 144 de la pantalla; se mueve muy despacio), pintada a media resolución (es luz suave: la pantalla
    // la escala) y quieta mientras haya ventanas, un panel abierto (lo tapa) o en ahorro. Antes, a 30 fps y resolución
    // completa, se llevaba ~25 % de la Intel con el escritorio vacío (05/12/2026, dev/rendimiento.py --reposo).
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool conVentanas: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    ShaderEffect {
        id: aurora
        visible: Ajustes.a.fondoVivo === "aurora"
        anchors.fill: parent; z: 3
        opacity: Ajustes.a.fondoVivoMezcla
        layer.enabled: visible; layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width / 2), Math.ceil(height / 2))
        property real tiempo: 0
        property real aspecto: width / Math.max(1, height)
        property color c1: Paleta.acento
        property color c2: Paleta.secundario
        property color c3: Paleta.terciario
        property color fondo: Paleta.alfa(Paleta.fondo, 1)
        fragmentShader: "../../shaders/aurora.frag.qsb"
        // se mueve ~8 px/s (velocidad 1): con un fotograma cada 125 ms cada paso es de ~1 px y se ve igual de suave. Cada
        // fotograma le cuesta a Hyprland recomponer la pantalla y rehacer el desenfoque de barra y dock: pocos, mejor
        Timer { id: pasoAurora; interval: Math.round(Math.max(50, 125 / Math.max(0.3, Ajustes.a.fondoVivoVelocidad))); repeat: true; running: aurora.visible && !ventana.conVentanas && Rendimiento.efectos && !Sesion.bloqueada   // (bloqueada no se ve)
                                                     && Paneles.abierto === ""
            onTriggered: aurora.tiempo += pasoAurora.interval / 1000 * Ajustes.a.fondoVivoVelocidad }
    }

    // Clic derecho en el escritorio: menú como el de macOS (fondo, widgets, ajustes, terminal)
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.RightButton | Qt.LeftButton; z: 5
        onClicked: (m) => {
            if (m.button !== Qt.RightButton) { menu.visible = false; return }
            menu.anchor.rect.x = Math.min(m.x, ventana.width - menu.implicitWidth - 8)
            menu.anchor.rect.y = Math.min(m.y, ventana.height - menu.implicitHeight - 8)
            menu.visible = true
        }
    }
    PopupWindow {
        id: menu
        anchor.window: ventana
        implicitWidth: 230; implicitHeight: lista.implicitHeight + 12
        color: "transparent"
        Tarjeta { anchors.fill: parent }
        Column {
            id: lista; x: 6; y: 6; width: parent.width - 12; spacing: 1
            Boton { width: parent.width; icono: "󰸉"; texto: "Cambiar el fondo…"; onPulsado: { menu.visible = false; Paneles.abrir("fondos") } }
            Boton { width: parent.width; icono: "󰒭"; texto: "Siguiente fondo"; onPulsado: { menu.visible = false; Irokai.ejecutar(["fondo", "siguiente"]) } }
            Boton { width: parent.width; icono: "󰕮"; texto: Widgets_.editando ? "Terminar de editar widgets" : "Editar widgets"
                onPulsado: { menu.visible = false; Widgets_.editando = !Widgets_.editando; if (Widgets_.editando) Ajustes.a.widgetsOcultos = false } }
            Rectangle { width: parent.width - 16; x: 8; height: 1; color: Paleta.velo(0.1) }
            // como Super+Enter: la terminal en la gráfica del escritorio (con kitty a secas podía despertar la NVIDIA)
            Boton { width: parent.width; icono: "󰆍"; texto: "Abrir terminal"; onPulsado: { menu.visible = false; Irokai.ejecutar(["_terminal"]) } }
            Boton { width: parent.width; icono: "󰒓"; texto: "Ajustes de Irokai"; onPulsado: { menu.visible = false; Paneles.abrir("centro") } }
        }
    }
}
