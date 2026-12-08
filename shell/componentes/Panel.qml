import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../nucleo"
import "../servicios"

// Base de todos los paneles: ventana a pantalla completa en la pantalla enfocada, fondo que oscurece un poco,
// el contenido entra desde un borde (o con escala) y se cierra con Esc o tocando fuera.
PanelWindow {
    id: ventana
    required property string nombre
    property string desde: "arriba"          // arriba | abajo | izquierda | derecha | centro
    property real oscurecer: Ajustes.a.panelOscurecer
    property int margen: 56
    // «centro» con el borde de arriba fijo (fracción del alto de la pantalla): crece hacia abajo sin moverse (lanzador spotlight)
    property real arribaFijo: -1
    // hueco de la barra lateral (barraPosicion izquierda/derecha) para que los paneles no queden debajo
    // «Paneles pegados» (Centro → Movimiento → Paneles): los que salen de un borde quedan unidos a la barra o al marco,
    // con las esquinas de ese lado rectas, como si nacieran de ella (idea de «Riel»; dibujo propio)
    readonly property string pegadaLado: Ajustes.a.panelPegado && ["arriba", "abajo", "izquierda", "derecha"].indexOf(desde) >= 0 ? desde : ""
    function reserva(l) {   // lo que ocupan la barra y el marco en ese borde (igual que sus exclusiveZone)
        const pos = Ajustes.a.barraPosicion, c = Ajustes.a.barraCara && Ajustes.a.barraCara !== "auto" ? Ajustes.a.barraCara : Ajustes.a.barraFlotante ? "islas" : "menus"
        const flota = c === "islas" || c === "pildoras"
        let r = 0
        // la muesca («Muesca» no cuenta: los paneles pegados salen del marco y la tapan, como la isla que crece de ella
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
    property real alineacion: 0.5            // 0 = izquierda/arriba, 1 = derecha/abajo
    // «Detrás del panel» (Centro → Movimiento): desenfocar solo lo que queda debajo de la tarjeta y dejar el escritorio
    // nítido alrededor, como «Riel» o «Burbujas» (comparativa de escritorios). Los paneles que no son una tarjeta
    // (vista, letras, rueda, fondos) ponen cristalSolo: false y siguen tapando la pantalla.
    property bool cristalSolo: true
    property real radioCaja: Math.round(Estilo.radio * 1.45)      // el de Tarjeta
    readonly property bool soloDetras: cristalSolo && Ajustes.a.panelFondo === "panel"
    readonly property bool pedido: Paneles.abierto === nombre
    readonly property bool enEstaPantalla: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === screen.name : true
    readonly property bool abierto: pedido && enEstaPantalla
    signal abriendo()
    // Elegir con el ratón solo si se ha movido de verdad: el panel suele aparecer justo debajo del puntero y el primer
    // aviso de «el ratón está aquí» elegía lo de debajo (Super+Tab iba a otra app; Enter en Sesión cerraba la sesión)
    property point raton0: Qt.point(-1, -1)
    function ratonSeMovio(item, m) {
        const g = item.mapToItem(null, m.x, m.y)
        if (raton0.x < 0) { raton0 = g; return false }
        return Math.abs(g.x - raton0.x) + Math.abs(g.y - raton0.y) > 6
    }
    onProgresoChanged: if (Quickshell.env("IROKAI_DEPURAR")) console.log("panel", nombre, "progreso", progreso.toFixed(2), "opacidad caja", caja.opacity.toFixed(2))

    visible: abierto || salida.running
    // Abierto del todo con el cristal puesto, el panel tapa la pantalla con una imagen opaca: mientras tanto se pausa el
    // desenfoque de Hyprland (nucleo/Rendimiento.qml). Si no, cada fotograma del panel le hacía volver a desenfocar las
    // ventanas translúcidas de debajo, que no se ven: con una terminal detrás el scroll iba a ~55 fps; sin, a ~128
    // (05/12/2026, dev/fps.py).
    readonly property bool tapa: cristal.visible && progreso >= 1 && oscurecer < 1
    onTapaChanged: Rendimiento.tapar(tapa)
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-" + nombre
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // La barra sigue pulsable con el panel abierto: el panel no recibe clics en su franja. Antes el primer clic en la
    // barra solo cerraba el panel (para ir de «Hoy» a los ajustes rápidos hacían falta dos; 04/12/2026, clics reales)
    readonly property var barrasAqui: (Paneles.superficies.barra || []).filter(b => b && b.screen === ventana.screen && b.visible)
    readonly property real franjaArriba: Math.max(0, ...barrasAqui.filter(b => !b.abajo).map(b => b.implicitHeight))
    readonly property real franjaAbajo: Math.max(0, ...barrasAqui.filter(b => b.abajo).map(b => b.implicitHeight))
    mask: Region { item: zonaClics }
    Item { id: zonaClics; x: 0; y: ventana.franjaArriba; width: ventana.width; height: Math.max(0, ventana.height - ventana.franjaArriba - ventana.franjaAbajo) }
    onAbiertoChanged: { if (abierto) { raton0 = Qt.point(-1, -1); abriendo(); progreso = 0; entrada.restart(); Paneles.registrar("panel", ventana) }
                        else { salida.restart(); Paneles.quitarRegistro("panel", ventana) } }
    Component.onDestruction: { if (tapa) Rendimiento.tapar(false); Paneles.quitarRegistro("panel", ventana) }
    // pedido otra vez estando abierto, con otro argumento (otra pestaña, otro texto…)
    Connections { target: Paneles; function onArgumentoChanged() { if (ventana.abierto) ventana.abriendo() } }
    Component.onCompleted: { pegarTarjetas(); if (abierto) { abriendo(); progreso = 0; entrada.restart() } }

    property real progreso: 0
    // Glitch al abrir: unos saltos laterales y un desdoble de color durante ~180 ms
    property real glitch: 0
    SequentialAnimation { id: animGlitch
        NumberAnimation { target: ventana; property: "glitch"; to: 1; duration: 40 }
        NumberAnimation { target: ventana; property: "glitch"; to: -0.6; duration: 50 }
        NumberAnimation { target: ventana; property: "glitch"; to: 0.35; duration: 40 }
        NumberAnimation { target: ventana; property: "glitch"; to: 0; duration: 60 } }
    onAbriendo: {}
    // Cómo entra (Centro → Movimiento): deslizar, crecer, fundido, muelle o al instante
    readonly property string estiloAnim: Ajustes.a.panelAnim
    NumberAnimation { id: entrada; target: ventana; property: "progreso"; to: 1
        duration: ventana.estiloAnim === "ninguna" ? 1 : ventana.estiloAnim === "muelle" ? Math.round(Estilo.lento * 1.5) : Estilo.lento
        easing.type: ventana.estiloAnim === "muelle" ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.6; easing.bezierCurve: Estilo.curvaEntrada }
    NumberAnimation { id: salida; target: ventana; property: "progreso"; to: 0; duration: ventana.estiloAnim === "ninguna" ? 1 : Estilo.normal
        easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaSalida }

    // Fotogramas que pinta el panel (dev/fps.py, IPC pruebaUI fps): solo escucha mientras se mide
    Item { id: sondaFps; readonly property var qw: Window.window
        Connections { target: sondaFps.qw; enabled: PruebaUI.midiendo && ventana.abierto
            function onFrameSwapped() { PruebaUI.fotograma() } } }
    // Cristal propio: al abrir se captura UNA vez lo que hay detrás (a media resolución) y se desenfoca una vez; queda como
    // imagen fija debajo del velo. Antes lo desenfocaba Hyprland (regla de capa con blur) en CADA fotograma: al hacer scroll
    // el panel se repinta entero y la Intel no pasaba de ~45 fps con tirones de 50-70 ms; sin su desenfoque, 143 fps
    // (05/12/2026, dev/fps.py). Sin efectos (juego, ahorro, desenfoque apagado) no hay cristal, como antes.
    readonly property bool cristalPropio: Rendimiento.vidrio
    ScreencopyView {
        id: captura
        anchors.fill: parent; visible: false              // solo como fuente del desenfoque
        // (sin constraintSize: a media resolución Hyprland devolvía la imagen repetida en vertical con dos pantallas)
        captureSource: ventana.abierto && ventana.cristalPropio ? ventana.screen : null
        live: false; paintCursor: false
        // (captura sola al estar listo: llamar a captureFrame() al poner la fuente llegaba antes de tiempo, «no recording
        //  context is ready», y no servía de nada)
    }
    // en una capa: el desenfoque se calcula al llegar la captura y luego se reutiliza la imagen (un MultiEffect suelto lo
    // recalculaba en cada fotograma del panel)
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
    // «Detrás del panel»: la captura desenfocada solo dentro de la tarjeta. La capa de «fijo» calcula el desenfoque una
    // vez; al moverse con la caja (entrada) solo se desplaza la imagen ya hecha. (Con ShaderEffectSource + hideSource la
    // capa de pantalla completa seguía viéndose, 06/12/2026.)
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
        opacity: ventana.progreso

        scale: ventana.estiloAnim === "escala" ? 0.82 + 0.18 * ventana.progreso : ventana.estiloAnim === "fundido" || ventana.estiloAnim === "ninguna" ? 1 : 0.95 + 0.05 * ventana.progreso
        transformOrigin: ventana.desde === "arriba" ? Item.Top : ventana.desde === "abajo" ? Item.Bottom : Item.Center
        MouseArea { anchors.fill: parent; z: -1 }   // los clics dentro no cierran
    }
}
