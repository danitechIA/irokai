import QtQuick
import "../../nucleo"
import "../../servicios"

// Crossfade between two wallpaper images (used by Escritorio.qml). A plain Item, so it can be tested headless
// (dev/ci/pruebas/test_fondo_fundido.py, with rapid changes).
Item {
    id: raiz
    property string ruta: ""
    onRutaChanged: cambiar()
    Component.onCompleted: cambiar()
    // Crossfade between two layers. "arriba" is the fully visible one and is NEVER touched until the new one is fully in.
    // (Otherwise, with several Super+N in a row, the next image loaded into the layer on screen, which went black
    // while loading, and when the other finished the newest got cleared: black wallpaper, or the old one.)
    property var arriba: null
    property var origen: null         // Qt.point (0…1) the transition opens from; null: a random spot
    // a url, never a string: String(image.source) comes back decoded ("Imágenes") and the text we build is encoded ("Im%C3%A1genes"),
    // so any wallpaper with an accent or a space in its path loaded and was never shown
    property url pedida: ""
    // Shader effects (shaders/transicion.frag; the order is the shader's "modo" 1…16)
    readonly property var mascaras: ["barrido", "circulo", "franjas", "pixeles", "disolver", "ondas", "rombos", "persiana",
                                     "cortina", "reloj", "panal", "tinta", "derretir", "glitch", "iris", "cuadros"]
    readonly property var todos: ["fundido", "zoom", "deslizar"].concat(mascaras)
    readonly property var recorren: ["deslizar", "barrido", "circulo", "ondas", "rombos", "cortina", "reloj", "panal", "tinta", "iris"]
    property string ultimo: ""
    property bool conForma: false     // «variado» only with the effects that travel across the screen: with the colours following, a fade, or squares and grain all over at once, look like an instant change
    // for Telon.qml: the layer coming in (its effect and how far it is), and a wait until the colours are ready
    property var entrando: null
    signal empieza()
    property bool retenido: false
    property var enEspera: null
    onRetenidoChanged: if (!retenido && enEspera) { const c = enEspera; enEspera = null; c.mostrar() }
    property string efecto: ""        // the one that is playing or played last (the Centre shows its name)
    function elegir(tr) {
        if (tr !== "variado") return tr
        const l = conForma ? recorren : todos
        let e = ultimo
        while (e === ultimo) e = l[Math.floor(Math.random() * l.length)]
        ultimo = e
        return e
    }

    function cambiar() {
        pedida = ruta ? Irokai.url(ruta) : ""; enEspera = null
        if (arriba && String(arriba.source) === String(pedida)) {            // back to the one already showing: release the other
            const otra = arriba === a ? b : a; otra.entrar.stop(); otra.opacity = 0; otra.source = ""; otra.z = 0; empieza(); entrando = null; return }
        let capa = arriba === a ? b : a                            // always the one NOT showing
        // another one was already coming in and can be seen: it becomes the base right away and the new one enters over
        // it. (Before, the new one was loaded into that same layer: with Super+N 3-5 times quickly, the one coming in
        // vanished, the FIRST wallpaper reappeared and the animation went from it.)
        if (capa.entrar.running && capa.status === Image.Ready && capa.opacity > 0.05) {
            capa.terminar()
            const vieja = capa === a ? b : a
            capa.z = 1; arriba = capa
            vieja.entrar.stop(); vieja.opacity = 0; vieja.source = ""; vieja.z = 0
            capa = vieja
        }
        if (String(capa.source) === String(pedida) && capa.status === Image.Ready) { capa.mostrar(); return }
        capa.entrar.stop(); capa.opacity = 0; capa.z = 0
        capa.source = pedida
    }
    function entro(capa) {
        if (String(capa.source) !== String(pedida)) return                 // (a stale load that finished late: doesn't cover the new one)
        const otra = capa === a ? b : a
        capa.z = 1; arriba = capa
        entrando = null
        otra.opacity = 0; otra.source = ""; otra.z = 0             // only one image in memory at rest
    }

    component Capa: Image {
        id: capa
        property alias entrar: entrar
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; smooth: true
        sourceSize: Qt.size(raiz.width * 1.0, raiz.height * 1.0)
        opacity: 0
        // at the "ligero" level (power saving or "irokai rendimiento ligero") the wallpaper changes without a transition
        readonly property string tr: Rendimiento.nivel === "ligero" ? "ninguna" : Fondo.transicion
        // the effect of THIS change: the chosen one, or (with «variado», the default) a different one each time
        property string ef: "fundido"
        readonly property int modo: raiz.mascaras.indexOf(ef) + 1          // 0 = no mask (fundido, zoom, deslizar)
        readonly property int dur: ef === "ninguna" ? 1 : Ajustes.a.fondoDuracion
        property real prog: 1
        property real ang: 0
        property point origen: Qt.point(0.5, 0.5)
        property real semilla: 0
        readonly property real corrido: raiz.width > 0 ? desliz.x / raiz.width : 0      // «deslizar»: 1 outside, 0 in place
        transform: Translate { id: desliz; x: 0 }
        function terminar() { entrar.stop(); opacity = 1; scale = 1; desliz.x = 0; prog = 1 }
        function mostrar() {
            if (String(source) !== String(raiz.pedida)) return
            if (raiz.retenido) { raiz.enEspera = capa; return }
            ef = raiz.elegir(tr); raiz.efecto = ef
            ang = Math.random() * Math.PI * 2; semilla = Math.random() * 100
            origen = raiz.origen || Qt.point(0.2 + Math.random() * 0.6, 0.2 + Math.random() * 0.6)
            prog = modo > 0 ? 0 : 1
            z = 2; entrar.restart()
            raiz.entrando = capa; raiz.empieza()
        }
        onStatusChanged: if (status === Image.Ready && source != "") mostrar()
        // the mask only while it's coming in: at rest the image is drawn as is (no extra GPU cost)
        layer.enabled: modo > 0 && entrar.running
        layer.effect: ShaderEffect {
            property variant source
            property real progreso: capa.prog
            property real modo: capa.modo
            property real angulo: capa.ang
            property real cx: capa.origen.x
            property real cy: capa.origen.y
            property real ancho: capa.width
            property real alto: capa.height
            property real semilla: capa.semilla
            property real inverso: 0
            fragmentShader: "../../shaders/transicion.frag.qsb"
        }
        ParallelAnimation {
            id: entrar
            NumberAnimation { target: capa; property: "opacity"; from: (capa.ef === "deslizar" || capa.modo > 0) ? 1 : 0; to: 1; easing.type: Easing.InOutQuad; duration: capa.dur }
            NumberAnimation { target: capa; property: "scale"; from: capa.ef === "zoom" ? 1.15 : capa.ef === "fundido" ? 1.04 : capa.modo > 0 ? 1.03 : 1; to: 1; easing.type: Easing.OutCubic
                duration: Math.round(capa.dur * 1.4) }
            NumberAnimation { target: desliz; property: "x"; from: capa.ef === "deslizar" ? raiz.width : 0; to: 0; easing.type: Easing.InOutQuad; duration: capa.dur }
            NumberAnimation { target: capa; property: "prog"; from: 0; to: 1; easing.type: Easing.InOutSine; duration: capa.dur }      // (InOutCubic crossed the screen in a third of the time: it looked instant)
            onFinished: { capa.prog = 1; raiz.entro(capa) }
        }
    }
    // Fallback: with no viewable image at all (wallpaper deleted, damaged state file, bad path),
    // a gradient in your colours instead of a black desktop
    Rectangle {
        anchors.fill: parent; z: -1
        visible: !raiz.arriba || raiz.arriba.status !== Image.Ready
        gradient: Gradient { orientation: Gradient.Vertical
            GradientStop { position: 0; color: Paleta.fondo } GradientStop { position: 1; color: Paleta.acentoCaja } }
    }
    Capa { id: a }
    Capa { id: b }
}
