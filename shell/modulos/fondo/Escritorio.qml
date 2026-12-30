import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../compositor"
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// One display's wallpaper, with a transition between images (two alternating layers)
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
    // the image, crossfading from the old one to the new (Fundido.qml; tested in test_fondo_fundido.py)
    Telon { pantalla: ventana.modelData; fundido: fundido }     // the colours, with the same animation
    Fundido { id: fundido; anchors.fill: parent; ruta: ventana.ruta; conForma: Ajustes.a.fondoColores; retenido: Fondo.fase === "colores"
        // (a pointer on another display: this one opens at random, as always)
        origen: { const p = Fondo.raton, s = ventana.modelData; if (!p || !s) return null
            const x = (p.x - s.x) / s.width, y = (p.y - s.y) / s.height; return x >= 0 && x <= 1 && y >= 0 && y <= 1 ? Qt.point(x, y) : null } }
    // "Aurora" live wallpaper (Design → Wallpaper): bands of light in your palette's colours over the image. At 8 frames
    // per second (not the display's 144; it moves very slowly), painted at half resolution (it's soft light, the screen
    // scales it) and frozen while there are windows, an open panel (which covers it) or power saving. At 30 fps and full
    // resolution it took ~25 % of the Intel GPU on an empty desktop (dev/rendimiento.py --reposo).
    readonly property var monitor: Escena.monitorFor(modelData)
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
        // moves ~8 px/s (speed 1): with one frame every 125 ms each step is ~1 px and looks just as smooth. Every
        // frame makes Hyprland recompose the screen and redo the bar and dock blur, so fewer is better
        Timer { id: pasoAurora; interval: Math.round(Math.max(50, 125 / Math.max(0.3, Ajustes.a.fondoVivoVelocidad))); repeat: true; running: aurora.visible && !ventana.conVentanas && Rendimiento.efectos && !Sesion.bloqueada   // (hidden while locked)
                                                     && Paneles.abierto === ""
            onTriggered: aurora.tiempo += pasoAurora.interval / 1000 * Ajustes.a.fondoVivoVelocidad }
    }

    // Right click on the desktop: a macOS-like menu (wallpaper, widgets, settings, terminal)
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.RightButton | Qt.LeftButton; z: 5
        onPressed: Paneles.cerrarMenu()
        onClicked: (m) => {
            if (m.button !== Qt.RightButton) return
            menu.anchor.rect.x = Math.min(m.x, ventana.width - menu.implicitWidth - 8)
            menu.anchor.rect.y = Math.min(m.y, ventana.height - menu.implicitHeight - 8)
            Paneles.abrirMenu(menu)
        }
    }
    PopupWindow {
        id: menu
        grabFocus: true          // a click on any window closes it
        anchor.window: ventana
        implicitWidth: Math.max(230, Math.min(420, Math.max.apply(null, lista.children.map(b => b.visible && b.texto ? b.implicitWidth : 0)) + 12)); implicitHeight: lista.implicitHeight + 12
        color: "transparent"
        onVisibleChanged: { focoMenu.soltar(); if (visible) { brote.brotar(); lista.forceActiveFocus() } }
        Brota {
        id: brote; anchors.fill: parent; transformOrigin: Item.TopLeft
        Tarjeta { anchors.fill: parent }
        Column {
            id: lista; x: 6; y: 6; width: parent.width - 12; spacing: 1; focus: true
            Keys.onEscapePressed: Paneles.cerrarMenu()
            Keys.onPressed: (k) => k.accepted = focoMenu.tecla(k)
            Foco { id: focoMenu; caja: lista; menu: true }
            Boton { izquierda: true; width: parent.width; icono: "󰸉"; texto: Idioma.t("Cambiar el fondo…"); onPulsado: { menu.visible = false; Paneles.abrir("fondos") } }
            Boton { izquierda: true; width: parent.width; icono: "󰒭"; texto: Idioma.t("Siguiente fondo"); onPulsado: { menu.visible = false; Irokai.ejecutar(["fondo", "siguiente"]) } }
            Boton { izquierda: true; width: parent.width; icono: "󰕮"; texto: Widgets_.editando ? Idioma.t("Terminar de editar widgets") : Idioma.t("Editar widgets")
                onPulsado: { menu.visible = false; Widgets_.editando = !Widgets_.editando; if (Widgets_.editando) Ajustes.a.widgetsOcultos = false } }
            Rectangle { width: parent.width - 16; x: 8; height: 1; color: Paleta.velo(0.1) }
            // like Super+Enter: the terminal on the desktop GPU (plain kitty could wake up the NVIDIA card)
            Boton { izquierda: true; width: parent.width; icono: "󰆍"; texto: Idioma.t("Abrir terminal"); onPulsado: { menu.visible = false; Irokai.ejecutar(["_terminal"]) } }
            Boton { izquierda: true; width: parent.width; icono: "󰒓"; texto: Idioma.t("Ajustes de Irokai"); onPulsado: { menu.visible = false; Paneles.abrir("centro") } }
        }
        }
    }
}
