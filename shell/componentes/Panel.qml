import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../nucleo"
import "../servicios"

// Base for every panel: a full-screen window on the focused display, a slightly darkened backdrop,
// content that slides in from an edge (or scales in), closed with Esc or by clicking outside.
PanelWindow {
    id: ventana
    required property string nombre
    property string desde: "arriba"          // arriba | abajo | izquierda | derecha | centro
    property real oscurecer: Ajustes.a.panelOscurecer
    property int margen: 56
    // "centro" with the top edge pinned (fraction of screen height): grows downwards without moving (spotlight launcher)
    property real arribaFijo: -1
    // room for the side bar (barraPosicion izquierda/derecha) so panels don't end up underneath it
    // "Attached panels" (Centre → Motion → Panels): panels that come from an edge stay joined to the bar or frame,
    // with square corners on that side, as if they grew out of it (idea from "Riel"; our own drawing)
    readonly property string pegadaLado: Ajustes.a.panelPegado && ["arriba", "abajo", "izquierda", "derecha"].indexOf(desde) >= 0 ? desde : ""
    function reserva(l) {   // space the bar and frame take on that edge (same as their exclusiveZone)
        const pos = Ajustes.a.barraPosicion, c = Ajustes.a.barraCara && Ajustes.a.barraCara !== "auto" ? Ajustes.a.barraCara : Ajustes.a.barraFlotante ? "islas" : "menus"
        const flota = c === "islas" || c === "pildoras"
        let r = 0
        // the notch ("Muesca" doesn't count: attached panels come out of the frame and cover it, like the island growing out of it
        if (pos === l && !Ajustes.a.barraAutoOcultar && !(c === "muesca" && Ajustes.a.marcoPantalla && Ajustes.a.panelPegado)) r = (pos === "izquierda" || pos === "derecha" ? Ajustes.a.barraAlto + 10 : Ajustes.a.barraAlto) + (flota ? 12 : c === "pastillas" ? 4 : c === "burbujas" ? 5 : 0)
        if (Ajustes.a.marcoPantalla) r = Math.max(r, Ajustes.a.marcoGrosor)
        return r
    }
    readonly property real separacion: pegadaLado ? reserva(pegadaLado) : -1
    function pegarTarjetas() { for (const h of caja.children) if (h.objectName === "tarjeta") h.pegada = Qt.binding(() => ventana.pegadaLado) }
    readonly property int huecoIzq: Ajustes.a.barraPosicion === "izquierda" ? Ajustes.a.barraAlto + 26 : 0
    readonly property int huecoDer: Ajustes.a.barraPosicion === "derecha" ? Ajustes.a.barraAlto + 26 : 0
    default property alias contenido: caja.data
    property alias caja: caja
    property alias ancho: caja.width
    property alias alto: caja.height
    property real alineacion: 0.5            // 0 = left/top, 1 = right/bottom
    // "Behind the panel" (Centre → Motion): blur only what's under the card and leave the desktop sharp
    // around it, like "Riel" or "Burbujas". Panels that aren't a card
    // (vista, letras, rueda, fondos) set cristalSolo: false and keep covering the screen.
    property bool cristalSolo: true
    property real radioCaja: Math.round(Estilo.radio * 1.45)      // same as Tarjeta's
    readonly property bool soloDetras: cristalSolo && Ajustes.a.panelFondo === "panel"
    readonly property bool pedido: Paneles.abierto === nombre
    readonly property bool enEstaPantalla: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === screen.name : true
    readonly property bool abierto: pedido && enEstaPantalla
    signal abriendo()
    // Only pick with the mouse once it has actually moved: the panel often appears right under the pointer, and the first
    // "the mouse is here" event selected whatever was underneath (Super+Tab jumped to another app; Enter in Sesión logged out)
    property point raton0: Qt.point(-1, -1)
    function ratonSeMovio(item, m) {
        const g = item.mapToItem(null, m.x, m.y)
        if (raton0.x < 0) { raton0 = g; return false }
        return Math.abs(g.x - raton0.x) + Math.abs(g.y - raton0.y) > 6
    }
    onProgresoChanged: if (Quickshell.env("IROKAI_DEPURAR")) console.log("panel", nombre, "progreso", progreso.toFixed(2), "opacidad caja", caja.opacity.toFixed(2))

    visible: abierto || salida.running
    // Fully open with glass on, the panel covers the screen with an opaque image, so Hyprland's blur is paused meanwhile
    // (nucleo/Rendimiento.qml). Otherwise every panel frame made it re-blur the translucent windows underneath, which
    // can't be seen anyway: with a terminal behind, scrolling ran at ~55 fps; without it, ~128
    // (measured with dev/fps.py).
    readonly property bool tapa: cristal.visible && progreso >= 1 && oscurecer < 1
    onTapaChanged: Rendimiento.tapar(tapa)
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-" + nombre
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // The bar stays clickable while a panel is open: the panel ignores clicks on that strip. Otherwise the first click
    // on the bar only closed the panel (going from "Hoy" to quick settings took two clicks)
    readonly property var barrasAqui: (Paneles.superficies.barra || []).filter(b => b && b.screen === ventana.screen && b.visible)
    readonly property real franjaArriba: Math.max(0, ...barrasAqui.filter(b => !b.abajo).map(b => b.implicitHeight))
    readonly property real franjaAbajo: Math.max(0, ...barrasAqui.filter(b => b.abajo).map(b => b.implicitHeight))
    mask: Region { item: zonaClics }
    Item { id: zonaClics; x: 0; y: ventana.franjaArriba; width: ventana.width; height: Math.max(0, ventana.height - ventana.franjaArriba - ventana.franjaAbajo) }
    onAbiertoChanged: { if (abierto) { raton0 = Qt.point(-1, -1); abriendo(); progreso = 0; entrada.restart(); Paneles.registrar("panel", ventana) }
                        else { salida.restart(); Paneles.quitarRegistro("panel", ventana) } }
    Component.onDestruction: { if (tapa) Rendimiento.tapar(false); Paneles.quitarRegistro("panel", ventana) }
    // requested again while open, with another argument (another tab, another text…)
    Connections { target: Paneles; function onArgumentoChanged() { if (ventana.abierto) ventana.abriendo() } }
    Component.onCompleted: { pegarTarjetas(); if (abierto) { abriendo(); progreso = 0; entrada.restart() } }

    property real progreso: 0
    // Glitch on open: a few sideways jumps and a colour split for ~180 ms
    property real glitch: 0
    SequentialAnimation { id: animGlitch
        NumberAnimation { target: ventana; property: "glitch"; to: 1; duration: 40 }
        NumberAnimation { target: ventana; property: "glitch"; to: -0.6; duration: 50 }
        NumberAnimation { target: ventana; property: "glitch"; to: 0.35; duration: 40 }
        NumberAnimation { target: ventana; property: "glitch"; to: 0; duration: 60 } }
    onAbriendo: {}
    // How it comes in (Centre → Motion): slide, grow, fade, spring or instantly
    readonly property string estiloAnim: Ajustes.a.panelAnim
    NumberAnimation { id: entrada; target: ventana; property: "progreso"; to: 1
        duration: ventana.estiloAnim === "ninguna" ? 1 : ventana.estiloAnim === "muelle" ? Math.round(Estilo.lento * 1.5) : Estilo.lento
        easing.type: ventana.estiloAnim === "muelle" ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.6; easing.bezierCurve: Estilo.curvaEntrada }
    NumberAnimation { id: salida; target: ventana; property: "progreso"; to: 0; duration: ventana.estiloAnim === "ninguna" ? 1 : Estilo.normal
        easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaSalida }

    // Frames painted by the panel (dev/fps.py, pruebaUI fps IPC): only listens while measuring
    Item { id: sondaFps; readonly property var qw: Window.window
        Connections { target: sondaFps.qw; enabled: PruebaUI.midiendo && ventana.abierto
            function onFrameSwapped() { PruebaUI.fotograma() } } }
    // Our own glass: on open, capture what's behind ONCE (at half resolution) and blur it once; it stays as a
    // still image under the veil. Letting Hyprland blur it (a layer rule with blur) meant doing it on EVERY frame: when
    // scrolling, the panel repaints entirely and the Intel GPU topped out at ~45 fps with 50-70 ms hitches; without it, 143 fps
    // (dev/fps.py). With effects off (game, power saving, blur disabled) there's no glass.
    readonly property bool cristalPropio: Rendimiento.vidrio
    ScreencopyView {
        id: captura
        anchors.fill: parent; visible: false              // only as the blur source
        // (no constraintSize: at half resolution Hyprland returned the image tiled vertically with two displays)
        captureSource: ventana.abierto && ventana.cristalPropio ? ventana.screen : null
        live: false; paintCursor: false
        // (capture only once ready: calling captureFrame() when setting the source came too early, "no recording
        // context is ready", and did nothing)
    }
    // in a layer: the blur is computed when the capture arrives and the image is reused afterwards (a bare MultiEffect
    // recomputed it on every panel frame)
    Item {
        id: cristal
        anchors.fill: parent
        visible: ventana.cristalPropio && captura.hasContent && !ventana.soloDetras
        opacity: ventana.progreso
        layer.enabled: visible
        MultiEffect {
            anchors.fill: parent
            source: captura
            blurEnabled: true; blur: 1; blurMax: 64
            brightness: -0.05; contrast: 0.05; saturation: 0.2
        }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: ventana.oscurecer * ventana.progreso }
    // "Behind the panel": the blurred capture only inside the card. The "fijo" layer computes the blur
    // once; when it moves with the box (entering) only the finished image is shifted. (With ShaderEffectSource + hideSource
    // the full-screen layer stayed visible.)
    ClippingRectangle {
        visible: ventana.soloDetras && ventana.cristalPropio && captura.hasContent
        x: caja.x; y: caja.y; width: caja.width; height: caja.height
        scale: caja.scale; transformOrigin: caja.transformOrigin; opacity: caja.opacity
        radius: ventana.radioCaja; color: "transparent"
        topLeftRadius: ventana.pegadaLado === "arriba" || ventana.pegadaLado === "izquierda" ? 0 : radius
        topRightRadius: ventana.pegadaLado === "arriba" || ventana.pegadaLado === "derecha" ? 0 : radius
        bottomLeftRadius: ventana.pegadaLado === "abajo" || ventana.pegadaLado === "izquierda" ? 0 : radius
        bottomRightRadius: ventana.pegadaLado === "abajo" || ventana.pegadaLado === "derecha" ? 0 : radius
        Item {
            id: fijo
            x: -caja.x; y: -caja.y; width: ventana.width; height: ventana.height
            layer.enabled: parent.visible
            MultiEffect { anchors.fill: parent; source: captura; blurEnabled: true; blur: 1; blurMax: 64
                brightness: -0.05; contrast: 0.05; saturation: 0.2 }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: Paneles.cerrar() }

    Item {
        id: caja
        focus: true
        Keys.onEscapePressed: Paneles.cerrar()
        readonly property bool mueve: ventana.estiloAnim === "deslizar" || ventana.estiloAnim === "muelle"
        readonly property real dx: !mueve ? 0 : ventana.desde === "izquierda" ? -(width + ventana.margen) : ventana.desde === "derecha" ? width + ventana.margen : 0
        readonly property real dy: !mueve ? 0 : ventana.desde === "arriba" ? -(height + ventana.margen) : ventana.desde === "abajo" ? height + ventana.margen : 0
        x: (ventana.desde === "izquierda" ? (ventana.separacion >= 0 ? ventana.separacion : ventana.margen / 2 + ventana.huecoIzq)
            : ventana.desde === "derecha" ? ventana.width - width - (ventana.separacion >= 0 ? ventana.separacion : ventana.margen / 2 + ventana.huecoDer)
            : ventana.desde === "centro" ? (ventana.width - width) * ventana.alineacion
            : Math.max(ventana.huecoIzq + 12, Math.min(ventana.width - width - ventana.huecoDer - 12,
                (ventana.width - width) * ventana.alineacion + (ventana.alineacion === 1 ? -12 : ventana.alineacion === 0 ? 12 : 0)))) + dx * (1 - ventana.progreso)
        y: (ventana.desde === "arriba" ? (ventana.separacion >= 0 ? ventana.separacion : ventana.margen)
            : ventana.desde === "abajo" ? ventana.height - height - (ventana.separacion >= 0 ? ventana.separacion : ventana.margen)
            : ventana.arribaFijo >= 0 ? ventana.height * ventana.arribaFijo : (ventana.height - height) / 2) + dy * (1 - ventana.progreso) * Ajustes.a.panelDesplazamiento
            // centred panels rise a little as they appear and sink as they go (only growing in place looked flat)
            + (ventana.desde === "centro" && ventana.estiloAnim !== "ninguna" && ventana.estiloAnim !== "fundido" ? 22 * (1 - ventana.progreso) * Ajustes.a.panelDesplazamiento : 0)
        opacity: ventana.progreso

        scale: ventana.estiloAnim === "escala" ? 0.82 + 0.18 * ventana.progreso : ventana.estiloAnim === "fundido" || ventana.estiloAnim === "ninguna" ? 1 : 0.95 + 0.05 * ventana.progreso
        transformOrigin: ventana.desde === "arriba" ? Item.Top : ventana.desde === "abajo" ? Item.Bottom : Item.Center
        MouseArea { anchors.fill: parent; z: -1 }   // clicks inside don't close it
    }
}
