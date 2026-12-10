import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Wallpaper picker (Super + hold N): 3D carousel, hexagon honeycomb or skew (a row of slanted cards,
// the centre one wide, with a small bar on top: the "Mono" profile's).
// ← → (or wheel) move · ↑ ↓ category/row · Tab colour · Enter set (Shift: this display only) · R random · F favourite · Del hide · O order · V view · Esc
Panel {
    id: panel
    cristalSolo: false     // not a card: it covers the screen (Panel.qml, "Behind the panel")
    nombre: "fondos"
    desde: "centro"; oscurecer: 0.78; margen: 0
    ancho: screen.width; alto: screen.height
    property string categoria: "todas"
    property string colorFiltro: ""   // (not "color": that's the window's colour)
    property string orden: "categoria"
    property int idx: 0
    readonly property string vista: Ajustes.a.fondosVista
    readonly property var vistas: ["carrusel", "panal", "sesgo"]
    function siguienteVista() { Ajustes.a.fondosVista = vistas[(vistas.indexOf(vista) + 1) % vistas.length]; Ajustes.guardar() }
    onVistaChanged: { saltar = true; finSalto.restart() }
    readonly property var ordenes: [["categoria", "Categoría", "󰉋"], ["nuevos", "Más nuevos", "󰥔"], ["color", "Por color", "󰏘"], ["favoritos", "Favoritos primero", "󰋑"]]

    onAbriendo: {
        Fondos.cargar(); categoria = "todas"; colorFiltro = ""; caja.forceActiveFocus()
        if (vistas.indexOf(Paneles.argumento) >= 0) { Ajustes.a.fondosVista = Paneles.argumento; Ajustes.guardar() }
    }
    FileView { id: ordenF; path: Quickshell.env("HOME") + "/.local/state/irokai/.selector-orden"; printErrors: false
        onLoaded: panel.orden = text().trim() || "categoria" }

    readonly property var lista: {
        let l = Fondos.todos.filter(f => (categoria === "todas" || f.c === categoria) && (!colorFiltro || f.k === colorFiltro))
        const rc = {}; Fondos.colores.forEach((c, i) => rc[c[0]] = i)
        if (orden === "nuevos") l = l.slice().sort((a, b) => (b.t || 0) - (a.t || 0))
        else if (orden === "color") l = l.slice().sort((a, b) => (rc[a.k] ?? 99) - (rc[b.k] ?? 99))
        else if (orden === "favoritos") l = l.slice().sort((a, b) => b.f - a.f)
        return l
    }
    // opening (or changing category/colour) jumps straight to the wallpaper without animating: the carousel used to travel from 0
    // to yours through every card in between, creating and loading each image (~400 ms of CPU on open)
    property bool saltar: true
    Timer { id: finSalto; interval: 250; running: true; onTriggered: panel.saltar = false }
    onListaChanged: situar()
    // the panel is created on open with the list already there: "list changed" never arrives, so it stayed at 0 (only right
    // the first time after a desktop restart)
    Component.onCompleted: situar()
    function situar() {
        saltar = true; finSalto.restart()
        // on open, go to the current wallpaper
        // (Fondo.actual is the screen-sized copy, ~/.cache/irokai/pantalla/…: comparing only with the original
        // never matched and the picker always opened at 1/455)
        const i = lista.findIndex(f => f.o === Fondo.actual || (f.g && f.g === Fondo.actual) || (f.m && Fondo.actual.indexOf(f.n) >= 0))
        idx = Math.max(0, Math.min(i >= 0 && !colorFiltro && categoria === "todas" ? i : idx, lista.length - 1))
    }
    readonly property var actual: lista[idx] || null

    function mover(d) { if (lista.length) idx = (idx + d + lista.length) % lista.length }
    function cambiarCategoria(d) {
        const cs = ["todas"].concat(Fondos.categorias); const i = cs.indexOf(categoria)
        categoria = cs[(i + d + cs.length) % cs.length]; idx = 0
    }
    function siguienteColor() {
        const cs = [""].concat(Fondos.colores.map(c => c[0])); colorFiltro = cs[(cs.indexOf(colorFiltro) + 1) % cs.length]; idx = 0
    }
    function cambiarOrden() {
        const i = ordenes.findIndex(o => o[0] === orden); orden = ordenes[(i + 1) % ordenes.length][0]; ordenF.setText(orden)
    }
    // Enter: on every display · Shift+Enter: this one only (with two monitors, a different one on each)
    function poner(soloAqui) { if (actual) { Fondos.poner(actual, soloAqui && Quickshell.screens.length > 1 ? panel.screen.name : ""); Paneles.cerrar() } }
    function alAzar() { if (lista.length > 1) { let j = idx; while (j === idx) j = Math.floor(Math.random() * lista.length); idx = j } }
    function columnasPanal() { return Math.max(3, Math.floor((panel.width - 200) / 186)) }

    caja.Keys.onPressed: (k) => {
        const panal = vista === "panal"
        switch (k.key) {
        case Qt.Key_Left: mover(-1); break
        case Qt.Key_Right: mover(1); break
        case Qt.Key_Up: panal ? mover(-columnasPanal()) : cambiarCategoria(-1); break
        case Qt.Key_Down: panal ? mover(columnasPanal()) : cambiarCategoria(1); break
        case Qt.Key_Tab: siguienteColor(); break
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: poner(k.modifiers & Qt.ShiftModifier); break
        case Qt.Key_R: alAzar(); break
        case Qt.Key_F: if (actual) Fondos.marcarFavorito(actual); break
        case Qt.Key_Delete: if (actual) Fondos.ocultar(actual); break
        case Qt.Key_O: cambiarOrden(); break
        case Qt.Key_V: siguienteVista(); break
        case Qt.Key_Escape: Paneles.cerrar(); break
        default: return
        }
        k.accepted = true
    }

    // ── Header: categories, colours, order and view ──
    ColumnLayout {
        visible: panel.vista !== "sesgo"
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 80, 1300); spacing: Math.round(14 * Estilo.aire)
        Flickable {
            id: flickChips
            Layout.fillWidth: true; implicitHeight: 36; contentWidth: chips.x + chips.width; clip: true
            Row {
                // centred if they fit (the "parent" here is the Flickable's content, which is as wide as the row:
                // comparing with it never centred); if they don't fit, from the left, scrollable
                id: chips; spacing: 6
                x: Math.max(0, (flickChips.width - width) / 2)
                Repeater {
                    model: ["todas"].concat(Fondos.categorias)
                    Boton { required property string modelData; texto: Estilo.mayus(modelData); activo: panel.categoria === modelData; implicitHeight: 32
                        onPulsado: { panel.categoria = modelData; panel.idx = 0 } }
                }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter; spacing: Math.round(8 * Estilo.aire)
            Repeater {
                model: Fondos.colores
                Rectangle {
                    required property var modelData
                    width: 20; height: 20; radius: Math.round(10 * Estilo.radioPeq / 12); color: modelData[1]
                    border.width: panel.color === modelData[0] ? 3 : 1; border.color: panel.color === modelData[0] ? Paleta.texto : Paleta.borde
                    scale: panel.colorFiltro === modelData[0] ? 1.2 : zc.containsMouse ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                    MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { panel.colorFiltro = panel.colorFiltro === modelData[0] ? "" : modelData[0]; panel.idx = 0 } }
                }
            }
            Item { width: 16 }
            Boton { icono: panel.ordenes.find(o => o[0] === panel.orden)[2]; texto: panel.ordenes.find(o => o[0] === panel.orden)[1]; implicitHeight: 32; onPulsado: panel.cambiarOrden() }
            Boton { icono: panel.vista === "panal" ? "󰕰" : "󰹹"; texto: panel.vista === "panal" ? "Panal" : "Carrusel"; implicitHeight: 32
                onPulsado: panel.siguienteVista() }
            // a new original one in your colours: applied immediately and added to the list (folder "irokai-generados")
            Boton { icono: generando.running ? "󰔟" : "󰸉"; texto: generando.running ? "Creando…" : "Generar"; implicitHeight: 32
                onPulsado: if (!generando.running) generando.running = true }
            Process { id: generando; command: [Irokai.bin, "fondo", "generar", "azar"]
                onExited: Fondos.cargar() }
        }
    }

    // ── 3D carousel ──
    PathView {
        id: carrusel
        visible: panel.vista === "carrusel"
        anchors.fill: parent; anchors.topMargin: 150; anchors.bottomMargin: 120
        // the list only for the visible view: a hidden view (visible: false) still creates its items, and every
        // open built both (~70 hexagons with images on top of the carousel: ~580 ms of CPU)
        model: visible ? panel.lista : []
        // on receiving the list the view jumps to 0: the panel's position wins (the Binding reapplies it once there are
        // items) and while "saltar" is set the view doesn't change it (it opened at 1/455 instead of your wallpaper)
        Binding on currentIndex { value: panel.idx; when: carrusel.count > 0 }
        onCurrentIndexChanged: if (visible && count && !panel.saltar) panel.idx = currentIndex
        pathItemCount: Math.min(9, panel.lista.length)
        preferredHighlightBegin: 0.5; preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: panel.saltar ? 0 : Estilo.normal
        interactive: true
        cacheItemCount: 4
        path: Path {
            startX: -panel.width * 0.1; startY: carrusel.height / 2
            PathAttribute { name: "giro"; value: 62 }
            PathAttribute { name: "escala"; value: 0.55 }
            PathAttribute { name: "z"; value: 0 }
            PathLine { x: panel.width / 2; y: carrusel.height / 2 }
            PathAttribute { name: "giro"; value: 0 }
            PathAttribute { name: "escala"; value: 1 }
            PathAttribute { name: "z"; value: 10 }
            PathLine { x: panel.width * 1.1; y: carrusel.height / 2 }
            PathAttribute { name: "giro"; value: -62 }
            PathAttribute { name: "escala"; value: 0.55 }
            PathAttribute { name: "z"; value: 0 }
        }
        delegate: Item {
            id: tarjeta
            required property var modelData
            required property int index
            readonly property bool central: PathView.isCurrentItem
            width: Math.min(640, panel.width * 0.36); height: width * 9 / 16
            // (on creation or when the card is removed the path values don't exist yet: "Unable to assign [undefined]")
            z: PathView.z ?? 0
            scale: PathView.escala ?? 1
            transform: Rotation { origin.x: tarjeta.width / 2; origin.y: tarjeta.height / 2; axis { x: 0; y: 1; z: 0 } angle: tarjeta.PathView.giro ?? 0 }
            Miniatura { anchors.fill: parent; fondo: tarjeta.modelData; nitida: tarjeta.central; radio: Estilo.radio + 4
                borde: tarjeta.central ? Paleta.neon : Paleta.alfa(Paleta.borde, 0.5); oscuro: tarjeta.central ? 0 : 0.35 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: tarjeta.central ? panel.poner() : (panel.idx = tarjeta.index) }
        }
        ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.NoButton; onPaso: (s) => panel.mover(-s) }
    }

    // ── Skew: small bar on top and a row of slanted cards ──
    Rectangle {
        visible: panel.vista === "sesgo"
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: sesgo.top; anchors.bottomMargin: 18
        width: filaS.implicitWidth + 12; height: 36; radius: Math.round(8 * Estilo.radioPeq / 12)
        color: Paleta.alfa(Paleta.fondo, 0.85); border.width: 1; border.color: Paleta.alfa(Paleta.texto, 0.08)
        component BotonS: Rectangle {
            id: bs
            property string texto: ""
            property string icono: ""
            signal pulsado()
            width: texto ? tS.implicitWidth + 16 : 26; height: 26; radius: Math.round(5 * Estilo.radioPeq / 12)
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            color: zS.containsMouse ? Paleta.alfa(Paleta.texto, 0.16) : Paleta.alfa(Paleta.texto, 0.07)
            Text { id: tS; anchors.centerIn: parent; text: bs.texto || bs.icono; font.family: bs.texto ? Estilo.fuente : Estilo.fuenteIconos
                font.pixelSize: bs.texto ? 11 : 13; color: Paleta.texto }
            MouseArea { id: zS; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bs.pulsado() }
        }
        Row {
            id: filaS
            anchors.centerIn: parent; spacing: 6
            BotonS { texto: Estilo.mayus(panel.categoria); onPulsado: panel.cambiarCategoria(1) }
            BotonS { icono: "󰕰"; onPulsado: panel.siguienteVista() }
            BotonS { icono: panel.ordenes.find(o => o[0] === panel.orden)[2]; onPulsado: panel.cambiarOrden() }
            BotonS { icono: "󰐊"; onPulsado: panel.alAzar() }
            Repeater {
                model: Fondos.colores
                Rectangle {
                    required property var modelData
                    width: 26; height: 26; radius: Math.round(5 * Estilo.radioPeq / 12); color: modelData[1]; anchors.verticalCenter: parent.verticalCenter
                    border.width: panel.colorFiltro === modelData[0] ? 2 : 0; border.color: Paleta.texto
                    scale: zcs.containsMouse ? 1.08 : 1
                    MouseArea { id: zcs; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { panel.colorFiltro = panel.colorFiltro === modelData[0] ? "" : modelData[0]; panel.idx = 0 } }
                }
            }
            BotonS { icono: generando.running ? "󰔟" : "󰸉"; onPulsado: if (!generando.running) generando.running = true }
        }
    }
    ListView {
        id: sesgo
        visible: panel.vista === "sesgo"
        readonly property int alto: Math.round(Math.min(300, panel.height * 0.3))
        readonly property int ancho: Math.round(alto * 1.75)          // the centre one
        readonly property int estrecha: Math.round(alto * 0.5)        // the rest
        readonly property real inclinacion: 0.22                      // how much it leans (width over height)
        anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 20
        width: parent.width; height: alto
        orientation: ListView.Horizontal
        spacing: Math.round(10 * Estilo.aire) - Math.round(alto * inclinacion)                  // packed: each tucks under the other's slant
        model: visible ? panel.lista : []
        Binding on currentIndex { value: panel.idx; when: sesgo.count > 0 }
        // on open it went to your wallpaper without creating the ones to its left (different widths: the list doesn't know
        // where it starts); positioning it in the centre again creates them
        onCountChanged: if (count) Qt.callLater(() => { sesgo.positionViewAtIndex(panel.idx, ListView.Center); sesgo.forceLayout() })
        onCurrentIndexChanged: if (visible && count && !panel.saltar) panel.idx = currentIndex
        preferredHighlightBegin: (width - ancho) / 2; preferredHighlightEnd: (width + ancho) / 2
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: panel.saltar ? 0 : Estilo.normal
        cacheBuffer: 400
        delegate: Item {
            id: hoja
            required property var modelData
            required property int index
            readonly property bool central: ListView.isCurrentItem
            width: central ? sesgo.ancho : sesgo.estrecha; height: sesgo.alto
            Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            readonly property real d: sesgo.alto * sesgo.inclinacion
            // the image upright, clipped to a parallelogram (top shifted right)
            Miniatura { id: imgS; anchors.fill: parent; fondo: hoja.modelData; nitida: hoja.central; radio: 0; oscuro: hoja.central ? 0 : 0.25; visible: false }
            Shape {
                id: mascara
                anchors.fill: parent; visible: false; layer.enabled: true
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "white"; strokeColor: "transparent"; joinStyle: ShapePath.RoundJoin
                    startX: hoja.d; startY: 0
                    PathLine { x: hoja.width; y: 0 }
                    PathLine { x: hoja.width - hoja.d; y: hoja.height }
                    PathLine { x: 0; y: hoja.height }
                    PathLine { x: hoja.d; y: 0 } }
            }
            MultiEffect { anchors.fill: parent; source: imgS; maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Shape {   // primary border on the selected one
                anchors.fill: parent; visible: hoja.central; preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "transparent"; strokeColor: Paleta.acento; strokeWidth: 2
                    startX: hoja.d; startY: 1
                    PathLine { x: hoja.width - 1; y: 1 }
                    PathLine { x: hoja.width - hoja.d; y: hoja.height - 1 }
                    PathLine { x: 1; y: hoja.height - 1 }
                    PathLine { x: hoja.d; y: 1 } }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: hoja.central ? panel.poner() : (panel.idx = hoja.index) }
        }
        ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.NoButton; onPaso: (s) => panel.mover(-s) }
    }

    // ── Honeycomb ──
    GridView {
        id: panal
        visible: panel.vista === "panal"
        readonly property int cols: panel.columnasPanal()
        anchors.fill: parent; anchors.topMargin: 172; anchors.bottomMargin: 110
        anchors.leftMargin: (parent.width - cols * 186 - 93) / 2; anchors.rightMargin: anchors.leftMargin
        cellWidth: 186; cellHeight: 158
        model: visible ? panel.lista : []     // (like the carousel: only the visible view, and the panel owns the position)
        Binding on currentIndex { value: panel.idx; when: panal.count > 0 }
        // on receiving the list, show your wallpaper (the honeycomb stayed at the very top with yours off screen)
        onCountChanged: if (count) Qt.callLater(() => panal.positionViewAtIndex(panel.idx, GridView.Center))
        onCurrentIndexChanged: if (visible && count && !panel.saltar) panel.idx = currentIndex
        clip: true; cacheBuffer: 160      // (one row of margin: with 400, ~90 hexagons loaded to show 45)
        highlightFollowsCurrentItem: false
        preferredHighlightBegin: height / 2 - cellHeight; preferredHighlightEnd: height / 2
        highlightRangeMode: GridView.ApplyRange
        delegate: Item {
            id: celda
            required property var modelData
            required property int index
            readonly property bool elegido: index === panel.idx
            width: 186; height: 158
            Item {
                width: 180; height: 208
                x: (Math.floor(celda.index / panal.cols) % 2) * 93
                scale: celda.elegido ? 1.12 : zh.containsMouse ? 1.05 : 1
                z: celda.elegido ? 2 : 0
                Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Hexagono { anchors.fill: parent; fondo: celda.modelData; elegido: celda.elegido }
                MouseArea { id: zh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: celda.elegido ? panel.poner() : (panel.idx = celda.index) }
            }
        }
    }

    // ── No wallpapers at all (fresh install or empty folder): what to do, in the middle ──
    Column {
        visible: !Fondos.cargando && Fondos.todos.length === 0
        anchors.centerIn: parent; spacing: Math.round(10 * Estilo.aire)
        Icono { anchors.horizontalCenter: parent.horizontalCenter; text: "󰸉"; tam: 56; color: Paleta.alfa(Paleta.texto, 0.35) }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "Aún no tienes fondos"; font.pixelSize: Math.round(22 * Estilo.escala); font.bold: true }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; color: Paleta.suave
            text: "Genera uno original con tus colores, o pon tus imágenes en la carpeta de fondos." }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(10 * Estilo.aire); topPadding: 6
            Boton { icono: generando.running ? "󰔟" : "󰸉"; texto: generando.running ? "Creando…" : "Generar uno"; activo: true
                onPulsado: if (!generando.running) generando.running = true }
            Boton { icono: "󰉋"; texto: "Abrir la carpeta"; onPulsado: { Paneles.cerrar(); Quickshell.execDetached([Irokai.bin, "fondo", "abrir"]) } }
        }
    }

    // ── Footer: name and help ──
    Column {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 50; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(10 * Estilo.aire)
            Icono { visible: panel.actual && panel.actual.f; text: "󰋑"; color: Paleta.neon; tam: 18 }
            Icono { visible: panel.actual && panel.actual.v; text: "󰕧"; color: Paleta.secundario; tam: 18 }
            Texto { text: panel.actual ? Estilo.mayus(panel.actual.n) : (Fondos.cargando ? "Cargando fondos…" : Fondos.todos.length ? "No hay fondos aquí" : ""); font.pixelSize: Math.round(20 * Estilo.escala); font.bold: true }
        }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
            text: (panel.actual ? Estilo.mayus(panel.actual.c) + "  ·  " + (panel.idx + 1) + " / " + panel.lista.length + "     " : "")
                + (panel.vista === "panal" ? "flechas moverse" : "← → moverse · ↑ ↓ categoría") + " · Tab color · Enter poner (Shift: solo aquí) · R al azar · F favorito · Supr ocultar · O orden · V vista · Esc" }
    }
}
