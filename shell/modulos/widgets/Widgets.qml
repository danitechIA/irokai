import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat
import "../barra/Piezas.js" as Piezas
import "Zonas.js" as Zonas

// Desktop widgets for one display. Hidden while windows are visible (saves GPU), except "siempre".
// Edit mode (Super+Shift+E): drag them with the mouse; positions are saved as fractions of the screen.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "irokai-widgets"
    // keyboard only when you click a widget (Notes, Tasks); without this you couldn't type in them
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool hayVentanas: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    readonly property bool editando: Widgets_.editando
    // Shown only after ~1.2 s without windows, so flicking past an empty workspace doesn't wake them (GPU spikes)
    readonly property bool quiere: !Ajustes.a.widgetsOcultos && !Pantalla.presentando && (editando || Ajustes.a.widgetsSiempre || !hayVentanas) && !Rendimiento.pantallaCompleta
    property bool mostrar: quiere
    onQuiereChanged: { if (!quiere) { espera.stop(); mostrar = false } else if (editando) mostrar = true; else espera.restart() }
    Timer { id: espera; interval: 1200; onTriggered: ventana.mostrar = ventana.quiere }
    visible: mostrar
    // clicks only land where there are widgets (in edit mode, the whole screen)
    // one region per widget, however many there are (only the first 4 used to receive clicks)
    mask: Region { item: ventana.editando ? lleno : null; regions: ventana.regiones }
    property list<Region> regiones
    Component { id: regionC; Region {} }
    function rehacerMascara() {
        const viejas = []; for (let i = 0; i < regiones.length; i++) viejas.push(regiones[i])
        const nuevas = []; for (let i = 0; i < rep.count; i++) if (rep.itemAt(i)) nuevas.push(regionC.createObject(ventana, { item: rep.itemAt(i) }))
        regiones = nuevas
        for (const r of viejas) r.destroy()
    }
    Timer { id: mascaraLuego; interval: 50; onTriggered: ventana.rehacerMascara() }
    Item { id: lleno; anchors.fill: parent }

    // room for the bar (on its side, unless it auto-hides) so no widget ends up underneath
    readonly property bool barraAbajo: Ajustes.a.barraPosicion === "abajo"
    readonly property bool barraLado: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    readonly property int margenIzq: Ajustes.a.barraPosicion === "izquierda" ? hueco : 12
    readonly property int margenDer: Ajustes.a.barraPosicion === "derecha" ? hueco : 12
    readonly property int hueco: Ajustes.a.barraAutoOcultar ? 12 : Ajustes.a.barraAlto + (Piezas.flota(Piezas.cara(Ajustes.a)) ? 30 : 16)
    readonly property bool dos: Ajustes.a.barra2Activa
    readonly property int margenArriba: barraLado || (barraAbajo && !dos) ? 12 : hueco
    readonly property int margenAbajo: !barraLado && (barraAbajo || dos) ? hueco : 12
    // widgets for a display that isn't connected (the laptop away from home) show on the main one until it's back,
    // instead of on none. Their setting doesn't change unless you move them.
    readonly property var conectadas: Quickshell.screens.map(s => s.name)
    readonly property bool principal: Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name
    readonly property var mios: Widgets_.lista.map((w, i) => Object.assign({ i: i }, w))
        .filter(w => !w.pantalla || w.pantalla === modelData.name || (principal && conectadas.indexOf(w.pantalla) < 0))
    // ── Place in quiet areas of the wallpaper (button in edit mode, IPC "widgets colocar", or automatically on wallpaper change with
    // "Recolocar al cambiar de fondo"): share/zonas_fondo.py measures the wallpaper's detail and Zonas.js picks the gaps
    readonly property string fondoMio: Fondo.de(modelData.name)
    // mode: "tranquilas" (free gaps where the wallpaper is plain) or "ordenado" (symmetric: corners and columns with
    // equal margins, picking the template that covers the least of the wallpaper)
    property bool colocarAlLlegar: false
    property string modoColocar: "tranquilas"
    property bool colocarSolo: false     // automatic (wallpaper change): widgets moved by hand ("fijo") stay put
    function pedirZonas(modo, solo) {
        colocarSolo = !!solo; modoColocar = modo || "tranquilas"; console.info("widgets: colocar (" + modoColocar + ")")
        // ordered (symmetric) ignores the wallpaper: no need to measure it
        if (!fondoMio || modoColocar === "ordenado") { colocarCon(null); return }
        colocarAlLlegar = true; zonasP.command = ["python3", Irokai.share + "/zonas_fondo.py", fondoMio]; zonasP.running = true
    }
    Process { id: zonasP
        stdout: StdioCollector { onStreamFinished: { let z = null; try { z = JSON.parse(text) } catch (e) {}
            if (ventana.colocarAlLlegar) { ventana.colocarAlLlegar = false; ventana.colocarCon(z) } } } }
    function colocarCon(z) {
        const cajas = [], fijos = [], borde = { arriba: 0, abajo: 0, izquierda: 0, derecha: 0 }
        for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (!it) continue
            // bars attached to an edge aren't placed, but they take that edge: the others keep clear
            if (it.enBorde) borde[it.borde] = Math.max(borde[it.borde], it.borde === "izquierda" || it.borde === "derecha" ? it.width : it.height)
            else if (it.width > 0 && colocarSolo && it.modelData.fijo) fijos.push({ x: it.x, y: it.y, w: it.width, h: it.height })
            else if (it.width > 0) cajas.push({ i: it.modelData.i, w: it.width, h: it.height }) }
        if (!cajas.length) return
        // (the hidden layer measures 0: use the screen size)
        const res = modoColocar === "ordenado"
            ? Zonas.ordenar(z, cajas, modelData.width, modelData.height, { arriba: Math.max(margenArriba, borde.arriba), abajo: Math.max(margenAbajo, borde.abajo),
                                                                               izq: Math.max(margenIzq, borde.izquierda), der: Math.max(margenDer, borde.derecha), margen: Ajustes.a.widgetsMargen })
            : (z ? Zonas.colocar(z, cajas, modelData.width, modelData.height, margenArriba, margenAbajo, fijos) : [])
        console.info("widgets: " + res.length + " de " + cajas.length + " colocados (" + modoColocar + ", " + modelData.name + ")")
        if (res.length) Widgets_.colocarVarios(res, !colocarSolo)
    }
    readonly property bool soyLaEnfocada: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === modelData.name : principal
    Connections { target: Widgets_; function onColocarPedido(p, modo) { if (p ? p === ventana.modelData.name : ventana.soyLaEnfocada) ventana.pedirZonas(modo) } }
    onFondoMioChanged: if (Ajustes.a.widgetsColocarSolos && soyLaEnfocada) recolocar.restart()
    Timer { id: recolocar; interval: 1500; onTriggered: ventana.pedirZonas(Ajustes.a.widgetsOrden, true) }
    Rectangle { anchors.fill: parent; visible: ventana.editando; color: Paleta.alfa(Paleta.negro, 0.35) }
    // edit mode keys: Backspace / Delete removes the selected widget, Esc finishes
    Item {
        id: teclas
        focus: ventana.editando
        Keys.onPressed: (k) => {
            if (!ventana.editando || menuAnadir.visible) return
            if ((k.key === Qt.Key_Backspace || k.key === Qt.Key_Delete) && Widgets_.elegido >= 0) { Widgets_.quitar(Widgets_.elegido); k.accepted = true }
            else if (k.key === Qt.Key_Escape) { Widgets_.editando = false; k.accepted = true }
        }
    }
    // Grid (in edit mode, if enabled): widgets snap when dropped
    readonly property int rejilla: Ajustes.a.widgetsRejilla
    function encajar(v) { return rejilla > 0 ? Math.round(v / rejilla) * rejilla : v }
    Canvas {
        id: lienzoRejilla
        anchors.fill: parent; visible: ventana.editando && ventana.rejilla > 0
        onVisibleChanged: if (visible) requestPaint()
        // (with the id: a bare "requestPaint" inside Connections gave a ReferenceError and the grid never redrew)
        Connections { target: ventana; function onRejillaChanged() { if (ventana.editando) lienzoRejilla.requestPaint() } }
        onPaint: {
            const c = getContext("2d"); c.reset(); if (ventana.rejilla <= 0) return
            c.strokeStyle = Paleta.velo(0.07); c.lineWidth = 1; c.beginPath()
            for (let x = 0.5; x < width; x += ventana.rejilla) { c.moveTo(x, 0); c.lineTo(x, height) }
            for (let y = 0.5; y < height; y += ventana.rejilla) { c.moveTo(0, y); c.lineTo(width, y) }
            c.stroke()
        }
    }
    Repeater {
        id: rep
        model: ventana.mios
        onItemAdded: mascaraLuego.restart()
        onItemRemoved: mascaraLuego.restart()
        Item {
            id: w
            required property var modelData
            // Attached to an edge (music bars): along that whole edge; otherwise free and always inside the screen
            // what's drawn: the live editor's draft if it's this one, or the saved data
            readonly property var vivo: Widgets_.borrador && Widgets_.borrador.i === modelData.i ? Widgets_.borrador.datos : modelData
            readonly property bool elegido: ventana.editando && Widgets_.elegido === modelData.i
            // the editor follows the selected delegate (saving rebuilds them and the new one takes over)
            function avisar() { if (w.elegido) inspector.item = w; else if (inspector.item === w) inspector.item = null }
            onElegidoChanged: avisar()
            Component.onDestruction: if (inspector.item === w) inspector.item = null
            readonly property string borde: Cat.redondo(w.vivo) || w.vivo.tipo !== "barras" ? "libre" : (Cat.opcion(w.vivo, "borde") || "libre")
            readonly property bool enBorde: borde !== "libre"
            // edge widgets (music bars along an edge) go below the rest: a tall one covered a clock and took its clicks
            z: enBorde ? -1 : (elegido ? 2 : 0)
            readonly property real grosor: carga.item ? carga.item.implicitHeight : 10
            x: borde === "derecha" ? ventana.width - width : enBorde ? 0 : Math.max(ventana.margenIzq, Math.min(ventana.width - width - ventana.margenDer, modelData.x * ventana.width - width / 2))
            y: borde === "abajo" ? ventana.height - height : enBorde ? 0 : Math.max(ventana.margenArriba, Math.min(ventana.height - height - ventana.margenAbajo, modelData.y * ventana.height - height / 2))
            // free size: the corner handle changes it live (escalaViva) and it's saved on release
            property real escalaViva: 0
            readonly property real escala: enBorde ? 1 : escalaViva > 0 ? escalaViva : (w.vivo.escala || 1)
            width: borde === "izquierda" || borde === "derecha" ? grosor : enBorde ? ventana.width : carga.item ? carga.item.implicitWidth * escala : 10
            height: borde === "izquierda" || borde === "derecha" ? ventana.height : enBorde ? grosor : carga.item ? carga.item.implicitHeight * escala : 10
            rotation: enBorde ? 0 : (w.vivo.rotacion || 0)
            readonly property real opacidadFinal: w.vivo.opacidad !== undefined ? w.vivo.opacidad : 1
            opacity: 0
            // saving rebuilds them all: in edit mode, without the appear animation (otherwise they flickered)
            Component.onCompleted: { avisar(); if (ventana.editando) opacity = Qt.binding(() => w.opacidadFinal); else aparecer.start() }
            NumberAnimation { id: aparecer; target: w; property: "opacity"; to: w.opacidadFinal; duration: Estilo.lento
                onFinished: w.opacity = Qt.binding(() => w.opacidadFinal) }
            // without glass ("Fondo de cristal" off), a very soft veil of the palette background: their text uses the
            // palette colours and was unreadable in light mode over a dark wallpaper (or the other way round)
            // "Widget box" (Centre → Widgets): glass (each with its own card), soft veil, or no box (text
            // on the wallpaper with a shadow so it reads, like "Anillos" and others). A per-widget setting wins.
            readonly property string caja: Ajustes.a.widgetsCaja
            readonly property var datos: w.vivo.fondo !== undefined ? w.vivo : Object.assign({}, w.vivo, { fondo: w.caja === "cristal" })
            readonly property bool sinCaja: datos.fondo === false && Cat.conFondo.indexOf(w.modelData.tipo) >= 0
            Rectangle {
                visible: w.sinCaja && w.caja !== "nada"
                width: carga.width * w.escala; height: carga.height * w.escala; radius: Estilo.radio * 1.4
                color: Paleta.alfa(Paleta.fondo, 0.38)
            }
            Loader {
                id: carga
                width: w.enBorde ? w.width : item ? item.implicitWidth : 0; height: w.enBorde ? w.height : item ? item.implicitHeight : 0
                scale: w.escala; transformOrigin: Item.TopLeft
                source: Cat.tipos[w.vivo.tipo] ? Cat.tipos[w.vivo.tipo].archivo : ""
                onLoaded: if (item.datos !== undefined) item.datos = Qt.binding(() => w.datos)
                // no box: a soft shadow behind the text (only recomputed when the widget changes)
                // "Outline" (no box): every Texto inside finds this on a parent and draws a dark edge around its letters
                readonly property bool contornoTexto: !w.enBorde && Ajustes.a.widgetsCaja === "nada" && (Ajustes.a.widgetsLegible === "contorno" || Ajustes.a.widgetsLegible === "fuerte")
                readonly property bool sombra: !w.enBorde && w.caja === "nada" && w.datos.fondo !== true   // also widgets that never have a box (big clocks, poem…)
                readonly property string tinte: w.vivo.tinte || Ajustes.a.widgetsColor || "auto"   // its own colour (Inspector) wins over the global one
                readonly property color colorTinte: ({ blanco: "#ffffff", negro: "#111111", acento: Paleta.acento, secundario: Paleta.secundario, terciario: Paleta.terciario })[tinte] || tinte
                layer.enabled: Rendimiento.efectos && (sombra || (tinte !== "auto" && !w.enBorde))
                // on a light wallpaper the (light, dark-theme) text is darkened as a whole so it reads
                // "Widget colour": the whole widget tinted one colour (colorization keeps light and shade)
                layer.effect: MultiEffect { readonly property string modo: Ajustes.a.widgetsLegible
                    shadowEnabled: carga.sombra
                    // soft shadow follows the wallpaper; outline and strong shadow are always dark (the palette can be "light" with white text on a grey wallpaper)
                    shadowColor: modo === "sombra" ? (Fondo.claroDetras ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(0, 0, 0, 0.6)) : Qt.rgba(0, 0, 0, 1)
                    shadowBlur: modo === "contorno" ? 0.3 : modo === "fuerte" ? 0.8 : 0.6; shadowScale: 1
                    saturation: modo === "sombra" ? 0 : 0.35
                    shadowVerticalOffset: modo === "contorno" ? 0 : modo === "fuerte" ? 2 : 1; shadowHorizontalOffset: 0; blurMax: modo === "fuerte" ? 32 : 8
                    shadowOpacity: 1
                    colorization: carga.tinte !== "auto" && !w.enBorde ? Ajustes.a.widgetsColorFuerza : 0; colorizationColor: carga.colorTinte
                    readonly property bool oscurecer: modo === "sombra" && Fondo.claroDetras && !Paleta.claro
                    brightness: oscurecer ? -0.72 : 0; contrast: oscurecer ? 0.25 : 0 }
            }
            Chaflan { anchors.fill: parent; anchors.margins: -8; visible: ventana.editando; relleno: "transparent"; borde: arrastre.drag.active || w.elegido ? Paleta.neon2 : Paleta.neon }
            MouseArea {
                id: arrastre; anchors.fill: parent; anchors.margins: -8; enabled: ventana.editando; cursorShape: Qt.SizeAllCursor
                drag.target: w.enBorde ? null : w
                onPressed: { Widgets_.elegir(w.modelData.i); teclas.forceActiveFocus() }     // click: opens its live editor
                onReleased: if (!w.enBorde) Widgets_.mover(w.modelData.i, (ventana.encajar(w.x) + w.width / 2) / ventana.width, (ventana.encajar(w.y) + w.height / 2) / ventana.height, ventana.modelData.name)
            }
            // Resize handle (bottom right): drag to grow or shrink, from 0.5× to 2.5×
            Rectangle {
                visible: ventana.editando && !w.enBorde
                width: 24; height: 24; radius: 12; x: parent.width - 8; y: parent.height - 8
                color: tirador.pressed ? Paleta.neon2 : Paleta.neon; border.width: 2; border.color: Paleta.alfa(Paleta.negro, 0.5)
                Texto { anchors.centerIn: parent; text: "󰁌"; font.pixelSize: 14; color: Paleta.negro }
                MouseArea {
                    id: tirador; anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.SizeFDiagCursor
                    property real x0; property real e0; property real ancho0
                    onPressed: (m) => { const p = mapToItem(lleno, m.x, m.y); x0 = p.x; e0 = w.escala; ancho0 = Math.max(20, w.width) }
                    onPositionChanged: (m) => { if (!pressed) return
                        const p = mapToItem(lleno, m.x, m.y)
                        w.escalaViva = Math.max(0.5, Math.min(2.5, Math.round(e0 * (ancho0 + p.x - x0) / ancho0 * 20) / 20)) }
                    onReleased: { if (w.escalaViva > 0) Widgets_.cambiar(w.modelData.i, "escala", w.escalaViva); w.escalaViva = 0 }
                }
            }
            // In edit mode: style (if it has several), size and remove
            Row {
                // long widgets (music bars along an edge) keep it in their middle: at the right end it covered the widgets in that corner
                readonly property bool largo: w.width > ventana.width * 0.4
                visible: ventana.editando; anchors.right: largo ? undefined : parent.right; anchors.horizontalCenter: largo ? parent.horizontalCenter : undefined
                anchors.bottom: parent.top; anchors.bottomMargin: 12; spacing: 4
                Boton { visible: Cat.variantes(w.modelData.tipo).length > 1; icono: "󰏘"; texto: "Estilo"; implicitHeight: 26
                    onPulsado: { const vs = Cat.variantes(w.modelData.tipo); const i = vs.findIndex(v => v[0] === (w.modelData.variante || vs[0][0]))
                        Widgets_.cambiar(w.modelData.i, "variante", vs[(i + 1) % vs.length][0]) } }
                Boton { visible: w.modelData.tipo === "imagen"; icono: "󰋩"; texto: "Imagen"; implicitHeight: 26; onPulsado: Paneles.abrir("imagenes", String(w.modelData.i)) }
                Boton { icono: "󰍴"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.cambiar(w.modelData.i, "escala", Math.max(0.5, Math.round((w.escala - 0.1) * 10) / 10)) }
                Boton { icono: "󰐕"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.cambiar(w.modelData.i, "escala", Math.min(2.5, Math.round((w.escala + 0.1) * 10) / 10)) }
                Boton { icono: "󰒓"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.elegir(Widgets_.elegido === w.modelData.i ? -1 : w.modelData.i) }
                Boton { icono: "󰅖"; texto: "Quitar"; implicitHeight: 26; onPulsado: Widgets_.quitar(w.modelData.i) }
            }
        }
    }
    // Edit bar
    Row {
        visible: ventana.editando && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === ventana.modelData.name
        anchors.horizontalCenter: parent.horizontalCenter; y: 90; spacing: 8
        Texto { text: "Arrastra los widgets para moverlos"; color: Paleta.neon; anchors.verticalCenter: parent.verticalCenter }
        Boton { icono: "󰐕"; texto: "Añadir…"; onPulsado: menuAnadir.visible = !menuAnadir.visible }
        Boton { icono: "󰕰"; texto: "Ordenar"; onPulsado: ventana.pedirZonas("ordenado") }
        Boton { icono: "󰄬"; texto: "Hecho"; activo: true; onPulsado: Widgets_.editando = false }
    }
    // Catalogue to add from (edit mode): search, groups, cards with icon + name + one line (text never overflows)
    Rectangle {
        id: menuAnadir
        visible: false
        onVisibleChanged: { if (!ventana.editando) visible = false; buscar.text = ""; if (visible) buscar.forceActiveFocus() }
        anchors.horizontalCenter: parent.horizontalCenter; y: 140
        readonly property int col: 3
        Connections { target: Widgets_; function onPedirMenuChanged() { if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === ventana.modelData.name) Qt.callLater(() => menuAnadir.visible = true) } }
        readonly property int anchoT: 236
        width: col * anchoT + (col - 1) * 8 + 32
        height: Math.min(ventana.height - y - 40, cuerpo.implicitHeight + 32)
        radius: Estilo.radio * 1.2; clip: true
        color: Paleta.alfa(Paleta.fondo, 0.95); border.width: 1; border.color: Paleta.brilloBorde
        MouseArea { anchors.fill: parent }   // clicks on the empty parts don't reach the desktop below
        Flickable {
            anchors.fill: parent; anchors.margins: 16; contentHeight: cuerpo.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: cuerpo; width: parent.width; spacing: 10
                Item {
                    width: parent.width; height: 34
                    Texto { text: "Añadir un widget"; font.pixelSize: 16; font.weight: 600; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle {
                        anchors { right: cerrar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        width: 240; height: 32; radius: height / 2; color: Paleta.capa
                        border.width: buscar.activeFocus ? 1 : 0; border.color: Paleta.acento
                        Icono { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; tam: 15; color: Paleta.suave }
                        TextInput {
                            id: buscar; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 32; rightMargin: 12 }
                            color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: 13; clip: true; selectByMouse: true
                            Keys.onEscapePressed: menuAnadir.visible = false
                            Keys.onReturnPressed: { const g = Cat.agrupados(text); if (g.length) { Widgets_.anadir(g[0][1][0], ventana.modelData.name); menuAnadir.visible = false } }
                            Texto { visible: !parent.text; text: "Buscar…"; color: Paleta.suave; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                    Boton { id: cerrar; icono: "󰅖"; implicitWidth: 32; implicitHeight: 32; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        onPulsado: menuAnadir.visible = false }
                }
                Texto { visible: grupos.count === 0; text: "Nada coincide con «" + buscar.text + "»"; color: Paleta.suave; topPadding: 8; bottomPadding: 8 }
                Repeater {
                    id: grupos
                    model: menuAnadir.visible ? Cat.agrupados(buscar.text) : []
                    Column {
                        required property var modelData
                        width: cuerpo.width; spacing: 6
                        Texto { text: modelData[0].toUpperCase(); font.pixelSize: 11; font.weight: 600; font.letterSpacing: 1; color: Paleta.suave; topPadding: 4 }
                        Grid {
                            columns: menuAnadir.col; spacing: 8
                            Repeater {
                                model: modelData[1]
                                Rectangle {
                                    id: tarjeta
                                    required property string modelData
                                    width: menuAnadir.anchoT; height: 58; radius: Estilo.radioPeq
                                    color: zona.containsMouse ? Paleta.capaAlta : Paleta.capa
                                    border.width: zona.containsMouse ? 1 : 0; border.color: Paleta.alfa(Paleta.acento, 0.6)
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Rectangle {
                                        id: chip; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; radius: 10
                                        color: Paleta.acentoCaja
                                        Icono { anchors.centerIn: parent; text: Cat.icono(tarjeta.modelData); tam: 18; color: Paleta.sobreAcentoCaja }
                                    }
                                    Column {
                                        anchors { left: chip.right; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                        spacing: 2
                                        Texto { width: parent.width; text: Cat.nombre(tarjeta.modelData); font.pixelSize: 13; font.weight: 600; elide: Text.ElideRight }
                                        Texto { width: parent.width; text: Cat.descripcion(tarjeta.modelData); font.pixelSize: 11; color: Paleta.suave; elide: Text.ElideRight
                                            visible: text !== "" }
                                    }
                                    MouseArea {
                                        id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Widgets_.anadir(tarjeta.modelData, ventana.modelData.name); menuAnadir.visible = false }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    // Live editor for the selected widget (on the display where it is)
    Inspector {
        id: inspector
        ventana: ventana
        visible: item !== null && ventana.editando && Widgets_.elegido >= 0
    }
}
