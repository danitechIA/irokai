import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../../nucleo"
import "../../servicios"
import "../../componentes"
import "Catalogo.js" as Cat

// Music bars. Linear styles: bars, mirror (grow both ways), wave (line), silk and aurora (smooth
// curves) and peaks (dots). Round ones (always free-floating): ring (bars in a circle), circular wave, pulsing rings and the
// dot sphere (shaders/esfera.frag, Irokai's own).
// Linear ones can be attached to an edge (full length or a centred %, at any distance from the edge), with the
// bass in the middle (symmetric) or inverted.
// They only move while something is playing and they're visible (cava stops otherwise).
Item {
    id: raiz
    property var datos: ({})
    readonly property string estilo: datos.variante || "barras"
    readonly property bool redondo: Cat.redondo(Object.assign({ tipo: "barras" }, datos, { variante: estilo }))
    readonly property bool anillo: estilo === "anillo"
    readonly property string borde: redondo ? "libre" : Cat.opcion(datos, "borde")
    readonly property bool enBorde: borde !== "libre"
    readonly property int bandas: Cat.opcion(datos, "bandas")
    readonly property int alto: Cat.opcion(datos, "alto")
    readonly property real largo: (redondo || !enBorde ? 100 : Cat.opcion(datos, "largo")) / 100
    readonly property int sepBorde: enBorde ? Cat.opcion(datos, "separacionBorde") : 0
    readonly property bool simetria: Cat.opcion(datos, "simetria")
    readonly property bool invertir: Cat.opcion(datos, "invertir")
    readonly property real hueco: Cat.opcion(datos, "hueco") / 100
    readonly property bool redondas: Cat.opcion(datos, "redondas")
    readonly property int suav: Cat.opcion(datos, "suavidad")
    readonly property bool caratula: Cat.opcion(datos, "caratula")
    readonly property bool conImagen: redondo && caratula && estilo !== "esfera" && !!Musica.actual && !!Musica.actual.trackArtUrl      // (the cover in the middle came out nearly black on a light wallpaper)
    readonly property real brillo: Cat.opcion(datos, "brillo") / 100
    readonly property string color: Cat.opcion(datos, "color")
    readonly property bool vertical: borde === "izquierda" || borde === "derecha"
    // free: its own size; on an edge, Widgets.qml gives it the screen length (and the thickness: height + gap)
    implicitWidth: redondo ? alto * 2 : 900; implicitHeight: redondo ? alto * 2 : alto + sepBorde
    // "hide without music": hidden unless something is actually playing (a paused player used to leave a row of dots);
    // it waits 4 s after a pause so skipping songs doesn't make it blink
    readonly property bool sonando: !!Musica.actual && Musica.actual.isPlaying
    property bool mostrarMusica: sonando
    onSonandoChanged: if (sonando) { esperaOcultar.stop(); mostrarMusica = true } else esperaOcultar.restart()
    Timer { id: esperaOcultar; interval: 4000; onTriggered: raiz.mostrarMusica = raiz.sonando }
    visible: !Cat.opcion(datos, "soloConMusica") || mostrarMusica
    // asks for the visualiser (cava) only while visible: with windows on top the widget layer hides and cava stops
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    property bool pide: false
    function pedirlo(si) { if (si !== pide) { Visualizador.usuarios += si ? 1 : -1; pide = si } }
    onALaVistaChanged: pedirlo(aLaVista)
    Component.onCompleted: { pedirlo(aLaVista); Visualizador.pedir(bandas) }
    Component.onDestruction: pedirlo(false)
    onBandasChanged: Visualizador.pedir(bandas)

    // Colours: a single one (with its shade), gradients between two palette colours, or "rainbow" (all three, side to side)
    readonly property color c1: color === "secundario" || color === "secundario-terciario" ? Paleta.secundario
                                : color === "terciario" ? Paleta.terciario : color === "blanco" ? "white" : Paleta.acento
    readonly property color c2: color === "degradado" || color === "secundario-terciario" ? Paleta.terciario
                                : color === "primario-secundario" || color === "doble" ? Paleta.secundario : color === "arcoiris" || color === "doble-terciario" ? Paleta.terciario : Paleta.alfa(c1, 0.25)   // (shapes without halves: the two colours as a gradient)
    // "doble": each half of the bars has its own colour (left: principal, right: secondary or tertiary), fading downwards
    readonly property bool doble: color === "doble" || color === "doble-terciario"
    function tinta(t) {   // colour along the length (0..1): varies for the rainbow and the two-colour modes
        if (doble) return t < 0.5 ? Paleta.acento : color === "doble" ? Paleta.secundario : Paleta.terciario
        if (color !== "arcoiris") return c1
        return t < 0.5 ? Qt.tint(Paleta.acento, Paleta.alfa(Paleta.secundario, t * 2)) : Qt.tint(Paleta.secundario, Paleta.alfa(Paleta.terciario, (t - 0.5) * 2))
    }
    readonly property var v: Visualizador.valores
    // its own bands: cava provides as many as the hungriest widget wants and they're grouped here (20 bands came out as 48)
    readonly property int n: Math.max(1, Math.min(bandas, v.length || bandas))
    // value of bar k: with symmetry the bass goes in the middle; inverting puts the treble where the bass was
    function val(k) {
        let i = k
        if (simetria && n > 1) i = Math.round(Math.abs(2 * k - (n - 1)) / (n - 1) * (n - 1))
        if (invertir) i = n - 1 - i
        if (v.length <= n) return v[i] || 0
        const a = Math.floor(i * v.length / n), b = Math.max(a + 1, Math.floor((i + 1) * v.length / n)); let t = 0
        for (let j = a; j < b; j++) t += v[j] || 0
        return t / (b - a)
    }
    // average of 8 band groups (for the sphere and the rings)
    readonly property var grupos: { const g = [0, 0, 0, 0, 0, 0, 0, 0]; if (!v.length) return g
        for (let k = 0; k < 8; k++) { const a = Math.floor(k * v.length / 8), b = Math.max(a + 1, Math.floor((k + 1) * v.length / 8)); let t = 0
            for (let i = a; i < b; i++) t += v[i] || 0; g[k] = t / (b - a) }
        return g }
    readonly property real media: { let t = 0; for (let i = 0; i < n; i++) t += v[i] || 0; return t / n }

    // Glass box behind it
    Tarjeta { anchors.fill: parent; visible: Cat.opcion(raiz.datos, "fondoCaja"); sombra: false; radius: raiz.redondo ? width / 2 : Estilo.radio * 1.4 }

    // Canvas "grows upwards from the bottom"; rotated for the other edges
    Item {
        id: lienzo
        visible: !raiz.redondo
        width: raiz.vertical ? raiz.height : raiz.width
        height: raiz.vertical ? raiz.width : raiz.height
        anchors.centerIn: parent
        rotation: raiz.borde === "arriba" ? 180 : raiz.borde === "izquierda" ? 90 : raiz.borde === "derecha" ? -90 : 0
        // drawing area: the length % centred and offset from the edge (the canvas bottom = the edge)
        Item {
            id: zona
            width: lienzo.width * raiz.largo; height: lienzo.height - raiz.sepBorde
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property real paso: width / raiz.n
            // bars / mirror / peaks
            Repeater {
                model: raiz.estilo === "onda" || raiz.redondo || raiz.suave ? 0 : raiz.n
                Rectangle {
                    required property int index
                    readonly property real valor: raiz.val(index)
                    readonly property real h: 3 + (zona.height - 3) * valor * (raiz.estilo === "espejo" ? 0.5 : 1)
                    readonly property real ancho: Math.max(2, zona.paso * (1 - raiz.hueco))
                    x: index * zona.paso + (zona.paso - ancho) / 2; width: ancho
                    height: raiz.estilo === "picos" ? width : raiz.estilo === "espejo" ? h * 2 : h
                    y: raiz.estilo === "picos" ? zona.height - h - width / 2 : raiz.estilo === "espejo" ? zona.height / 2 - h : zona.height - h
                    radius: raiz.estilo === "picos" ? width / 2 : raiz.redondas ? Math.min(width / 2, 4) : 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: raiz.tinta(index / raiz.n) }
                        GradientStop { position: 1; color: raiz.color === "arcoiris" || raiz.doble ? Paleta.alfa(raiz.tinta(index / raiz.n), raiz.doble ? 0.55 : 0.3) : raiz.c2 } }
                    Behavior on y { enabled: raiz.suav > 0; NumberAnimation { duration: raiz.suav } }
                    Behavior on height { enabled: raiz.suav > 0; NumberAnimation { duration: raiz.suav } }
                }
            }
            // silk / aurora
            Shape {
                id: seda
                visible: raiz.suave && raiz.n > 1; anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                readonly property bool espejo: raiz.estilo === "aurora"
                readonly property real base: espejo ? height / 2 : height
                readonly property real alto: espejo ? height / 2 : height
                // fill (no stroke: the base doesn't show) and, on top, just the curve's line
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: seda.base
                        GradientStop { position: 0; color: Paleta.alfa(raiz.c1, 0.6) }
                        GradientStop { position: 1; color: Paleta.alfa(raiz.c2, seda.espejo ? 0.35 : 0.02) } }
                    PathSvg { path: seda.visible ? raiz.curva(seda.base, seda.alto, 1, false) : "" }
                }
                ShapePath { strokeColor: Paleta.alfa(raiz.c1, 0.95); strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathSvg { path: seda.visible ? raiz.curva(seda.base, seda.alto, 1, true) : "" } }
                ShapePath {   // the bottom half of the aurora
                    strokeColor: "transparent"; fillColor: seda.espejo ? Paleta.alfa(raiz.c2, 0.3) : "transparent"
                    PathSvg { path: seda.visible && seda.espejo ? raiz.curva(seda.base, seda.alto, -1, false) : "" }
                }
                ShapePath { strokeColor: seda.espejo ? Paleta.alfa(raiz.c2, 0.9) : "transparent"; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathSvg { path: seda.visible && seda.espejo ? raiz.curva(seda.base, seda.alto, -1, true) : "" } }
            }
            // wave
            Shape {
                visible: raiz.estilo === "onda"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: raiz.c1; strokeWidth: 3; fillColor: Paleta.alfa(raiz.c1, 0.18); capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: {
                            const p = [Qt.point(0, zona.height)]
                            for (let i = 0; i < raiz.n; i++) p.push(Qt.point((i + 0.5) * zona.paso, zona.height - 3 - (zona.height - 6) * raiz.val(i)))
                            p.push(Qt.point(zona.width, zona.height)); return p
                        }
                    }
                }
            }
        }
    }
    // silk (a smooth curve rising from the floor, with a gradient) and aurora (the same curve mirrored from the centre):
    // quadratic curves through the bands' midpoints, no spikes
    function curva(base, alto, signo, abierta) {
        const w = zona.width, pasoX = zona.paso, pts = []
        for (let i = 0; i < raiz.n; i++) pts.push([(i + 0.5) * pasoX, base - signo * (2 + (alto - 4) * raiz.val(i))])
        let d = abierta ? "M 0 " + pts[0][1] : "M 0 " + base + " L 0 " + pts[0][1]
        for (let i = 0; i < pts.length - 1; i++) {
            const mx = (pts[i][0] + pts[i + 1][0]) / 2, my = (pts[i][1] + pts[i + 1][1]) / 2
            d += " Q " + pts[i][0] + " " + pts[i][1] + " " + mx + " " + my
        }
        const u = pts[pts.length - 1]
        return abierta ? d + " L " + w + " " + u[1] : d + " L " + w + " " + u[1] + " L " + w + " " + base + " Z"
    }
    // closed curve around a circle (circular wave): radius r0 + length × value, smoothed like silk
    function curvaPolar(cx, cy, r0, largoR) {
        const pts = []
        for (let i = 0; i < raiz.n; i++) { const a = i / raiz.n * Math.PI * 2 - Math.PI / 2, r = r0 + largoR * raiz.val(i)
            pts.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r]) }
        const m = (p, q) => [(p[0] + q[0]) / 2, (p[1] + q[1]) / 2]
        const ini = m(pts[pts.length - 1], pts[0])
        let d = "M " + ini[0] + " " + ini[1]
        for (let i = 0; i < pts.length; i++) { const q = m(pts[i], pts[(i + 1) % pts.length]); d += " Q " + pts[i][0] + " " + pts[i][1] + " " + q[0] + " " + q[1] }
        return d + " Z"
    }
    readonly property bool suave: estilo === "seda" || estilo === "aurora"

    // Artwork in the middle of the round styles (pulses with the music), or a faint note if there's none
    Item {
        id: centro
        visible: (raiz.anillo || raiz.estilo === "circular" || raiz.estilo === "anillos") && raiz.caratula
        anchors.centerIn: parent; width: raiz.width * 0.46; height: width
        scale: 1 + raiz.media * 0.2
        Behavior on scale { enabled: raiz.suav > 0; NumberAnimation { duration: raiz.suav + 20 } }
        Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.alfa(raiz.c1, 0.08); border.width: 2; border.color: Paleta.alfa(raiz.c1, 0.6) }
        ClippingRectangle {
            anchors.centerIn: parent; width: parent.width - 10; height: width; radius: width / 2; color: "transparent"
            visible: !!Musica.actual && !!Musica.actual.trackArtUrl
            Image { anchors.fill: parent; source: Musica.actual ? Musica.actual.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop
                asynchronous: true; sourceSize: Qt.size(256, 256); opacity: 0.85 } }
        Icono { anchors.centerIn: parent; visible: !Musica.actual || !Musica.actual.trackArtUrl; text: "󰝚"; tam: parent.width / 3
            color: Paleta.alfa(raiz.c1, Musica.actual ? 0.8 : 0.35) }
    }
    // ring: the bands around a circle
    Item {
        id: aro
        visible: raiz.anillo; anchors.fill: parent
        readonly property real r0: width * 0.26
        readonly property real largoR: width * 0.22
        Repeater {
            model: raiz.anillo ? raiz.n : 0
            Rectangle {
                required property int index
                readonly property real valor: raiz.val(index)
                width: Math.max(2, Math.PI * 2 * aro.r0 / raiz.n * (1 - raiz.hueco)); height: 3 + aro.largoR * valor; radius: raiz.redondas ? width / 2 : 0
                x: aro.width / 2 - width / 2; y: aro.height / 2 - aro.r0 - height
                transform: Rotation { origin.x: width / 2; origin.y: aro.r0 + height; angle: index * 360 / raiz.n }
                gradient: Gradient {
                    GradientStop { position: 0; color: raiz.tinta(index / raiz.n) }
                    GradientStop { position: 1; color: raiz.color === "arcoiris" || raiz.doble ? Paleta.alfa(raiz.tinta(index / raiz.n), raiz.doble ? 0.55 : 0.3) : raiz.c2 } }
                Behavior on height { enabled: raiz.suav > 0; NumberAnimation { duration: raiz.suav } }
            }
        }
    }
    // circular wave: a closed curve that stretches with each band, with a halo
    Shape {
        id: circular
        visible: raiz.estilo === "circular"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        readonly property string d: visible ? raiz.curvaPolar(width / 2, height / 2, width * 0.27, width * 0.2) : ""
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient { centerX: circular.width / 2; centerY: circular.height / 2; centerRadius: circular.width / 2
                focalX: centerX; focalY: centerY
                GradientStop { position: 0.45; color: Paleta.alfa(raiz.c2, 0.05) }
                GradientStop { position: 0.75; color: Paleta.alfa(raiz.c1, 0.15 + 0.35 * raiz.brillo) } }
            PathSvg { path: circular.d }
        }
        ShapePath { strokeColor: raiz.c1; strokeWidth: 3; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathSvg { path: circular.d } }
    }
    // rings: concentric circles, each with a group of bands (outer = bass), pulsing and glowing
    Repeater {
        model: raiz.estilo === "anillos" ? 4 : 0
        Rectangle {
            required property int index
            readonly property real e: (raiz.grupos[index * 2] + raiz.grupos[index * 2 + 1]) / 2
            anchors.centerIn: parent
            width: raiz.width * (0.95 - index * 0.13); height: width; radius: width / 2
            color: "transparent"; border.width: 2 + e * 6
            border.color: Paleta.alfa(index % 2 ? raiz.c2 : raiz.c1, 0.25 + 0.55 * e + 0.2 * raiz.brillo)
            scale: 0.86 + e * 0.18
            Behavior on scale { enabled: raiz.suav > 0; NumberAnimation { duration: raiz.suav + 20 } }
        }
    }
    // dot sphere (shader): spins (or twists, or pulses) while playing; still otherwise
    ShaderEffect {
        id: esfera
        visible: raiz.estilo === "esfera"; anchors.fill: parent
        fragmentShader: visible ? "../../shaders/esfera.frag.qsb" : ""
        readonly property string mov: Cat.opcion(raiz.datos, "movimiento")
        property real tiempo: 0
        property real giro: 0
        readonly property real filas: ({ ligera: 14, media: 20, densa: 28 })[Cat.opcion(raiz.datos, "densidad")] || 20
        readonly property real brillo: raiz.brillo
        readonly property real aurora: mov === "aurora" ? 1 : 0
        readonly property real latido: mov === "latido" ? 1.6 : 0.6
        readonly property color c1: raiz.c1
        readonly property color c2: raiz.color === "acento" || raiz.color === "secundario" || raiz.color === "terciario" || raiz.color === "blanco" ? Paleta.terciario : raiz.c2
        readonly property vector4d b1: Qt.vector4d(raiz.grupos[0], raiz.grupos[1], raiz.grupos[2], raiz.grupos[3])
        readonly property vector4d b2: Qt.vector4d(raiz.grupos[4], raiz.grupos[5], raiz.grupos[6], raiz.grupos[7])
        Timer {
            running: esfera.visible && raiz.aLaVista && Visualizador.activo
            interval: Cat.opcion(raiz.datos, "fps") === "60" ? 16 : 33; repeat: true
            onTriggered: { const dt = interval / 1000; esfera.tiempo += dt
                esfera.giro = (esfera.giro + dt * (Cat.opcion(raiz.datos, "giro") / 100) * (0.6 + raiz.media * 1.6)) % (Math.PI * 2) }
        }
    }
}
