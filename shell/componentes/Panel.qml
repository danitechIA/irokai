import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../compositor"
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
    property real alturaLado: 0.5            // panels from the left or right: 0 = up by the top bar, 1 = down by the bottom one
    // "Behind the panel" (Centre → Motion): blur only what's under the card and leave the desktop sharp
    // around it, like "Riel" or "Burbujas". Panels that aren't a card
    // (vista, letras, rueda, fondos) set cristalSolo: false and keep covering the screen.
    property bool cristalSolo: true
    property real radioCaja: Math.round(Estilo.radio * 1.45)      // same as Tarjeta's
    property bool verDetras: false      // the desktop has to stay visible around it, whatever "Behind the panel" says (choosing a desktop)
    property bool conFoco: true         // Tab, arrows and Enter walk through its buttons (Foco.qml); false in panels with their own keys
    property var alEscapar: null        // function: true = Esc already did something (clear a search), don't close
    readonly property bool soloDetras: cristalSolo && (verDetras || Ajustes.a.panelFondo === "panel")
    readonly property bool pedido: Paneles.abierto === nombre
    // Its screen's name is taken once, when it's born: reading "screen" here made the condition trip over itself when that
    // screen was unplugged with the panel open (the window changes screen while it is being decided whether it's open)
    property string suPantalla: ""
    readonly property bool enEstaPantalla: !suPantalla || !Escena.focusedMonitor || Escena.focusedMonitor.name === suPantalla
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
    // (a panel is created already open: it used to run all of this twice, once half built, and ask for its data twice)
    property bool nacido: false
    function entrar() { prepararFoto(); raton0 = Qt.point(-1, -1); abriendo(); progreso = 0; entrada.restart(); Paneles.registrar("panel", ventana) }
    onAbiertoChanged: { if (!nacido) return
                        foco.soltar(); if (abierto) entrar()
                        else { salida.restart(); Paneles.quitarRegistro("panel", ventana) } }
    Component.onDestruction: { Paneles.soltarFoto(ventana); if (tapa) Rendimiento.tapar(false); Paneles.quitarRegistro("panel", ventana) }
    // requested again while open, with another argument (another tab, another text…)
    Connections { target: Paneles; function onArgumentoChanged() { if (ventana.abierto) ventana.abriendo() } }
    Component.onCompleted: { suPantalla = screen ? screen.name : ""; nacido = true; pegarTarjetas(); if (abierto) entrar() }

    property real progreso: 0
    property int duraEntrada: Estilo.lento
    property int duraSalida: Estilo.normal
    // How it comes in (Centre → Motion): slide, grow, fade, spring, come closer, unfold, tilt, swing or instantly
    readonly property string estiloAnim: Ajustes.a.panelAnim
    readonly property bool conMuelle: estiloAnim === "muelle" || estiloAnim === "balanceo"
    readonly property bool deLado: desde === "izquierda" || desde === "derecha"
    // On a small display a tall panel didn't fit and its last rows were off screen: it shrinks to what there is
    // (only the ones that hang from a bar or sit in the middle; the full-height ones already measure the display)
    readonly property real encaje: !cristalSolo || deLado || arribaFijo >= 0 || caja.height <= 0 || height <= 0 ? 1
        : Math.max(0.6, Math.min(1, (height - (desde === "centro" ? 24 : (separacion >= 0 ? separacion : margen) + 12)) / caja.height, (width - 24) / Math.max(1, caja.width)))
    // unfolding, tilting and swinging turn around the edge the panel comes from; only transforms, so nothing inside is laid out again
    readonly property real resto: 1 - progreso
    readonly property real ejeX: desde === "izquierda" ? 0 : desde === "derecha" ? caja.width : caja.width / 2
    readonly property real ejeY: desde === "arriba" ? 0 : desde === "abajo" ? caja.height : caja.height / 2
    component Pliegue: Scale { origin.x: ventana.ejeX; origin.y: ventana.ejeY
        xScale: ventana.estiloAnim === "desplegar" && ventana.deLado ? 1 - 0.75 * ventana.resto : 1
        yScale: ventana.estiloAnim === "desplegar" && !ventana.deLado ? 1 - 0.75 * ventana.resto : 1 }
    component Inclina: Rotation { origin.x: ventana.ejeX; origin.y: ventana.ejeY; axis { x: ventana.deLado ? 0 : 1; y: ventana.deLado ? 1 : 0; z: 0 }
        angle: ventana.estiloAnim === "inclinar" ? 48 * ventana.resto * (ventana.desde === "abajo" || ventana.desde === "izquierda" ? 1 : -1) : 0 }
    component Balancea: Rotation { origin.x: ventana.ejeX; origin.y: ventana.desde === "centro" ? 0 : ventana.ejeY; angle: ventana.estiloAnim === "balanceo" ? 7 * ventana.resto : 0 }
    NumberAnimation { id: entrada; target: ventana; property: "progreso"; to: 1
        duration: ventana.estiloAnim === "ninguna" ? 1 : ventana.conMuelle ? Math.round(ventana.duraEntrada * 1.5) : ventana.duraEntrada
        easing.type: ventana.conMuelle ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.6; easing.bezierCurve: Estilo.curvaEntrada }
    NumberAnimation { id: salida; target: ventana; property: "progreso"; to: 0; duration: ventana.estiloAnim === "ninguna" ? 1 : ventana.duraSalida
        easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaSalida }

    // Frames painted by the panel (dev/fps.py, pruebaUI fps IPC): only listens while measuring
    // (the FrameAnimation keeps it painting: with nothing to draw, the wait until the next change counted as a hitch)
    Item { id: sondaFps; readonly property var qw: Window.window
        FrameAnimation { running: PruebaUI.midiendo && ventana.abierto }
        Connections { target: sondaFps.qw; enabled: PruebaUI.midiendo && ventana.abierto
            function onFrameSwapped() { PruebaUI.fotograma() } } }
    // Our own glass: on open, capture what's behind ONCE (at half resolution) and blur it once; it stays as a
    // still image under the veil. Letting Hyprland blur it (a layer rule with blur) meant doing it on EVERY frame: when
    // scrolling, the panel repaints entirely and the Intel GPU topped out at ~45 fps with 50-70 ms hitches; without it, 143 fps
    // (dev/fps.py). With effects off (game, power saving, blur disabled) there's no glass.
    readonly property bool cristalPropio: Rendimiento.vidrioPanel
    readonly property bool conCristal: cristalPropio && hayFoto     // (Tarjeta.qml: without a capture the card goes almost opaque)
    // (coming straight from another panel, that one lends its clean picture: Paneles.fotoLimpia)
    property var prestada: null
    property bool capturar: false
    readonly property bool hayFoto: prestada ? foto.status === Image.Ready : captura.hasContent
    function prepararFoto() {
        prestada = Paneles.pedirFoto(screen.name); capturar = !prestada
        if (prestada) Paneles.fotoLimpia = { pantalla: screen.name, dueno: ventana, imagen: prestada }
    }
    readonly property bool puedePrestar: abierto && progreso >= 1 && !prestada && captura.hasContent
    onPuedePrestarChanged: if (puedePrestar) captura.item.grabToImage((r) => { if (ventana.abierto) Paneles.fotoLimpia = { pantalla: ventana.screen.name, dueno: ventana, imagen: r } }, Qt.size(Math.round(width / 4), Math.round(height / 4)))
    onVisibleChanged: if (!visible) Paneles.soltarFoto(ventana)
    Image { id: foto; anchors.fill: parent; visible: false; cache: false; source: ventana.prestada ? ventana.prestada.url : "" }
    CopiaPantalla {
        id: captura
        anchors.fill: parent; visible: false              // only as the blur source
        // (no constraintSize: at half resolution Hyprland returned the image tiled vertically with two displays)
        captureSource: ventana.abierto && ventana.cristalPropio && ventana.capturar ? ventana.screen : null
        live: false; paintCursor: false
        // (capture only once ready: calling captureFrame() when setting the source came too early, "no recording
        // context is ready", and did nothing)
    }
    // in a layer: the blur is computed when the capture arrives and the image is reused afterwards (a bare MultiEffect
    // recomputed it on every panel frame)
    Item {
        id: cristal
        anchors.fill: parent
        visible: ventana.cristalPropio && ventana.hayFoto && !ventana.soloDetras
        opacity: ventana.progreso
        layer.enabled: visible
        MultiEffect {
            anchors.fill: parent
            source: ventana.prestada ? foto : captura.item
            blurEnabled: true; blur: 1; blurMax: 64
            brightness: -0.05; contrast: 0.05; saturation: 0.2
        }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: ventana.oscurecer * ventana.progreso }
    // "Behind the panel": the blurred capture only inside the card. The "fijo" layer computes the blur
    // once; when it moves with the box (entering) only the finished image is shifted. (With ShaderEffectSource + hideSource
    // the full-screen layer stayed visible.)
    ClippingRectangle {
        visible: ventana.soloDetras && ventana.cristalPropio && ventana.hayFoto
        x: caja.x; y: caja.y; width: caja.width; height: caja.height
        scale: caja.scale; transformOrigin: caja.transformOrigin; opacity: caja.opacity
        transform: [Pliegue {}, Inclina {}, Balancea {}]
        radius: ventana.radioCaja; color: "transparent"
        topLeftRadius: ventana.pegadaLado === "arriba" || ventana.pegadaLado === "izquierda" ? 0 : radius
        topRightRadius: ventana.pegadaLado === "arriba" || ventana.pegadaLado === "derecha" ? 0 : radius
        bottomLeftRadius: ventana.pegadaLado === "abajo" || ventana.pegadaLado === "izquierda" ? 0 : radius
        bottomRightRadius: ventana.pegadaLado === "abajo" || ventana.pegadaLado === "derecha" ? 0 : radius
        Item {
            id: fijo
            x: -caja.x; y: -caja.y; width: ventana.width; height: ventana.height
            layer.enabled: parent.visible
            MultiEffect { anchors.fill: parent; source: ventana.prestada ? foto : captura.item; blurEnabled: true; blur: 1; blurMax: 64
                brightness: -0.05; contrast: 0.05; saturation: 0.2 }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: Paneles.cerrar() }

    Item {
        id: caja
        focus: true
        // (these run before each panel's own onPressed, which only gets the keys Foco doesn't want)
        Keys.onTabPressed: (k) => k.accepted = ventana.conFoco && foco.tecla(k)
        Keys.onBacktabPressed: (k) => k.accepted = ventana.conFoco && foco.tecla(k)
        Keys.onUpPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onDownPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onLeftPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onRightPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onReturnPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onEnterPressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Keys.onSpacePressed: (k) => k.accepted = foco.puesto && foco.tecla(k)
        Foco { id: foco; caja: parent }          // (caja: caja would bind to itself)
        HoverHandler { enabled: foco.puesto; property point antes: Qt.point(-1, -1); onEnabledChanged: antes = Qt.point(-1, -1)     // back to the mouse: no ring
            onPointChanged: { const p = point.scenePosition; if (antes.x < 0) antes = p; else if (Math.abs(p.x - antes.x) + Math.abs(p.y - antes.y) > 12) foco.soltar() } }
        Keys.onEscapePressed: if (!ventana.alEscapar || !ventana.alEscapar()) Paneles.cerrar()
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
            : ventana.arribaFijo >= 0 ? ventana.height * ventana.arribaFijo : ventana.margen + (ventana.height - height - ventana.margen * 2) * (ventana.desde === "centro" ? 0.5 : ventana.alturaLado)) + dy * (1 - ventana.progreso) * Ajustes.a.panelDesplazamiento
            // centred panels rise a little as they appear and sink as they go (only growing in place looked flat)
            + (ventana.desde === "centro" && ventana.estiloAnim !== "ninguna" && ventana.estiloAnim !== "fundido" ? 22 * (1 - ventana.progreso) * Ajustes.a.panelDesplazamiento : 0)
        opacity: ventana.progreso
        readonly property bool letraLibre: ventana.encaje < 1
        scale: ventana.encaje * (ventana.estiloAnim === "escala" ? 0.82 + 0.18 * ventana.progreso : ventana.estiloAnim === "acercar" ? 1.14 - 0.14 * ventana.progreso
            : mueve ? 0.95 + 0.05 * ventana.progreso : 1)
        transform: [Pliegue {}, Inclina {}, Balancea {}]
        transformOrigin: ventana.desde === "arriba" ? Item.Top : ventana.desde === "abajo" ? Item.Bottom : Item.Center
        MouseArea { anchors.fill: parent; z: -1 }   // clicks inside don't close it
    }
}
