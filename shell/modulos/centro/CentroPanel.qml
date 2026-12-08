import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S
import "Filas.js" as F

// Centro Irokai (Super+M): todo Irokai sin terminal. Buscador que mira en todas las pestañas a la vez.
Panel {
    id: panel
    nombre: "centro"
    desde: "centro"; oscurecer: 0.4
    ancho: Math.min(1100, screen.width - 100); alto: Math.min(780, screen.height - 120)
    property string pestana: "inicio"
    onPestanaChanged: { cambioPestana.restart(); if (pestanas.some(p => p[0] === pestana)) S.Centro.ultimaPestana = pestana }
    property string busca: ""
    readonly property var pestanas: [["inicio", "󰋜", "Inicio"], ["estetica", "󰏘", "Estética"], ["apariencia", "󰉼", "Colores"], ["barra", "󰕮", "Barra y dock"],
        ["diseno", "󰢡", "Diseño"], ["movimiento", "󰓅", "Movimiento"], ["avisos", "󰂚", "Avisos y volumen"], ["pantalla", "󰍹", "Pantalla y bloqueo"], ["widgets", "󰕮", "Widgets"],
        ["ajustes", "󰒓", "Ajustes"], ["arranque", "󰑮", "Arranque"], ["atajos", "󰌌", "Atajos"], ["perfiles", "󰆓", "Perfiles"], ["tienda", "󰓜", "Tienda"]]
    onAbriendo: {
        S.Centro.cargar(); busca = ""; buscador.text = ""
        let a = Paneles.argumento
        // «widgets:N»: la pestaña Widgets con el widget N ya desplegado (botón ⚙ del modo edición)
        const mw = /^widgets:(\d+)$/.exec(a || ""); abrirPuesto = mw ? "PUESTO " + (parseInt(mw[1]) + 1) : ""; if (mw) a = "widgets"
        // sin pestaña pedida: la última que usaste (como en macOS); con una, esa
        pestana = !a ? (S.Centro.ultimaPestana || "inicio")
            : pestanas.some(p => p[0] === a) || a === "bienvenida" || a === "salida" || a === "editor" ? a : (a === "esteticas" ? "estetica" : a === "pantallas" ? "ajustes" : a === "diagnostico" ? "salida" : "inicio")
        if (a === "diagnostico") S.Centro.ver("Diagnóstico", ["diagnostico"])
        // «buscar:luz nocturna» (desde el lanzador): el buscador ya escrito
        if (/^buscar:/.test(Paneles.argumento || "")) { buscador.text = Paneles.argumento.slice(7); pestana = S.Centro.ultimaPestana || "inicio" }
        if (pestana === "arranque") S.Centro.cargarArranque()
        if (pestana === "tienda") S.Centro.cargarTienda()
        if (pestana === "editor") S.Centro.cargarEditor("")
        caja.forceActiveFocus()
    }
    readonly property alias bienvenida: bienvenida
    // 1234 → «1,2 k», 99999 → «100 k», 2500000 → «2,5 M»
    function corto(n) {
        const f = (x) => (x >= 10 ? Math.round(x) : Math.round(x * 10) / 10).toString().replace(".", ",")
        return n >= 1e6 ? f(n / 1e6) + " M" : n >= 1000 ? f(n / 1000) + " k" : "" + n
    }   // (para dibujar cada paso en las pruebas: dev/render.sh)
    // Acciones que usan las filas
    readonly property var acc: ({
        irA: (p) => { panel.pestana = p; panel.busca = ""; buscador.text = ""; if (p === "arranque") S.Centro.cargarArranque(); if (p === "tienda") S.Centro.cargarTienda(); if (p === "editor") S.Centro.cargarEditor("") },
        panel: (n, arg) => Paneles.abrir(n, arg),
        terminal: (args) => { if (panel.prueba) { panel.registro.push("terminal " + args.join(" ")); return }; Paneles.cerrar(); S.Irokai.enTerminal(args) },
        irokai: (args, cerrar) => { if (cerrar) Paneles.cerrar(); S.Irokai.ejecutar(args) },
        ejecutar: (cmd, cerrar) => { if (cerrar) Paneles.cerrar(); Quickshell.execDetached(cmd) },
        ver: (t, args) => { panel.pestana = "salida"; S.Centro.ver(t, args) },
        cerrar: () => Paneles.cerrar(),
        home: Quickshell.env("HOME"),
        pantallas: Quickshell.screens.map(x => x.name),
        enfocada: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    })
    readonly property var todas: F.filas(S.Centro, Ajustes, acc, S)

    // ── Prueba de cada fila en el escritorio real (dev/probar-centro.py): lo mismo que un clic, sin ratón ──
    // id de fila = «pestaña|sección|título». En modo prueba, lo que abriría una terminal interactiva solo se apunta.
    property bool prueba: false
    property var registro: []
    function filaPorId(id) { return todas.find(f => (f.p + "|" + f.s + "|" + f.t) === id) }
    IpcHandler {
        target: "pruebaCentro"
        function modo(si: bool): void { panel.prueba = si; panel.registro = [] }
        function filas(): string {
            return JSON.stringify(panel.todas.map(f => ({ id: f.p + "|" + f.s + "|" + f.t, tipo: f.tipo, valor: f.valor === undefined ? null : f.valor,
                valores: f.valores || null, min: f.min, max: f.max, paso: f.paso, botones: f.botones ? f.botones.map(b => b[0]) : null,
                texto: f.texto || null, clave: f.clave || null, hacer: !!f.hacer, cambiar: !!f.cambiar })))
        }
        function valor(id: string): string { const f = panel.filaPorId(id); return f ? JSON.stringify(f.valor === undefined ? null : f.valor) : "no-existe" }
        function tocar(id: string, v: string): string {
            const f = panel.filaPorId(id); if (!f) return "no-existe"
            try { if (f.cambiar) f.cambiar(JSON.parse(v)); else if (f.hacer) f.hacer(); else return "sin-accion" } catch (e) { return "error: " + e }
            return "ok"
        }
        function boton(id: string, j: int): string {
            const f = panel.filaPorId(id); if (!f || !f.botones || !f.botones[j]) return "no-existe"
            try { f.botones[j][1]() } catch (e) { return "error: " + e }
            return "ok"
        }
        function registro(): string { return JSON.stringify(panel.registro) }
        function pestanaActual(): string { return panel.pestana + (panel.busca ? "?" + panel.busca : "") }
        // lleva la lista hasta la fila (como la rueda del ratón), para que dev/probar-menus.py la pulse con el ratón de verdad.
        // «plegada» si su sección está cerrada (la prueba pulsa entonces «Opciones (N)»), «no-visible» si no está en esta pestaña
        function mostrar(id: string): string {
            const buscar = (it, n) => {
                if (!it || n > 40) return null
                if (it.datos && it.datos.t !== undefined && (it.datos.p + "|" + it.datos.s + "|" + it.datos.t) === id) return it
                for (const c of it.children || []) { const r = buscar(c, n + 1); if (r) return r }
                return null
            }
            const f = panel.filaPorId(id)
            if (!f) return "no-existe"
            if (f.p !== panel.pestana) return "otra-pestana"
            const seccion = (it, n) => {
                if (!it || n > 12) return null
                if (it.plegada !== undefined && it.modelData === f.s) return it
                for (const c of it.children || []) { const r = seccion(c, n + 1); if (r) return r }
                return null
            }
            const fila = buscar(lista.contentItem, 0)
            const it = fila || seccion(lista.contentItem, 0)
            if (!it) return "no-visible"
            const y = it.mapToItem(lista.contentItem, 0, 0).y
            lista.contentY = Math.max(0, Math.min(lista.contentHeight - lista.height, y - lista.height / 3))
            return fila ? "ok" : "plegada"
        }
        // cuánto tarda (ms) calcular todas las filas y cambiar a una pestaña, dentro del escritorio (dev/rendimiento.py)
        function tiempos(pest: string): string {
            let t = Date.now(); for (let i = 0; i < 5; i++) F.filas(S.Centro, Ajustes, acc, S); const filas = (Date.now() - t) / 5
            t = Date.now(); panel.pestana = pest; const cambiar = Date.now() - t
            return JSON.stringify({ filas: filas, cambiar: cambiar, n: panel.todas.length, visibles: panel.visibles.length })
        }
    }
    readonly property var visibles: {
        const q = S.Apps.plano(busca.trim())
        if (q) return todas.filter(f => F.coincide(f, q))
        return todas.filter(f => f.p === pestana)
    }
    // Filas que no se rehacen al cambiar un ajuste: las listas que ven los Repeater (secciones y claves de cada una) solo cambian
    // si cambia la ESTRUCTURA (otra pestaña, otra búsqueda, filas que aparecen o desaparecen). Al mover un deslizador o pulsar un
    // interruptor, las filas siguen en pantalla y solo leen su valor nuevo de «mapa» (antes se destruían y se volvían a crear
    // todas, con su animación de entrada, en cada cambio: el «lagazo» al tocar cualquier cosa del Centro).
    readonly property var mapa: {
        const m = {}, vistos = {}
        for (const f of visibles) { let k = f.p + "|" + f.s + "|" + f.tipo + "|" + f.t; vistos[k] = (vistos[k] || 0) + 1; if (vistos[k] > 1) k += "#" + vistos[k]; m[k] = f }
        return m
    }
    property var secciones: []
    // secciones plegables: las de cada widget puesto («PUESTO 2»), plegadas de serie (solo su primera fila);
    // al buscar, todo abierto
    property var abiertas: ({})
    property string abrirPuesto: ""
    function plegable(sec) { return sec.indexOf("PUESTO ") === 0 && !busca }
    function alternarSeccion(sec) { const n = Object.assign({}, abiertas); n[sec] = !n[sec]; abiertas = n }
    property var porSeccion: ({})
    property string firma: ""
    function reordenar() {
        const claves = Object.keys(mapa), f = claves.join("\n")
        if (f === firma) return
        const ps = {}, ss = []
        for (const k of claves) { const sec = mapa[k].s; if (!ps[sec]) { ps[sec] = []; ss.push(sec) } ps[sec].push(k) }
        firma = f; porSeccion = ps; secciones = ss
    }
    onMapaChanged: reordenar()
    Component.onCompleted: reordenar()
    caja.Keys.onPressed: (k) => {
        if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier) && !buscador.activeFocus) { Ajustes.deshacer(); k.accepted = true; return }
        if (k.key === Qt.Key_Escape) { if (busca) { buscador.text = "" } else Paneles.cerrar(); k.accepted = true; return }
        if (k.modifiers & Qt.ControlModifier && (k.key === Qt.Key_Tab || k.key === Qt.Key_PageDown)) {
            const i = pestanas.findIndex(p => p[0] === pestana); pestana = pestanas[(i + 1) % pestanas.length][0]; k.accepted = true; return }
        if (k.text && /\S/.test(k.text) && !buscador.activeFocus) { buscador.forceActiveFocus(); buscador.text += k.text; k.accepted = true }
    }

    Tarjeta { anchors.fill: parent }
    RowLayout {
        anchors.fill: parent; spacing: 0
        // ── Lateral: sello, pestañas ──
        Item {
            // con letra grande, más ancho (a 1,3 «Pantalla y bloqueo» se cortaba)
            Layout.fillHeight: true; Layout.preferredWidth: Math.round(220 * Math.max(1, Math.min(1.3, Estilo.escala)))
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height - 36; y: 18; color: Paleta.velo(0.07) }
            // Columna normal (no Layout): cada pestaña mide 38 px siempre, sin repartirse el alto sobrante
            Flickable {
                id: flickLateral
                // en pantallas bajas (768 px) las pestañas se aprietan (hasta 30 px) para que quepan todas: antes «Perfiles» y
                // «Tienda» quedaban escondidas detrás de «Diagnóstico» sin ninguna pista de que había más
                readonly property int altoTab: Math.max(30, Math.min(38, Math.floor((height - 64) / Math.max(1, panel.pestanas.length)) - 4))
                x: 14; y: 14; width: parent.width - 28; height: parent.height - 28 - 48
                contentHeight: lateral.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
            Column {
                id: lateral; width: parent.width; spacing: 4
                Row {
                    spacing: Math.round(10 * Estilo.aire); bottomPadding: 12
                    Item { implicitWidth: 48; implicitHeight: 48
                        Chaflan { anchors.fill: parent; corte: 10; relleno: Paleta.acento; borde: "transparent"; brillo: true; colorBrillo: Paleta.acento }
                        Texto { anchors.centerIn: parent; text: S.Centro.d.kanji || S.Sistema.kanji; font.pixelSize: 25; font.bold: true; color: Paleta.sobreNeon } }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Texto { text: "Irokai"; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos; color: Paleta.texto }
                        Texto { text: (S.Centro.d.nombreEst || ""); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                    }
                }
                Repeater {
                    model: panel.pestanas
                    Item {
                        id: tab
                        required property var modelData
                        required property int index
                        readonly property bool activa: panel.pestana === modelData[0] && !panel.busca
                        width: parent.width; height: flickLateral.altoTab
                        Rectangle { anchors.fill: parent; anchors.rightMargin: 10; radius: 12
                            color: tab.activa ? Paleta.alfa(Paleta.acento, 0.18) : zt.containsMouse ? Paleta.velo(0.06) : "transparent"
                            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                        Row {
                            x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                            Icono { id: icTab; text: tab.modelData[1]; tam: 16; color: tab.activa ? Paleta.acento : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                            Texto { width: Math.min(implicitWidth, tab.width - 12 - icTab.width - 12 - 14); elide: Text.ElideRight; text: tab.modelData[2]; font.weight: tab.activa ? Font.DemiBold : Font.Normal; color: tab.activa ? Paleta.texto : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: zt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.acc.irA(tab.modelData[0]) }
                    }
                }
            }
            }
            Boton { x: 14; width: parent.width - 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                icono: "󰒡"; texto: "Diagnóstico"; onPulsado: panel.acc.ver("Diagnóstico", ["diagnostico"]); izquierda: true }
        }
        // ── Cuerpo ──
        ColumnLayout {
            id: cuerpo
            SequentialAnimation { id: cambioPestana
                NumberAnimation { target: cuerpo; property: "opacity"; from: 0.35; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 18; spacing: Math.round(14 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ColumnLayout {
                    spacing: 0; Layout.fillWidth: true
                    Texto { text: "Centro Irokai"; font.pixelSize: Estilo.textoPeq; color: Paleta.suave }
                    Texto { text: (panel.busca ? "Resultados" : (panel.pestanas.find(p => p[0] === panel.pestana) || ["", "", panel.pestana === "salida" ? S.Centro.salidaTitulo : panel.pestana === "editor" ? ((S.Centro.editor && S.Centro.editor.valores.NOMBRE) ? "Editar «" + S.Centro.editor.valores.NOMBRE + "»" : "Editar la estética") : "Bienvenida"])[2])
                        font.pixelSize: 26; font.weight: Font.Bold }
                }
                Item {
                    Layout.preferredWidth: 300; height: 36
                    Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.velo(0.07); border.width: 1; border.color: buscador.activeFocus ? Paleta.alfa(Paleta.acento, 0.7) : Paleta.velo(0.08) }
                    Icono { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; color: Paleta.suave }
                    TextInput { id: buscador; anchors.fill: parent; anchors.leftMargin: 40; anchors.rightMargin: 14; verticalAlignment: TextInput.AlignVCenter
                        color: Paleta.texto; font.family: Estilo.fuente; clip: true; onTextChanged: panel.busca = text
                        Keys.onEscapePressed: { if (text) text = ""; else Paneles.cerrar() }
                        Texto { visible: !parent.text; text: "Buscar: color, dock, sonido…"; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
                }
                Boton { icono: "󰅖"; onPulsado: Paneles.cerrar() }
            }

            // Inicio: el estado actual + aviso de versión nueva
            RowLayout {
                visible: panel.pestana === "inicio" && !panel.busca; Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ClippingRectangle {
                    Layout.fillWidth: true; implicitHeight: 104; radius: 20; color: Paleta.capa
                    // el fondo de ahora, con un degradado del color de la estética para leer encima
                    Image { anchors.fill: parent; source: S.Fondo.actual ? S.Irokai.url(S.Fondo.actual) : ""; fillMode: Image.PreserveAspectCrop
                        asynchronous: true; sourceSize: Qt.size(900, 300); cache: false }
                    Rectangle { anchors.fill: parent
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Paleta.alfa(Paleta.negro, 0.95) }
                            GradientStop { position: 0.55; color: Paleta.alfa(Paleta.negro, 0.6) }
                            GradientStop { position: 1; color: Paleta.alfa(Paleta.negro, 0.1) } } }

                    RowLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 16
                        ColumnLayout {
                            spacing: 2; Layout.fillWidth: true
                            Texto { text: "Ahora"; font.pixelSize: Estilo.textoPeq; color: Paleta.alfa(Paleta.texto, 0.7) }
                            Texto { text: (S.Centro.d.nombreEst || "") + "  ·  " + Estilo.mayus(S.Centro.d.fondo || ""); font.bold: true; font.pixelSize: 20; color: Paleta.texto; elide: Text.ElideRight; Layout.fillWidth: true }
                            Texto { text: "Modo " + (S.Centro.d.modo || "normal") + " · efectos " + (S.Centro.d.nivel || "") + " · " + (S.Centro.d.hz || "") + " Hz"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                        }
                        Boton { icono: "󰒝"; texto: "Fondo al azar"; onPulsado: S.Irokai.ejecutar(["fondo", "aleatorio"]) }
                    }
                }
                Rectangle {
                    visible: !!S.Centro.d.actualizacion; implicitWidth: 300; implicitHeight: 74; radius: Estilo.radio; color: Paleta.alfa(Paleta.terciario, 0.2); border.width: 1; border.color: Paleta.terciario
                    RowLayout { anchors.fill: parent; anchors.margins: 12
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Texto { text: "Irokai " + S.Centro.d.actualizacion + " disponible"; font.bold: true }
                            Texto { text: "Si algo fallara, vuelve sola atrás"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                        Boton { icono: "󰇚"; activo: true; onPulsado: panel.acc.terminal(["actualizar", "comprobar"]) } }
                }
            }

            Bienvenida {
                id: bienvenida
                visible: panel.pestana === "bienvenida" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true
                onTerminar: panel.acc.irA("inicio")
                onVerEsteticas: panel.acc.irA("estetica")
            }
            // Lista de filas (o mosaicos en Inicio), agrupada por secciones
            Flickable {
                id: lista
                visible: (panel.pestana !== "estetica" && panel.pestana !== "salida" && panel.pestana !== "bienvenida" && panel.pestana !== "tienda") || panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; contentHeight: secs.implicitHeight
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: secs; width: lista.width - 12; spacing: 16
                    Repeater {
                        model: panel.secciones
                        ColumnLayout {
                            id: sec
                            required property string modelData
                            required property int index
                            readonly property bool plegada: panel.plegable(modelData) && !panel.abiertas[modelData] && !(panel.abrirPuesto && modelData === panel.abrirPuesto)
                            readonly property var todas: panel.porSeccion[modelData] || []
                            readonly property var claves: plegada ? todas.slice(0, 1) : todas
                            readonly property var primera: todas.length ? panel.mapa[todas[0]] : null
                            // «ASPECTO 美» → título y kanji
                            readonly property var partes: modelData.match(/^(.*?)\s*([\u3000-\u9fff]+)?$/)
                            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Seccion { Layout.fillWidth: true; titulo: sec.partes[1]; kanji: sec.partes[2] || ""; tono: sec.index
                                Boton { visible: panel.plegable(sec.modelData); implicitHeight: 24
                                    icono: sec.plegada ? "󰅀" : "󰅃"; texto: sec.plegada ? "Opciones (" + (sec.todas.length - 1) + ")" : "Plegar"
                                    onPulsado: panel.alternarSeccion(sec.modelData) } }
                            GridLayout {
                                Layout.fillWidth: true; columns: sec.primera && sec.primera.tipo === "mosaico" ? 4 : 1; columnSpacing: Math.round(10 * Estilo.aire); rowSpacing: Math.round(8 * Estilo.aire)
                                Repeater {
                                    model: sec.claves
                                    Loader {
                                        required property string modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        // los mosaicos de una fila, todos igual de altos y arriba (si uno ocupaba dos líneas, los demás quedaban
                                        // más bajos y descolocados)
                                        Layout.fillHeight: datos.tipo === "mosaico"; Layout.alignment: Qt.AlignTop
                                        property var datos: panel.mapa[modelData] || ({})
                                        sourceComponent: datos.tipo === "mosaico" ? mosaico : fila
                                        // lo que se ve al abrir, ya; el resto se construye en los fotogramas siguientes. La pestaña Barra
                                        // (70 filas) congelaba ~240 ms el hilo principal al abrirla (04/12/2026, dev/rendimiento.py)
                                        asynchronous: !(sec.index === 0 && index < 8)
                                        property int tono: sec.index
                                        property int orden: sec.index * 3 + index
                                    }
                                }
                            }
                        }
                    }
                    Texto { visible: panel.visibles.length === 0 && panel.busca; text: "Nada coincide con «" + panel.busca + "». Prueba: color, barra, dock, fondo, sonido…"; color: Paleta.suave }
                    Texto { visible: panel.visibles.length === 0 && !panel.busca && panel.pestana !== "estetica"; text: panel.pestana === "arranque" ? "Cargando lo que se abre al entrar…"
                        // (antes «Editar «»» y «Muy pronto aquí.» sin ninguna estética puesta, p. ej. recién instalado)
                        : panel.pestana === "editor" ? (S.Centro.editorPendiente || !S.Centro.editorId ? "Aún no hay ninguna estética puesta: elige una en «Estética» o pon un fondo (Super+N) y luego la editas aquí." : "Cargando la estética…")
                        : "Aquí no hay nada todavía."; color: Paleta.suave }
                }
            }
            Component { id: fila; Fila { f: parent ? parent.datos : ({}); tono: parent ? parent.tono : 0; orden: parent ? parent.orden : 0 } }
            Component {
                id: mosaico
                // Mosaico de Inicio: tinte del tono de la sección, sello con el icono, «tecla» del atajo; al pasar, se eleva
                Item {
                    id: mo
                    readonly property var f: parent ? parent.datos : ({})
                    readonly property int tonoI: parent ? parent.tono : 0
                    readonly property color t: Estilo.tono(tonoI)
                    readonly property bool encima: zm.containsMouse
                    // la descripción puede ocupar 2 líneas (antes se cortaba: «Reloj, calendario con tus even…»)
                    implicitHeight: Math.max(104, colMo.implicitHeight + 24)
                    opacity: 0
                    Component.onCompleted: aparece.start()
                    SequentialAnimation { id: aparece
                        PauseAnimation { duration: Ajustes.a.listasCascada ? Math.min(mo.parent ? mo.parent.orden : 0, 16) * 25 : 0 }
                        NumberAnimation { target: mo; property: "opacity"; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic } }
                    Item {
                        width: parent.width; height: parent.height
                        y: mo.encima ? -3 : 0
                        Behavior on y { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                        scale: zm.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                        Chaflan { anchors.fill: parent; corte: 14
                            relleno: mo.f.activo ? mo.t : mo.encima ? Paleta.velo(0.1) : Paleta.velo(0.045)
                            borde: Paleta.velo(mo.encima ? 0.16 : 0.07); brillo: mo.encima }
                        ColumnLayout {
                            id: colMo
                            anchors.fill: parent; anchors.margins: 12; spacing: 2
                            // looks y escritorios de ejemplo: cómo queda, dibujado (barra, marco, dock, widgets)
                            MiniEscritorio { visible: !!mo.f.mini; Layout.fillWidth: true; Layout.preferredHeight: visible ? implicitHeight : 0; Layout.bottomMargin: visible ? 8 : 0
                                aj: mo.f.mini ? mo.f.mini.aj : ({}); colores: mo.f.mini ? mo.f.mini.colores : []; widgets: mo.f.mini ? mo.f.mini.widgets : [] }
                            RowLayout { Layout.fillWidth: true
                                Item { implicitWidth: 34; implicitHeight: 34
                                    Rectangle { anchors.fill: parent; radius: 10; color: Paleta.alfa(mo.t, mo.encima ? 0.3 : 0.18) }
                                    Icono { anchors.centerIn: parent; text: mo.f.i; tam: 18; color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : mo.t } }
                                Item { Layout.fillWidth: true }
                                Rectangle { visible: !!mo.f.atajo; implicitWidth: tecla.implicitWidth + 10; implicitHeight: 18
                                    radius: 6; color: Paleta.velo(0.06); border.width: 0
                                    Texto { id: tecla; anchors.centerIn: parent; text: mo.f.atajo || ""; font.pixelSize: 10; font.family: Estilo.fuenteMono; color: Paleta.suave } } }
                            Item { implicitHeight: 10 }      // (lo que sobra va abajo: los títulos de una fila, a la misma altura)
                            Texto { text: mo.f.t; font.weight: Font.DemiBold; font.pixelSize: 15; color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : Paleta.texto; Layout.fillWidth: true; elide: Text.ElideRight }
                            Texto { text: mo.f.sub; font.pixelSize: Estilo.textoPeq; color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : Paleta.suave; Layout.fillWidth: true
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                // los de ejemplo reservan siempre 2 líneas: los títulos de una misma fila quedan alineados
                                Layout.minimumHeight: mo.f.dosLineas ? fontMetrics.height * 2 : 0
                                FontMetrics { id: fontMetrics; font.pixelSize: Estilo.textoPeq } }
                            Item { Layout.fillHeight: true }
                        }
                        MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mo.f.hacer() }
                    }
                }
            }

            // Tienda: escritorios de la comunidad (irokai tienda …); instalar = a tus perfiles, «Ponerlo» = además se pone ya
            ColumnLayout {
                visible: panel.pestana === "tienda" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                RowLayout {
                    Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                    Opciones { opciones: ["Tendencia", "Populares", "Nuevos"]; valores: ["tendencia", "populares", "nuevos"]; actual: S.Centro.tiendaOrden
                        onElegido: (v) => { S.Centro.tiendaOrden = v; S.Centro.cargarTienda() } }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: 10; color: Paleta.velo(0.07)
                        TextInput { id: buscaTienda; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                            color: Paleta.texto; font.family: Estilo.fuente; clip: true
                            onAccepted: { S.Centro.tiendaBusca = text.trim(); S.Centro.cargarTienda() }
                            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: "Buscar: oscuro, minimal, anime… (Enter)"; color: Paleta.suave } }
                    }
                    Boton { icono: S.Centro.tiendaCargando ? "󰔟" : "󰑐"; onPulsado: S.Centro.cargarTienda() }
                }
                // probando uno: 30 s y vuelve solo a tu escritorio, salvo que te lo quedes
                Rectangle {
                    visible: !!S.Centro.d.probando; Layout.fillWidth: true; implicitHeight: 44; radius: 14; color: Paleta.alfa(Paleta.acento, 0.18)
                    RowLayout { anchors.fill: parent; anchors.margins: 8; spacing: Math.round(10 * Estilo.aire)
                        Texto { text: "Estás probando un escritorio de la tienda: en unos segundos vuelves al tuyo."; Layout.fillWidth: true; elide: Text.ElideRight }
                        Boton { texto: "Quedármelo"; activo: true; onPulsado: S.Centro.orden(["tienda", "quedar"]) } }
                }
                // Estado vacío: cargando / sin conexión / aún cerrada / búsqueda sin nada / sin escritorios, cada uno con su salida
                Item {
                    visible: vacioTienda.caso !== ""
                    Layout.fillWidth: true; Layout.topMargin: 60; implicitHeight: vacioTienda.implicitHeight
                ColumnLayout {
                    id: vacioTienda
                    readonly property string err: S.Centro.tienda.error || ""
                    readonly property bool sinNada: !S.Centro.tiendaCargando && (S.Centro.tienda.presets || []).length === 0
                    readonly property string caso: S.Centro.tiendaCargando && !(S.Centro.tienda.presets || []).length ? "cargando"
                        : !sinNada ? "" : /conexión|no responde/i.test(err) ? "red" : err ? "error" : S.Centro.tiendaBusca ? "busca" : "vacia"
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(8 * Estilo.aire)
                    Icono { Layout.alignment: Qt.AlignHCenter; tam: 44; color: Paleta.alfa(Paleta.texto, 0.35)
                        text: ({ cargando: "󰔟", red: "󰖪", error: "󰓜", busca: "󰍉", vacia: "󰓜" })[vacioTienda.caso] || "" }
                    Texto { Layout.alignment: Qt.AlignHCenter; font.pixelSize: 17; font.bold: true
                        text: ({ cargando: "Cargando la tienda…", red: "Sin conexión con la tienda", error: vacioTienda.err,
                                 busca: "Nada con «" + S.Centro.tiendaBusca + "»", vacia: "Aún no hay escritorios" })[vacioTienda.caso] || "" }
                    Texto { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 440; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: Paleta.suave
                        visible: text !== ""
                        text: ({ red: "Mira que tengas internet y vuelve a intentarlo.", error: "Vuelve a mirar dentro de un rato.",
                                 busca: "Prueba con otra palabra: un color, «minimal», «anime»…", vacia: "Sé el primero: sube el tuyo desde Perfiles → «Subir»." })[vacioTienda.caso] || "" }
                    Boton { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6; activo: true; visible: ["red", "error", "busca", "vacia"].indexOf(vacioTienda.caso) >= 0
                        texto: vacioTienda.caso === "busca" ? "Ver todos" : vacioTienda.caso === "vacia" ? "Ir a Perfiles" : "Reintentar"
                        onPulsado: {
                            if (vacioTienda.caso === "busca") { buscaTienda.text = ""; S.Centro.tiendaBusca = ""; S.Centro.cargarTienda() }
                            else if (vacioTienda.caso === "vacia") panel.acc.irA("perfiles")
                            else S.Centro.cargarTienda()
                        } }
                    // (sin tienda no había nada más que hacer aquí: los escritorios de ejemplo funcionan siempre, sin internet)
                    Boton { Layout.alignment: Qt.AlignHCenter; visible: vacioTienda.caso === "red" || vacioTienda.caso === "error"
                        texto: "Mientras, prueba un escritorio de ejemplo"; onPulsado: panel.acc.irA("perfiles") }
                }
                }
                GridView {
                    id: rejillaTienda
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    cellWidth: width / 3; cellHeight: (cellWidth - 28) * 0.56 + 104
                    model: S.Centro.tienda.presets || []
                    ScrollBar.vertical: ScrollBar {}
                    delegate: Item {
                        id: pre
                        required property var modelData
                        width: rejillaTienda.cellWidth; height: rejillaTienda.cellHeight
                        Rectangle {
                            anchors.fill: parent; anchors.margins: 6; radius: Estilo.radio; color: zp.containsMouse ? Paleta.capaAlta : Paleta.capa
                            MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 4
                                ClippingRectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: width * 0.56; radius: Estilo.radioPeq; color: Paleta.capaAlta
                                    Image { anchors.fill: parent; source: pre.modelData.captura ? S.Irokai.url(pre.modelData.captura) : ""; fillMode: Image.PreserveAspectCrop
                                        asynchronous: true; sourceSize: Qt.size(480, 270); cache: false }
                                    Icono { anchors.centerIn: parent; visible: !pre.modelData.captura; text: "󰸉"; tam: 28; color: Paleta.suave }
                                }
                                Texto { text: pre.modelData.nombre; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                readonly property bool gusta: !!S.Centro.tiendaMeGusta[pre.modelData.id]
                                Texto { text: "por " + (pre.modelData.autor || "Anónimo") + "  ·  ♥ " + panel.corto((pre.modelData.likes || 0) + (parent.gusta ? 1 : 0)) + "  ·  ↓ " + panel.corto(pre.modelData.descargas || 0)
                                    color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
                                RowLayout { spacing: 4; Layout.fillWidth: true
                                    Boton { texto: "Probar"; activo: true; implicitHeight: 28; onPulsado: S.Centro.orden(["tienda", "probar", pre.modelData.id, "30"]) }
                                    Boton { texto: "Ponerlo"; implicitHeight: 28; onPulsado: S.Centro.orden(["tienda", "instalar", pre.modelData.id, "--poner"]) }
                                    Item { Layout.fillWidth: true }
                                    Boton { icono: "󰆓"; implicitHeight: 28; implicitWidth: 30; onPulsado: S.Centro.orden(["tienda", "instalar", pre.modelData.id]) }
                                    // ♥ una vez: se marca al momento (el servidor solo cuenta uno por equipo)
                                    Boton { icono: parent.parent.gusta ? "󰣐" : "󰋕"; activo: parent.parent.gusta; implicitHeight: 28; implicitWidth: 30
                                        onPulsado: if (!parent.parent.gusta) { S.Centro.tiendaMeGusta = Object.assign({}, S.Centro.tiendaMeGusta, { [pre.modelData.id]: true })
                                                                                S.Centro.orden(["tienda", "megusta", pre.modelData.id]) } } }
                            }
                        }
                    }
                }
            }
            // Estética: tarjetas
            GridView {
                id: esteticas
                visible: panel.pestana === "estetica" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                cellWidth: width / 2; cellHeight: 104
                model: S.Centro.d.estilos || []
                ScrollBar.vertical: ScrollBar {}
                header: RowLayout {
                    width: esteticas.width; height: 46
                    Texto { text: "Cada fondo ya elige la suya; aquí puedes forzar otra."; color: Paleta.suave; Layout.fillWidth: true }
                    Boton { icono: "󰏫"; texto: "Editar la actual"; activo: true; onPulsado: panel.acc.irA("editor") }
                }
                delegate: Item {
                    required property var modelData
                    width: esteticas.cellWidth; height: 104
                    readonly property bool activa: modelData.id === S.Centro.d.estilo
                    readonly property color tinta: { const c = Qt.color("#" + (modelData.a || "888888")); return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.65 ? "#151515" : "#ffffff" }
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 4; radius: Estilo.radio
                        color: parent.activa ? Paleta.alfa(Paleta.neon, 0.25) : ze.containsMouse ? Paleta.capaAlta : Paleta.capa
                        border.width: parent.activa ? 2 : 0; border.color: Paleta.neon
                        RowLayout {
                            anchors.fill: parent; anchors.margins: 12; spacing: Math.round(12 * Estilo.aire)
                            Rectangle { implicitWidth: 52; implicitHeight: 52; radius: 2; color: "#" + (modelData.a || "888888")
                                Texto { anchors.centerIn: parent; text: modelData.k || "色"; font.pixelSize: 26; font.bold: true; color: parent.parent.parent.parent.tinta } }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Texto { text: modelData.n + (parent.parent.parent.parent.activa ? "  󰄬" : ""); font.bold: true; font.pixelSize: 15 }
                                Texto { text: String(modelData.d || "").replace(/\s+[^\s\w.,;:)»"]{1,2}$/u, ""); color: Paleta.suave;   // (sin el símbolo suelto del final: el kanji ya está en la tarjeta)
                                     font.pixelSize: Estilo.textoPeq; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
                                // sus colores (la paleta de la estética), para verla antes de elegirla
                                Row { spacing: 4; visible: !!modelData.p
                                    Repeater { model: String(modelData.p || "").trim().split(" ").filter(x => x)
                                        Rectangle { required property string modelData; width: 14; height: 14; radius: 7; color: modelData; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.25) } } }
                            }
                        }
                        MouseArea { id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Centro.orden(["estilo", modelData.id]) }
                    }
                }
            }

            // Salida de una orden (diagnóstico, apps…)
            ColumnLayout {
                visible: panel.pestana === "salida" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: Estilo.radio; color: Paleta.fondoBajo
                    Flickable {
                        anchors.fill: parent; anchors.margins: 14; clip: true; contentHeight: textoSalida.implicitHeight
                        ScrollBar.vertical: ScrollBar {}
                        Texto { id: textoSalida; width: parent.width; text: S.Centro.trabajando ? "Comprobando…" : S.Centro.salida; wrapMode: Text.Wrap; textFormat: Text.PlainText }
                    }
                }
                RowLayout {
                    visible: S.Centro.salidaTitulo === "Diagnóstico"
                    Boton { icono: "󰁨"; texto: "Reparar"; activo: true; onPulsado: S.Centro.ver("Reparar", ["reparar"]) }
                    Boton { icono: "󰑐"; texto: "Comprobar otra vez"; onPulsado: S.Centro.ver("Diagnóstico", ["diagnostico"]) }
                    Boton { icono: "󰘥"; texto: "Pedir ayuda"; onPulsado: panel.acc.terminal(["soporte"]) }
                }
            }
        }
    }
}
