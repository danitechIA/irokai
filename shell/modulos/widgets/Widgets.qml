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

// Widgets del escritorio de una pantalla. Se esconden si hay ventanas a la vista (ahorra GPU), salvo «siempre».
// Modo edición (Super+Shift+E): se arrastran con el ratón; la posición se guarda en fracción de la pantalla.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "irokai-widgets"
    // el teclado solo si haces clic en un widget (Notas, Tareas): sin esto no se podía escribir en ellos
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool hayVentanas: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    readonly property bool editando: Widgets_.editando
    // A la vista solo tras ~1,2 s sin ventanas: al pasar rápido por un escritorio vacío no se encienden (picos de GPU)
    readonly property bool quiere: !Ajustes.a.widgetsOcultos && !Pantalla.presentando && (editando || Ajustes.a.widgetsSiempre || !hayVentanas) && !Rendimiento.pantallaCompleta
    property bool mostrar: quiere
    onQuiereChanged: { if (!quiere) { espera.stop(); mostrar = false } else if (editando) mostrar = true; else espera.restart() }
    Timer { id: espera; interval: 1200; onTriggered: ventana.mostrar = ventana.quiere }
    visible: mostrar
    // solo se reciben clics donde hay widgets (en edición, en toda la pantalla)
    // una región por widget, sean cuantos sean (antes solo los 4 primeros recibían clics)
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

    // hueco para la barra (en su lado, salvo si se oculta sola), para que ningún widget quede debajo
    readonly property bool barraAbajo: Ajustes.a.barraPosicion === "abajo"
    readonly property bool barraLado: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    readonly property int margenIzq: Ajustes.a.barraPosicion === "izquierda" ? hueco : 12
    readonly property int margenDer: Ajustes.a.barraPosicion === "derecha" ? hueco : 12
    readonly property int hueco: Ajustes.a.barraAutoOcultar ? 12 : Ajustes.a.barraAlto + (Piezas.flota(Piezas.cara(Ajustes.a)) ? 30 : 16)
    readonly property bool dos: Ajustes.a.barra2Activa
    readonly property int margenArriba: barraLado || (barraAbajo && !dos) ? 12 : hueco
    readonly property int margenAbajo: !barraLado && (barraAbajo || dos) ? hueco : 12
    // los de una pantalla que no está conectada (el portátil fuera de casa) salen en la principal hasta que vuelva;
    // antes no se veían en ninguna. Su ajuste no cambia, salvo que los muevas.
    readonly property var conectadas: Quickshell.screens.map(s => s.name)
    readonly property bool principal: Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name
    readonly property var mios: Widgets_.lista.map((w, i) => Object.assign({ i: i }, w))
        .filter(w => !w.pantalla || w.pantalla === modelData.name || (principal && conectadas.indexOf(w.pantalla) < 0))
    // ── Colocar en zonas tranquilas del fondo (botón en edición, IPC «widgets colocar», o solo al cambiar de fondo con
    //    «Recolocar al cambiar de fondo»): share/zonas_fondo.py mide el detalle del fondo y Zonas.js elige los huecos
    readonly property string fondoMio: Fondo.de(modelData.name)
    // modo: «tranquilas» (huecos libres donde el fondo está liso) u «ordenado» (simétrico: esquinas y columnas con
    // márgenes iguales, eligiendo la plantilla que menos tapa el fondo)
    property bool colocarAlLlegar: false
    property string modoColocar: "tranquilas"
    function pedirZonas(modo) {
        modoColocar = modo || "tranquilas"; console.info("widgets: colocar (" + modoColocar + ")")
        // ordenado (simétrico) no mira el fondo: no hace falta medirlo
        if (!fondoMio || modoColocar === "ordenado") { colocarCon(null); return }
        colocarAlLlegar = true; zonasP.command = ["python3", Irokai.share + "/zonas_fondo.py", fondoMio]; zonasP.running = true
    }
    Process { id: zonasP
        stdout: StdioCollector { onStreamFinished: { let z = null; try { z = JSON.parse(text) } catch (e) {}
            if (ventana.colocarAlLlegar) { ventana.colocarAlLlegar = false; ventana.colocarCon(z) } } } }
    function colocarCon(z) {
        const cajas = [], borde = { arriba: 0, abajo: 0, izquierda: 0, derecha: 0 }
        for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (!it) continue
            // las barras pegadas a un borde no se colocan, pero ocupan ese borde: los demás se apartan
            if (it.enBorde) borde[it.borde] = Math.max(borde[it.borde], it.borde === "izquierda" || it.borde === "derecha" ? it.width : it.height)
            else if (it.width > 0) cajas.push({ i: it.modelData.i, w: it.width, h: it.height }) }
        // (la capa escondida mide 0: el tamaño de la pantalla)
        const res = modoColocar === "ordenado"
            ? Zonas.ordenar(z, cajas, modelData.width, modelData.height, { arriba: Math.max(margenArriba, borde.arriba), abajo: Math.max(margenAbajo, borde.abajo),
                                                                               izq: Math.max(margenIzq, borde.izquierda), der: Math.max(margenDer, borde.derecha), margen: Ajustes.a.widgetsMargen })
            : (z ? Zonas.colocar(z, cajas, modelData.width, modelData.height, margenArriba, margenAbajo) : [])
        console.info("widgets: " + res.length + " de " + cajas.length + " colocados (" + modoColocar + ", " + modelData.name + ")")
        if (res.length) Widgets_.colocarVarios(res)
    }
    readonly property bool soyLaEnfocada: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === modelData.name : principal
    Connections { target: Widgets_; function onColocarPedido(p, modo) { if (p ? p === ventana.modelData.name : ventana.soyLaEnfocada) ventana.pedirZonas(modo) } }
    onFondoMioChanged: if (Ajustes.a.widgetsColocarSolos && soyLaEnfocada) recolocar.restart()
    Timer { id: recolocar; interval: 1500; onTriggered: ventana.pedirZonas(Ajustes.a.widgetsOrden) }
    Rectangle { anchors.fill: parent; visible: ventana.editando; color: Paleta.alfa(Paleta.negro, 0.35) }
    // Rejilla (en edición, si está puesta): los widgets encajan al soltarlos
    readonly property int rejilla: Ajustes.a.widgetsRejilla
    function encajar(v) { return rejilla > 0 ? Math.round(v / rejilla) * rejilla : v }
    Canvas {
        id: lienzoRejilla
        anchors.fill: parent; visible: ventana.editando && ventana.rejilla > 0
        onVisibleChanged: if (visible) requestPaint()
        // (con el id: dentro de Connections «requestPaint» a secas daba ReferenceError y la rejilla no se redibujaba)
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
            // Pegado a un borde (barras de música): a todo lo largo de ese borde; si no, libre y siempre dentro de la pantalla
            // lo que se dibuja: el borrador del editor en directo si es este, o lo guardado
            readonly property var vivo: Widgets_.borrador && Widgets_.borrador.i === modelData.i ? Widgets_.borrador.datos : modelData
            readonly property bool elegido: ventana.editando && Widgets_.elegido === modelData.i
            // el editor sigue al delegado elegido (al guardar se rehacen: el nuevo toma el relevo)
            function avisar() { if (w.elegido) inspector.item = w; else if (inspector.item === w) inspector.item = null }
            onElegidoChanged: avisar()
            Component.onDestruction: if (inspector.item === w) inspector.item = null
            readonly property string borde: Cat.redondo(w.vivo) || w.vivo.tipo !== "barras" ? "libre" : (Cat.opcion(w.vivo, "borde") || "libre")
            readonly property bool enBorde: borde !== "libre"
            readonly property real grosor: carga.item ? carga.item.implicitHeight : 10
            x: borde === "derecha" ? ventana.width - width : enBorde ? 0 : Math.max(ventana.margenIzq, Math.min(ventana.width - width - ventana.margenDer, modelData.x * ventana.width - width / 2))
            y: borde === "abajo" ? ventana.height - height : enBorde ? 0 : Math.max(ventana.margenArriba, Math.min(ventana.height - height - ventana.margenAbajo, modelData.y * ventana.height - height / 2))
            // tamaño libre: el tirador de la esquina lo cambia en vivo (escalaViva) y se guarda al soltar
            property real escalaViva: 0
            readonly property real escala: enBorde ? 1 : escalaViva > 0 ? escalaViva : (w.vivo.escala || 1)
            width: borde === "izquierda" || borde === "derecha" ? grosor : enBorde ? ventana.width : carga.item ? carga.item.implicitWidth * escala : 10
            height: borde === "izquierda" || borde === "derecha" ? ventana.height : enBorde ? grosor : carga.item ? carga.item.implicitHeight * escala : 10
            rotation: enBorde ? 0 : (w.vivo.rotacion || 0)
            readonly property real opacidadFinal: w.vivo.opacidad !== undefined ? w.vivo.opacidad : 1
            opacity: 0
            // al guardar se rehacen todos: en edición, sin la animación de aparecer (si no, parpadeaban)
            Component.onCompleted: { avisar(); if (ventana.editando) opacity = Qt.binding(() => w.opacidadFinal); else aparecer.start() }
            NumberAnimation { id: aparecer; target: w; property: "opacity"; to: w.opacidadFinal; duration: Estilo.lento
                onFinished: w.opacity = Qt.binding(() => w.opacidadFinal) }
            // sin el cristal («Fondo de cristal» apagado), un velo muy suave del color de fondo de la paleta: su texto usa los
            // colores de la paleta y, en modo claro sobre un fondo oscuro (o al revés), no se leía
            // «Caja de los widgets» (Centro → Widgets): cristal (cada uno con su tarjeta), velo suave o sin caja (la letra
            // sobre el fondo con una sombra para que se lea, como «Anillos» o otros). Lo puesto a mano en un widget manda.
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
                // sin caja: sombra suave detrás de la letra (solo se recalcula cuando el widget cambia)
                layer.enabled: w.sinCaja && w.caja === "nada" && Rendimiento.efectos
                // sobre un fondo claro la letra (clara, del tema oscuro) se oscurece entera para que se lea
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Fondo.claroDetras ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(0, 0, 0, 0.6)
                    shadowBlur: 0.6; shadowVerticalOffset: 1; shadowHorizontalOffset: 0; blurMax: 16
                    brightness: Fondo.claroDetras && !Paleta.claro ? -0.72 : 0; contrast: Fondo.claroDetras && !Paleta.claro ? 0.25 : 0 }
            }
            Chaflan { anchors.fill: parent; anchors.margins: -8; visible: ventana.editando; relleno: "transparent"; borde: arrastre.drag.active || w.elegido ? Paleta.neon2 : Paleta.neon }
            MouseArea {
                id: arrastre; anchors.fill: parent; anchors.margins: -8; enabled: ventana.editando; cursorShape: Qt.SizeAllCursor
                drag.target: w.enBorde ? null : w
                onPressed: Widgets_.elegir(w.modelData.i)     // clic: abre su editor en directo
                onReleased: if (!w.enBorde) Widgets_.mover(w.modelData.i, (ventana.encajar(w.x) + w.width / 2) / ventana.width, (ventana.encajar(w.y) + w.height / 2) / ventana.height, ventana.modelData.name)
            }
            // Tirador de tamaño (abajo a la derecha): arrastrar para agrandar o achicar, de 0,5× a 2,5×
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
            // En edición: estilo (si tiene varios), tamaño y quitar
            Row {
                visible: ventana.editando; anchors.right: parent.right; anchors.bottom: parent.top; anchors.bottomMargin: 12; spacing: 4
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
    // Barra de edición
    Row {
        visible: ventana.editando && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === ventana.modelData.name
        anchors.horizontalCenter: parent.horizontalCenter; y: 90; spacing: 8
        Texto { text: "Arrastra los widgets para moverlos"; color: Paleta.neon; anchors.verticalCenter: parent.verticalCenter }
        Boton { icono: "󰐕"; texto: "Añadir…"; onPulsado: menuAnadir.visible = !menuAnadir.visible }
        Boton { icono: "󰕰"; texto: "Ordenar"; onPulsado: ventana.pedirZonas("ordenado") }
        Boton { icono: "󰄬"; texto: "Hecho"; activo: true; onPulsado: Widgets_.editando = false }
    }
    // Catálogo para añadir (en edición)
    Rectangle {
        id: menuAnadir
        visible: false
        onVisibleChanged: if (!ventana.editando) visible = false
        anchors.horizontalCenter: parent.horizontalCenter; y: 140
        width: catalogo.implicitWidth + 24; height: catalogo.implicitHeight + 24; radius: Estilo.radio
        color: Paleta.alfa(Paleta.fondo, 0.92); border.width: 1; border.color: Paleta.brilloBorde
        Grid {
            id: catalogo; x: 12; y: 12; columns: 5; spacing: 6
            Repeater {
                model: Object.keys(Cat.tipos)
                Boton { required property string modelData; icono: Cat.icono(modelData); texto: Cat.nombre(modelData); implicitWidth: 150
                    onPulsado: { Widgets_.anadir(modelData, ventana.modelData.name); menuAnadir.visible = false } }
            }
        }
    }
    // Editor en directo del widget elegido (en la pantalla donde está)
    Inspector {
        id: inspector
        ventana: ventana
        visible: item !== null && ventana.editando && Widgets_.elegido >= 0
    }
}
