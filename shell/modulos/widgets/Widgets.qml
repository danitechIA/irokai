import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../compositor"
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
    contentItem.opacity: Mudanza.asomo
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    PointHandler { onActiveChanged: if (active) Paneles.cerrarMenu() }     // a click on an empty part closes the right-click menu (Paneles.menu)
    // While editing, in front of everything: behind the windows, with any app open Super+Shift+E showed nothing at all
    WlrLayershell.layer: editando ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "irokai-widgets"
    // keyboard only when you click a widget (Notes, Tasks); without this you couldn't type in them
    // (editing takes it at once on the display in use: Backspace, the arrows and the search did nothing until the first click)
    WlrLayershell.keyboardFocus: editando && monitor && Escena.focusedMonitor && Escena.focusedMonitor.name === modelData.name ? WlrKeyboardFocus.Exclusive : tocado ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property bool tocado: false      // (niri gives the keyboard to whatever appears asking for it: they ask when the mouse gets to them)
    onVisibleChanged: if (!visible) tocado = false
    HoverHandler { onHoveredChanged: if (hovered) ventana.tocado = true }
    PointHandler { onActiveChanged: if (active) ventana.tocado = true }
    readonly property var monitor: Escena.monitorFor(modelData)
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
        // the dock shows whenever there are no windows, that is, whenever the widgets do: its place is taken too
        const dk = Ajustes.a.dockVisible ? Ajustes.a.dockPosicion : "", dg = dk ? Ajustes.a.dockTam + 20 + Ajustes.a.dockMargen + 12 : 0
        if (dk) {
            borde[dk] = Math.max(borde[dk], dg)
            const dl = (Dock.ids.length + 1) * (Ajustes.a.dockTam + 8) + 40, W = modelData.width, H = modelData.height
            fijos.push(dk === "abajo" ? { x: (W - dl) / 2, y: H - dg, w: dl, h: dg } : { x: dk === "izquierda" ? 0 : W - dg, y: (H - dl) / 2, w: dg, h: dl })
        }
        // (the hidden layer measures 0: use the screen size)
        const res = modoColocar === "ordenado"
            ? Zonas.ordenar(z, cajas, modelData.width, modelData.height, { arriba: Math.max(margenArriba, borde.arriba), abajo: Math.max(margenAbajo, borde.abajo),
                                                                               izq: Math.max(margenIzq, borde.izquierda), der: Math.max(margenDer, borde.derecha), margen: Ajustes.a.widgetsMargen })
            : (z ? Zonas.colocar(z, cajas, modelData.width, modelData.height, margenArriba, margenAbajo, fijos) : [])
        console.info("widgets: " + res.length + " de " + cajas.length + " colocados (" + modoColocar + ", " + modelData.name + ")")
        if (res.length) Widgets_.colocarVarios(res, !colocarSolo)
    }
    readonly property bool soyLaEnfocada: Escena.focusedMonitor ? Escena.focusedMonitor.name === modelData.name : principal
    Connections { target: Widgets_; function onColocarPedido(p, modo) { if (p ? p === ventana.modelData.name : ventana.soyLaEnfocada) ventana.pedirZonas(modo) } }
    // a ready-made desktop brings its own layout, and its wallpaper arrives a moment after it: that change doesn't move anything
    Timer { id: recienPuesto; interval: 12000 }
    Connections { target: Widgets_; function onMuebladoPuesto() { recolocar.stop(); recienPuesto.restart() } }
    onFondoMioChanged: {
        if (recienPuesto.running) recienPuesto.stop()
        else if (Ajustes.a.widgetsColocarSolos && soyLaEnfocada) recolocar.restart()
    }
    Timer { id: recolocar; interval: 1500; onTriggered: ventana.pedirZonas(Ajustes.a.widgetsOrden, true) }
    Rectangle { anchors.fill: parent; visible: ventana.editando; color: Paleta.alfa(Paleta.negro, ventana.hayVentanas ? 0.72 : 0.35) }     // (over windows, darker: the widgets have to stand out)
    // edit mode keys: Backspace / Delete removes the selected widget, Ctrl+Z undoes, Esc finishes
    Item {
        id: teclas
        focus: ventana.editando
        Keys.onPressed: (k) => {
            if (!ventana.editando || menuAnadir.visible) return
            if ((k.key === Qt.Key_Backspace || k.key === Qt.Key_Delete) && Widgets_.elegido >= 0) { Widgets_.quitar(Widgets_.elegido); k.accepted = true }
            else if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier)) { Widgets_.deshacer(); k.accepted = true }
            else if (k.key === Qt.Key_D && (k.modifiers & Qt.ControlModifier) && Widgets_.elegido >= 0) { Widgets_.duplicar(Widgets_.elegido); k.accepted = true }
            else if (k.key === Qt.Key_Escape) { Widgets_.editando = false; k.accepted = true }
            else if (k.key === Qt.Key_Tab && ventana.mios.length) {
                const p = ventana.mios.findIndex(x => x.i === Widgets_.elegido); Widgets_.elegir(ventana.mios[(p + 1) % ventana.mios.length].i); k.accepted = true
            } else if (k.key === Qt.Key_Left || k.key === Qt.Key_Right || k.key === Qt.Key_Up || k.key === Qt.Key_Down) {
                const p = ventana.rejilla > 0 ? ventana.rejilla : (k.modifiers & Qt.ShiftModifier) ? 10 : 1
                ventana.empujar(k.key === Qt.Key_Left ? -p : k.key === Qt.Key_Right ? p : 0, k.key === Qt.Key_Up ? -p : k.key === Qt.Key_Down ? p : 0); k.accepted = true
            }
        }
    }
    // arrow keys: the selected widget, pixel by pixel (Shift: 10; with a grid, one cell)
    function empujar(dx, dy) {
        const it = ventana.inspeccionado; if (!it || it.enBorde) return
        Widgets_.probarVarios(it.modelData.i, { x: Math.max(0.02, Math.min(0.98, (it.x + dx + it.width / 2) / width)), y: Math.max(0.04, Math.min(0.98, (it.y + dy + it.height / 2) / height)), pantalla: modelData.name, fijo: true })
    }
    // guides while dragging (Shift: free)
    property real guiaX: -1
    property real guiaY: -1
    function guiar(it, libre) {
        if (libre) { guiaX = guiaY = -1; return }
        const otros = []; for (let i = 0; i < rep.count; i++) { const o = rep.itemAt(i); if (o && o !== it && !o.enBorde && o.width > 0) otros.push({ x: o.x, y: o.y, w: o.width, h: o.height }) }
        const m = Ajustes.a.widgetsMargen, g = Zonas.guiar({ x: it.x, y: it.y, w: it.width, h: it.height }, otros, width, height, { izq: margenIzq + m, der: margenDer + m, arriba: margenArriba + m, abajo: margenAbajo + m }, 7)
        it.x = g.x; it.y = g.y; guiaX = g.gx; guiaY = g.gy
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
    // Entrance ("Cómo entran los widgets"): only for the ones that are new. Saving any setting rebuilds them all, and every widget
    // faded in again because one had changed
    property var vistos: ({})
    function clave(d) { return (d.uid || d.i) + "|" + d.tipo + "|" + (d.variante || "") }
    Timer { id: apuntar; interval: 400; onTriggered: { const v = {}; for (const d of ventana.mios) v[ventana.clave(d)] = true; ventana.vistos = v } }
    onMiosChanged: { apuntar.restart(); encajar.restart() }
    // small screens: every widget a little smaller, only as much as it takes for them not to overlap (Zonas.encaje).
    // Not while editing: they'd change size under the pointer
    property real encaje: 1
    onWidthChanged: encajar.restart()
    onHeightChanged: encajar.restart()
    onEditandoChanged: encajar.restart()
    Timer { id: encajar; interval: 120; onTriggered: {
        if (ventana.editando) return
        const c = [], a = Ajustes.a
        for (let i = 0; i < rep.count; i++) { const w = rep.itemAt(i); if (w && !w.enBorde && w.anchoPropio > 10) c.push({ x: w.vivo.x, y: w.vivo.y, w: w.anchoPropio, h: w.altoPropio }) }
        ventana.encaje = Zonas.encaje(c, ventana.modelData.width, ventana.modelData.height, { izq: ventana.margenIzq, der: ventana.margenDer, arriba: ventana.margenArriba, abajo: ventana.margenAbajo },
            a.dockVisible && a.dockPosicion === "abajo" ? { largo: (Dock.ids.length + 1) * (a.dockTam + 8) + 40, grueso: a.dockTam + 20 + a.dockMargen } : null) } }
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
            function avisar() { if (w.elegido) ventana.inspeccionado = w; else if (ventana.inspeccionado === w) ventana.inspeccionado = null }
            onElegidoChanged: avisar()
            Component.onDestruction: if (ventana.inspeccionado === w) ventana.inspeccionado = null
            readonly property string borde: Cat.redondo(w.vivo) || w.vivo.tipo !== "barras" ? "libre" : (Cat.opcion(w.vivo, "borde") || "libre")
            readonly property bool enBorde: borde !== "libre"
            // edge widgets (music bars along an edge) go below the rest: a tall one covered a clock and took its clicks
            z: enBorde ? -1 : (elegido ? 2 : 0)
            readonly property real grosor: carga.item ? carga.item.implicitHeight : 10
            x: borde === "derecha" ? ventana.width - width : enBorde ? 0 : Math.max(ventana.margenIzq, Math.min(ventana.width - width - ventana.margenDer, w.vivo.x * ventana.width - width / 2))
            y: borde === "abajo" ? ventana.height - height : enBorde ? 0 : Math.max(ventana.margenArriba, Math.min(ventana.height - height - ventana.margenAbajo, w.vivo.y * ventana.height - height / 2))
            // free size: the corner handle changes it live (escalaViva) and it's saved on release
            property real escalaViva: 0
            readonly property real escala: enBorde ? 1 : escalaViva > 0 ? escalaViva : (w.vivo.escala || 1)
            readonly property real total: enBorde ? 1 : escala * ventana.encaje      // (escala is what gets saved; the fit isn't)
            readonly property real anchoPropio: carga.item ? carga.item.implicitWidth * escala : 0
            readonly property real altoPropio: carga.item ? carga.item.implicitHeight * escala : 0
            onAnchoPropioChanged: encajar.restart()
            onAltoPropioChanged: encajar.restart()
            width: borde === "izquierda" || borde === "derecha" ? grosor : enBorde ? ventana.width : carga.item ? carga.item.implicitWidth * total : 10
            height: borde === "izquierda" || borde === "derecha" ? ventana.height : enBorde ? grosor : carga.item ? carga.item.implicitHeight * total : 10
            rotation: enBorde ? 0 : (w.vivo.rotacion || 0)
            readonly property real opacidadFinal: w.vivo.opacidad !== undefined ? w.vivo.opacidad : 1
            // saving rebuilds them all: in edit mode, without the appear animation (otherwise they flickered)
            property real entra: 1
            readonly property string entrada: enBorde && ["girar", "crecer"].indexOf(Ajustes.a.widgetsEntrada) >= 0 ? "fundido" : Ajustes.a.widgetsEntrada
            opacity: opacidadFinal * Math.max(0, Math.min(1, entra * 1.4))
            Component.onCompleted: { avisar(); if (!ventana.editando && entrada !== "ninguna" && !ventana.vistos[ventana.clave(modelData)]) { entra = 0; aparecer.start() } }
            // one after another, left to right (never more than a third of a second between the first and the last)
            // (the clickable area is measured where the widget is right then: mid-way in, it stayed up to 160 px off for good)
            SequentialAnimation { id: aparecer; onStopped: mascaraLuego.restart()
                PauseAnimation { duration: w.entrada === "fundido" ? 0 : Math.round(320 * Math.max(0, Math.min(1, w.vivo.x || 0)) * Estilo.factor) }
                NumberAnimation { target: w; property: "entra"; to: 1; duration: w.entrada === "fundido" ? Estilo.lento : Math.round(Estilo.lento * 1.25)
                    easing.type: w.entrada === "crecer" ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.2 }
            }
            // "borde": from the nearest side of the screen
            readonly property real falta: 1 - entra
            readonly property real cx: (x + width / 2) / Math.max(1, ventana.width) - 0.5
            readonly property real cy: (y + height / 2) / Math.max(1, ventana.height) - 0.5
            readonly property bool porLado: Math.abs(cx) >= Math.abs(cy)
            transform: [
                Scale { origin.x: w.width / 2; origin.y: w.height / 2; xScale: w.entrada === "crecer" ? 1 - 0.3 * w.falta : 1; yScale: xScale },
                Rotation { origin.x: w.width / 2; origin.y: w.height / 2; axis { x: 0; y: 1; z: 0 } angle: w.entrada === "girar" ? 75 * w.falta : 0 },
                Translate {
                    x: w.entrada === "borde" && w.porLado ? (w.cx < 0 ? -1 : 1) * 160 * w.falta : 0
                    y: w.entrada === "subir" ? 36 * w.falta : w.entrada === "borde" && !w.porLado ? (w.cy < 0 ? -1 : 1) * 120 * w.falta : 0 }
            ]
            // without glass ("Fondo de cristal" off), a very soft veil of the palette background: their text uses the
            // palette colours and was unreadable in light mode over a dark wallpaper (or the other way round)
            // "Widget box" (Centre → Widgets): glass (each with its own card), soft veil, or no box (text
            // on the wallpaper with a shadow so it reads, like "Anillos" and others). A per-widget setting wins.
            readonly property string caja: Ajustes.a.widgetsCaja
            readonly property bool conFondo: w.vivo.fondo !== undefined ? w.vivo.fondo : w.caja === "cristal"
            // velado: there's a veil of the palette's background under it, so its text goes in the palette's colour. The ones that pick
            // their ink from the wallpaper (Fondo.tinta: clock, greeting, weather) came out black on the dark veil. Not decided with
            // "apoyo": that one asks the widget itself (conImagen), which depends on these very data
            readonly property bool medio: w.sinCaja && w.caja === "nada" && Ajustes.a.widgetsLegible === "sombra" && (Fondo.tonoMedio(w.vivo) || w.partido)
            // the big loose texts (day, date, greeting…) never have a box, but across a bright sun and a dark sky they need the veil too
            readonly property bool partido: !w.enBorde && !ventana.editando && Fondo.partido(w.vivo, w.x / Math.max(1, ventana.width), w.y / Math.max(1, ventana.height), w.width / Math.max(1, ventana.width), w.height / Math.max(1, ventana.height))
            readonly property bool suelto: w.partido && Ajustes.a.widgetsLegible === "sombra" && Cat.sueltos.indexOf(w.modelData.tipo) >= 0
            readonly property var datos: Object.assign({}, w.vivo, { fondo: w.conFondo, velado: w.suelto || (w.sinCaja && w.vivo.tipo !== "apps" && (w.caja !== "nada" || w.medio)) })
            readonly property bool sinCaja: conFondo === false && Cat.conFondo.indexOf(w.modelData.tipo) >= 0
            // no box wanted, but over a mid-tone no text colour reads: the soft veil, only there (with "Sombra"; the other two styles manage by themselves)
            // pideVelo: artwork and filled buttons came out as black slabs with black signs when darkened, so on a light wallpaper those too
            readonly property bool deDia: Ajustes.a.widgetsLegible === "sombra" && Fondo.claroEn(w.vivo) && !Paleta.claro
            readonly property bool apoyo: w.suelto || (w.medio && !(carga.item && carga.item.conImagen)) || (w.deDia && w.sinCaja && w.caja === "nada" && !!carga.item && carga.item.pideVelo === true)
            Rectangle {
                // (nothing playing: the music widget hides itself, and its veil stayed behind as an empty slab)
                visible: !!carga.item && carga.item.visible && (w.apoyo || (w.sinCaja && w.caja !== "nada"))
                readonly property real aire: w.apoyo ? 12 : 0       // (these widgets have no padding of their own: the text touched the edge)
                x: -aire; y: -aire * 0.6; width: carga.width * w.total + aire * 2; height: carga.height * w.total + aire * 1.2; radius: Estilo.radio * 1.4
                color: Paleta.alfa(Paleta.fondo, Fondo.velo(0.38))
            }
            Loader {
                id: carga
                width: w.enBorde ? w.width : item ? item.implicitWidth : 0; height: w.enBorde ? w.height : item ? item.implicitHeight : 0
                scale: w.total; transformOrigin: Item.TopLeft
                source: Cat.tipos[w.vivo.tipo] ? Cat.tipos[w.vivo.tipo].archivo : ""
                onLoaded: if (item.datos !== undefined) item.datos = Qt.binding(() => w.datos)
                // no box: a soft shadow behind the text (only recomputed when the widget changes)
                // "Outline" (no box): every Texto inside finds this on a parent and draws a dark edge around its letters
                readonly property bool letraLibre: Math.abs(w.total - 1) > 0.001
                readonly property bool contornoTexto: !w.enBorde && Ajustes.a.widgetsCaja === "nada" && (Ajustes.a.widgetsLegible === "contorno" || Ajustes.a.widgetsLegible === "fuerte")
                readonly property bool sombra: !w.enBorde && w.caja === "nada" && w.datos.fondo !== true && !w.apoyo && !(item && item.cajaPropia === true)   // (its own translucent box: the light glow showed through and washed it out)
                //  also widgets that never have a box (big clocks, poem…)
                readonly property string tinte: w.vivo.tinte || Ajustes.a.widgetsColor || "auto"   // its own colour (Inspector) wins over the global one
                readonly property color colorTinte: ({ blanco: "#ffffff", negro: "#111111", acento: Paleta.acento, secundario: Paleta.secundario, terciario: Paleta.terciario })[tinte] || tinte
                layer.enabled: Rendimiento.efectos && (sombra || (tinte !== "auto" && !w.enBorde))
                // on a light wallpaper the (light, dark-theme) text is darkened as a whole so it reads. Not the widgets with pictures
                // (conImagen: photos, covers, app icons came out black): those see to their own text
                // "Widget colour": the whole widget tinted one colour (colorization keeps light and shade)
                layer.effect: MultiEffect { readonly property string modo: Ajustes.a.widgetsLegible
                    shadowEnabled: carga.sombra
                    // soft shadow follows the wallpaper; outline and strong shadow are always dark (the palette can be "light" with white text on a grey wallpaper)
                    shadowColor: modo === "sombra" ? (Fondo.claroEn(w.vivo) ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(0, 0, 0, 0.6)) : Qt.rgba(0, 0, 0, 1)
                    shadowBlur: modo === "contorno" ? 0.3 : modo === "fuerte" ? 0.8 : 0.6; shadowScale: 1
                    saturation: modo === "sombra" ? 0 : 0.35
                    shadowVerticalOffset: modo === "contorno" ? 0 : modo === "fuerte" ? 2 : 1; shadowHorizontalOffset: 0; blurMax: modo === "fuerte" ? 32 : 8
                    shadowOpacity: 1
                    colorization: carga.tinte !== "auto" && !w.enBorde ? Ajustes.a.widgetsColorFuerza : 0; colorizationColor: carga.colorTinte
                    readonly property bool oscurecer: w.deDia && !w.apoyo && !(carga.item && carga.item.conImagen)
                    // (contrast goes down first: just lowering the brightness left the main text a paler grey than the muted one)
                    brightness: oscurecer ? -0.52 : 0; contrast: oscurecer ? -0.55 : 0 }
            }
            // music, bars and lyrics hide with nothing playing: while editing, say what that empty frame is
            Column { visible: ventana.editando && carga.item !== null && !carga.item.visible; anchors.centerIn: parent; spacing: 4
                Icono { anchors.horizontalCenter: parent.horizontalCenter; text: Cat.icono(w.modelData.tipo); tam: 24; color: Paleta.suave }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.t(Cat.nombre(w.modelData.tipo)); color: Paleta.suave } }
            Chaflan { anchors.fill: parent; anchors.margins: -8; visible: ventana.editando; relleno: "transparent"; borde: arrastre.drag.active || w.elegido ? Paleta.neon2 : Paleta.neon }
            MouseArea {
                id: arrastre; anchors.fill: parent; anchors.margins: -8; enabled: ventana.editando; cursorShape: Qt.SizeAllCursor
                drag.target: w.enBorde ? null : w; drag.smoothed: false
                onPressed: { movido = false; Widgets_.elegir(w.modelData.i); teclas.forceActiveFocus() }     // click: opens its live editor
                // (only if it really moved: a click to select it counted as placing it by hand and rebuilt them all)
                property bool movido: false
                onPositionChanged: (m) => { if (drag.active) { movido = true; ventana.guiar(w, m.modifiers & Qt.ShiftModifier) } }
                onReleased: {
                    const gx = ventana.guiaX >= 0, gy = ventana.guiaY >= 0; ventana.guiaX = ventana.guiaY = -1
                    if (movido) Widgets_.mover(w.modelData.i, ((gx ? w.x : ventana.encajar(w.x)) + w.width / 2) / ventana.width, ((gy ? w.y : ventana.encajar(w.y)) + w.height / 2) / ventana.height, ventana.modelData.name)
                }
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
            Rectangle { anchors.fill: botonera; anchors.margins: -5; visible: botonera.visible; radius: Estilo.radioPeq + 5; color: Paleta.alfa(Paleta.fondo, 0.92); border.width: 1; border.color: Paleta.brilloBorde }
            Row {
                id: botonera
                // long widgets (music bars along an edge) keep it in their middle: at the right end it covered the widgets in that corner
                readonly property bool largo: w.width > ventana.width * 0.4
                // only the selected one's once there's one, and always inside the screen: above, below or, if it's as tall as the
                // screen, inside (bars along the top or the sides had theirs off the screen)
                visible: ventana.editando && (Widgets_.elegido < 0 || w.elegido); spacing: 4
                x: Math.max(6 - w.x, Math.min(ventana.width - 6 - w.x - width, largo ? (w.width - width) / 2 : w.width - width))
                y: w.y > height + 18 ? -height - 12 : w.y + w.height + height + 24 < ventana.height ? w.height + 12 : 60
                Boton { visible: Cat.variantes(w.modelData.tipo).length > 1; icono: "󰏘"; texto: Idioma.t("Estilo"); implicitHeight: 26
                    onPulsado: { const vs = Cat.variantes(w.modelData.tipo); const i = vs.findIndex(v => v[0] === (w.modelData.variante || vs[0][0]))
                        Widgets_.cambiar(w.modelData.i, "variante", vs[(i + 1) % vs.length][0]) } }
                Boton { visible: w.modelData.tipo === "imagen"; icono: "󰋩"; texto: Idioma.t("Imagen"); implicitHeight: 26; onPulsado: Paneles.abrir("imagenes", String(w.modelData.i)) }
                Boton { icono: "󰍴"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.cambiar(w.modelData.i, "escala", Math.max(0.5, Math.round((w.escala - 0.1) * 10) / 10)) }
                Boton { icono: "󰐕"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.cambiar(w.modelData.i, "escala", Math.min(2.5, Math.round((w.escala + 0.1) * 10) / 10)) }
                Boton { icono: "󰒓"; implicitHeight: 26; implicitWidth: 30; onPulsado: Widgets_.elegir(Widgets_.elegido === w.modelData.i ? -1 : w.modelData.i) }
                Boton { icono: "󰅖"; texto: Idioma.t("Quitar"); implicitHeight: 26; onPulsado: Widgets_.quitar(w.modelData.i) }
            }
        }
    }
    Rectangle { visible: ventana.guiaX >= 0; x: Math.round(ventana.guiaX); width: 1; height: parent.height; color: Paleta.neon2 }
    Rectangle { visible: ventana.guiaY >= 0; y: Math.round(ventana.guiaY); height: 1; width: parent.width; color: Paleta.neon2 }
    // Edit bar (on its own strip of glass: straight on the wallpaper, neither the text nor the buttons read over a light one)
    Rectangle {
        visible: ventana.editando && Escena.focusedMonitor && Escena.focusedMonitor.name === ventana.modelData.name
        z: 5; anchors.horizontalCenter: parent.horizontalCenter; y: 84; width: edicion.width + 26; height: edicion.height + 12; radius: Estilo.radioPeq + 6
        color: Paleta.alfa(Paleta.fondo, 0.94); border.width: 1; border.color: Paleta.brilloBorde
        Row {
            id: edicion; x: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Texto { text: Idioma.t("Arrastra para mover · flechas para afinar · Ctrl+D duplica · Supr quita · Ctrl+Z deshace"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; anchors.verticalCenter: parent.verticalCenter; rightPadding: 8 }
            Boton { icono: "󰐕"; texto: Idioma.t("Añadir…"); onPulsado: menuAnadir.visible = !menuAnadir.visible }
            Boton { icono: "󰕰"; texto: Idioma.t("Ordenar"); onPulsado: ventana.pedirZonas("ordenado") }
            Boton { icono: "󰄬"; texto: Idioma.t("Hecho"); activo: true; onPulsado: Widgets_.editando = false }
        }
    }
    // Catalogue to add from (edit mode): search, groups, cards with icon + name + one line (text never overflows)
    Rectangle {
        id: menuAnadir
        visible: false
        onVisibleChanged: { if (!ventana.editando) visible = false; buscar.text = ""; if (visible) buscar.forceActiveFocus(); else teclas.forceActiveFocus() }      // (or Backspace and the arrows went nowhere)
        z: 5; anchors.horizontalCenter: parent.horizontalCenter; y: 140
        readonly property int col: Math.max(1, Math.min(3, Math.floor((ventana.width - 60) / 244)))      // (vertical screens: three didn't fit)
        Connections { target: Widgets_; function onPedirMenuChanged() { if (Escena.focusedMonitor && Escena.focusedMonitor.name === ventana.modelData.name) Qt.callLater(() => menuAnadir.visible = true) } }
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
                    Texto { text: Idioma.t("Añadir un widget"); font.pixelSize: 16; font.weight: 600; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle {
                        anchors { right: cerrar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        width: Math.min(240, parent.width - 210); height: 32; radius: height / 2; color: Paleta.capa
                        border.width: buscar.activeFocus ? 1 : 0; border.color: Paleta.acento
                        Icono { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; tam: 15; color: Paleta.suave }
                        TextInput {
                            id: buscar; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 32; rightMargin: 12 }
                            color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: 13; clip: true; selectByMouse: true
                            Keys.onEscapePressed: menuAnadir.visible = false
                            Keys.onReturnPressed: { const g = Cat.agrupados(text, Idioma.t); if (g.length) { Widgets_.anadir(g[0][1][0], ventana.modelData.name); menuAnadir.visible = false } }
                            Texto { visible: !parent.text; text: Idioma.t("Buscar…"); color: Paleta.suave; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                    Boton { id: cerrar; icono: "󰅖"; implicitWidth: 32; implicitHeight: 32; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        onPulsado: menuAnadir.visible = false }
                }
                Texto { visible: grupos.count === 0; text: Idioma.t("Nada coincide con «") + buscar.text + "»"; color: Paleta.suave; topPadding: 8; bottomPadding: 8 }
                Repeater {
                    id: grupos
                    model: menuAnadir.visible ? Cat.agrupados(buscar.text, Idioma.t) : []
                    Column {
                        required property var modelData
                        width: cuerpo.width; spacing: 6
                        Texto { text: Idioma.t(modelData[0]).toUpperCase(); font.pixelSize: 11; font.weight: 600; font.letterSpacing: 1; color: Paleta.suave; topPadding: 4 }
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
                                        Texto { width: parent.width; text: Idioma.t(Cat.nombre(tarjeta.modelData)); font.pixelSize: 13; font.weight: 600; elide: Text.ElideRight }
                                        Texto { width: parent.width; text: Idioma.t(Cat.descripcion(tarjeta.modelData)); font.pixelSize: 11; color: Paleta.suave; elide: Text.ElideRight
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
    // Only while editing: hidden, it still rebuilt its fourteen colour samples on every frame of a colour change (2,000 texts per
    // wallpaper, measured with qmlprofiler), right during the wallpaper transition.
    property var inspeccionado: null
    Loader {
        id: cargaInspector
        readonly property var suya: ventana      // (inside, "ventana" is the inspector's own property)
        z: 100
        active: ventana.inspeccionado !== null && ventana.editando && Widgets_.elegido >= 0
        sourceComponent: Inspector { ventana: cargaInspector.suya; item: cargaInspector.suya.inspeccionado }
    }
}
