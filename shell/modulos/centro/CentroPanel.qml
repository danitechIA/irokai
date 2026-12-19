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

// Irokai Centre (Super+M): all of Irokai without a terminal. A search box that looks through every tab at once.
Panel {
    id: panel
    nombre: "centro"
    desde: "centro"; oscurecer: 0.4
    ancho: Math.min(1100, screen.width - 100); alto: Math.min(780, screen.height - 120)
    property string pestana: "inicio"
    onPestanaChanged: { cambioPestana.restart(); entradaAnimada(); if (pestanas.some(p => p[0] === pestana)) S.Centro.ultimaPestana = pestana }
    property string busca: ""
    readonly property var pestanas: [["inicio", "󰋜", "Inicio"], ["apariencia", "󰉼", "Colores"], ["barra", "󰕮", "Barra y dock"],
        ["diseno", "󰢡", "Diseño"], ["movimiento", "󰓅", "Movimiento"], ["avisos", "󰂚", "Avisos y volumen"], ["pantalla", "󰍹", "Pantalla y bloqueo"], ["widgets", "󰕮", "Widgets"],
        ["ajustes", "󰒓", "Ajustes"], ["arranque", "󰑮", "Arranque"], ["atajos", "󰌌", "Atajos"], ["perfiles", "󰆓", "Perfiles"], ["tienda", "󰓜", "Tienda"]]
    onAbriendo: {
        S.Centro.cargar(); busca = ""; buscador.text = ""; entradaAnimada()
        let a = Paneles.argumento
        // "widgets:N": the Widgets tab with widget N already expanded (the ⚙ button in edit mode)
        const mw = /^widgets:(\d+)$/.exec(a || ""); abrirPuesto = mw ? "PUESTO " + (parseInt(mw[1]) + 1) : ""; if (mw) a = "widgets"
        // no tab requested: the last one you used (as on macOS); otherwise that one
        pestana = !a ? (S.Centro.ultimaPestana || "inicio")
            : pestanas.some(p => p[0] === a) || a === "bienvenida" || a === "salida" || a === "editor" ? a : (a === "esteticas" || a === "estetica" ? "apariencia" : a === "pantallas" ? "ajustes" : a === "diagnostico" ? "salida" : "inicio")
        if (a === "diagnostico") S.Centro.ver("Diagnóstico", ["diagnostico"])
        // "buscar:luz nocturna" (from the launcher): the search box already filled in
        if (/^buscar:/.test(Paneles.argumento || "")) { buscador.text = Paneles.argumento.slice(7); pestana = S.Centro.ultimaPestana || "inicio" }
        if (pestana === "arranque") S.Centro.cargarArranque()
        if (pestana === "tienda") S.Centro.cargarTienda()
        if (pestana === "editor") S.Centro.cargarEditor("")
        caja.forceActiveFocus()
    }
    readonly property alias bienvenida: bienvenida
    // 1234 → "1,2 k", 99999 → "100 k", 2500000 → "2,5 M"
    function corto(n) {
        const f = (x) => (x >= 10 ? Math.round(x) : Math.round(x * 10) / 10).toString().replace(".", ",")
        return n >= 1e6 ? f(n / 1e6) + " M" : n >= 1000 ? f(n / 1000) + " k" : "" + n
    }   // (to draw each step in tests: dev/render.sh)
    // Actions used by the rows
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

    // ── Testing each row on the real desktop (dev/probar-centro.py): same as a click, no mouse ──
    // row id = "tab|section|title". In test mode, anything that would open an interactive terminal is only logged.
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
        // scrolls the list to the row (like the mouse wheel) so dev/probar-menus.py can click it with the real mouse.
        // "plegada" if its section is collapsed (the test then clicks "Opciones (N)"), "no-visible" if it isn't on this tab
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
        // how long (ms) computing every row and switching tabs takes, inside the desktop (dev/rendimiento.py)
        function tiempos(pest: string): string {
            let t = Date.now(); for (let i = 0; i < 5; i++) F.filas(S.Centro, Ajustes, acc, S); const filas = (Date.now() - t) / 5
            t = Date.now(); panel.pestana = pest; const cambiar = Date.now() - t
            return JSON.stringify({ filas: filas, cambiar: cambiar, n: panel.todas.length, visibles: panel.visibles.length })
        }
    }
    readonly property var visibles: {
        const q = S.Apps.plano(busca.trim())
        if (q) return todas.filter(f => F.coincide(f, q))
        // advanced rows ("av" in Esquema.js) only with «Más opciones» on; a search shows them regardless
        return todas.filter(f => f.p === pestana && (!f.av || Ajustes.a.centroAvanzado))
    }
    // Rows aren't rebuilt when a setting changes: the lists the Repeaters see (sections and their keys) only change
    // when the STRUCTURE changes (another tab, another search, rows appearing or disappearing). Moving a slider or
    // flipping a switch leaves the rows on screen and they just read their new value from "mapa". Destroying and
    // recreating every row, entry animation included, on each change made the whole Centre lag.
    readonly property var mapa: {
        const m = {}, vistos = {}
        for (const f of visibles) { let k = f.p + "|" + f.s + "|" + f.tipo + "|" + f.t; vistos[k] = (vistos[k] || 0) + 1; if (vistos[k] > 1) k += "#" + vistos[k]; m[k] = f }
        return m
    }
    property var secciones: []
    // collapsible sections: one per placed widget ("PUESTO 2"), collapsed by default (only their first row);
    // everything open while searching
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
        // a row appearing or disappearing (a switch that shows/hides another option) must not rebuild the whole menu:
        // sections whose rows didn't change keep the SAME array, so their Repeaters keep their rows (no flash, no jump)
        const viejo = porSeccion
        for (const sec of ss) if (viejo[sec] && viejo[sec].join("\n") === ps[sec].join("\n")) ps[sec] = viejo[sec]
        firma = f; porSeccion = ps
        if (ss.join("\n") !== secciones.join("\n")) secciones = ss
    }
    // entry animations (rows cascading in) only when you open the Centre, change tab or search: never because a
    // button you pressed made a row appear (that "refresh" moved the whole menu under the pointer)
    property bool animarEntrada: true
    function entradaAnimada() { animarEntrada = true; finEntrada.restart() }
    Timer { id: finEntrada; interval: 900; onTriggered: panel.animarEntrada = false }
    onBuscaChanged: entradaAnimada()
    onMapaChanged: reordenar()
    Component.onCompleted: reordenar()
    caja.Keys.onPressed: (k) => {
        if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier) && !buscador.activeFocus) { if (S.Centro.paletaAnterior && pestana === "apariencia") S.Centro.deshacerPaleta(); else Ajustes.deshacer(); k.accepted = true; return }
        if (k.key === Qt.Key_Escape) { if (busca) { buscador.text = "" } else Paneles.cerrar(); k.accepted = true; return }
        if (k.modifiers & Qt.ControlModifier && (k.key === Qt.Key_Tab || k.key === Qt.Key_PageDown)) {
            const i = pestanas.findIndex(p => p[0] === pestana); pestana = pestanas[(i + 1) % pestanas.length][0]; k.accepted = true; return }
        if (k.text && /\S/.test(k.text) && !buscador.activeFocus) { buscador.forceActiveFocus(); buscador.text += k.text; k.accepted = true }
    }

    Tarjeta { anchors.fill: parent }
    RowLayout {
        anchors.fill: parent; spacing: 0
        // ── Sidebar: seal, tabs ──
        Item {
            // wider with a large font (at 1.3 "Pantalla y bloqueo" got cut off)
            Layout.fillHeight: true; Layout.preferredWidth: Math.round(220 * Math.max(1, Math.min(1.3, Estilo.escala)))
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height - 36; y: 18; color: Paleta.velo(0.07) }
            // Plain Column (not a Layout): every tab is always 38 px, the spare height isn't shared out
            Flickable {
                id: flickLateral
                // on short screens (768 px) tabs shrink (down to 30 px) so they all fit; otherwise "Perfiles" and
                // "Tienda" ended up hidden behind "Diagnóstico" with no hint that there was more
                readonly property int altoTab: Math.max(30, Math.min(38, Math.floor((height - 64) / Math.max(1, panel.pestanas.length)) - 4))
                x: 14; y: 14; width: parent.width - 28; height: parent.height - 28 - 48
                contentHeight: lateral.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
            // the selection is one pill that glides to the tab you pick (as on macOS), not a colour that jumps
            Rectangle {
                id: pildora
                readonly property Item destino: lateral.tabActiva
                visible: !!destino && !panel.busca
                x: 0; width: lateral.width - 10; height: flickLateral.altoTab
                y: destino ? destino.y : 0
                radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.alfa(Paleta.acento, 0.18)
                border.width: 1; border.color: Paleta.alfa(Paleta.acento, 0.22)
                Behavior on y { enabled: panel.progreso >= 1; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaNormal } }
            }
            Column {
                id: lateral; width: parent.width; spacing: 4
                property Item tabActiva: null
                Row {
                    spacing: Math.round(10 * Estilo.aire); bottomPadding: 12
                    Item { implicitWidth: 48; implicitHeight: 48
                        // clean rounded tile: the glow ("brillo") left a blurry, pixelated halo around it
                        Rectangle { anchors.fill: parent; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.acento; antialiasing: true }
                        Texto { anchors.centerIn: parent; text: S.Centro.d.kanji || S.Sistema.kanji; font.pixelSize: Math.round(25 * Estilo.escala); font.bold: true; color: Paleta.sobreNeon } }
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
                        onActivaChanged: if (activa) lateral.tabActiva = tab
                        Component.onCompleted: if (panel.pestana === modelData[0]) lateral.tabActiva = tab
                        width: parent.width; height: flickLateral.altoTab
                        Rectangle { anchors.fill: parent; anchors.rightMargin: 10; radius: Math.round(12 * Estilo.radioPeq / 12)
                            color: zt.containsMouse && !tab.activa ? Paleta.velo(0.06) : "transparent"
                            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                        Row {
                            // the tab under the pointer leans in a little; pressed, it sinks
                            x: 12 + (zt.containsMouse && !tab.activa ? 3 : 0); anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                            Behavior on x { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                            scale: zt.pressed ? 0.97 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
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
        // ── Body ──
        ColumnLayout {
            id: cuerpo
            transform: Translate { id: subeCuerpo }
            ParallelAnimation { id: cambioPestana
                NumberAnimation { target: cuerpo; property: "opacity"; from: 0; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
                NumberAnimation { target: subeCuerpo; property: "y"; from: 10; to: 0; duration: Estilo.lento; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaEntrada } }
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 18; spacing: Math.round(14 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ColumnLayout {
                    spacing: 0; Layout.fillWidth: true
                    Texto { text: "Centro Irokai"; font.pixelSize: Estilo.textoPeq; color: Paleta.suave }
                    Texto { text: (panel.busca ? "Resultados" : (panel.pestanas.find(p => p[0] === panel.pestana) || ["", "", panel.pestana === "salida" ? S.Centro.salidaTitulo : panel.pestana === "editor" ? ((S.Centro.editor && S.Centro.editor.valores.NOMBRE) ? "Editar «" + S.Centro.editor.valores.NOMBRE + "»" : "Editar la estética") : "Bienvenida"])[2])
                        font.pixelSize: Math.round(26 * Estilo.escala); font.weight: Font.Bold }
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

            // Home: current state + new version notice
            RowLayout {
                visible: panel.pestana === "inicio" && !panel.busca; Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ClippingRectangle {
                    Layout.fillWidth: true; implicitHeight: 104; radius: Math.round(20 * Estilo.radio / 18); color: Paleta.capa
                    // the current wallpaper, with a gradient in the look's colour so text on top is readable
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
                            Texto { text: "Ahora  ·  Irokai 3 beta: puede contener errores"; font.pixelSize: Estilo.textoPeq; color: Paleta.alfa(Paleta.texto, 0.7); elide: Text.ElideRight; Layout.fillWidth: true }
                            Texto { text: (S.Centro.d.nombreEst || "") + "  ·  " + Estilo.mayus(S.Centro.d.fondo || ""); font.bold: true; font.pixelSize: Math.round(20 * Estilo.escala); color: Paleta.texto; elide: Text.ElideRight; Layout.fillWidth: true }
                            Texto { text: "Modo " + (S.Centro.d.modo || "normal") + " · efectos " + (S.Centro.d.nivel || "") + " · " + (S.Centro.d.hz || "") + " Hz"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                        }
                        Boton { icono: "󰒝"; texto: "Fondo al azar"; onPulsado: S.Irokai.ejecutar(["fondo", "aleatorio"]) }
                    }
                }
                Rectangle {
                    visible: !!S.Centro.d.actualizacion; implicitWidth: 380; implicitHeight: 74; radius: Estilo.radio; color: Paleta.alfa(Paleta.terciario, 0.2); border.width: 1; border.color: Paleta.terciario
                    RowLayout { anchors.fill: parent; anchors.margins: 12
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Texto { text: "Irokai " + S.Centro.d.actualizacion + " disponible"; font.bold: true }
                            Texto { text: "Si algo fallara, vuelve sola atrás"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                        Boton { icono: "󰇚"; texto: "Actualizar ahora"; activo: true; onPulsado: panel.acc.terminal(["actualizar", "comprobar"]) } }   // same words as the login reminder
                }
            }

            Bienvenida {
                id: bienvenida
                visible: panel.pestana === "bienvenida" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true
                onTerminar: panel.acc.irA("inicio")
            }
            // Row list (or tiles on Home), grouped by section
            Flickable {
                id: lista
                visible: (panel.pestana !== "salida" && panel.pestana !== "bienvenida" && panel.pestana !== "tienda") || panel.busca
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
                            // "ASPECTO 美" → title and kanji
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
                                        // tiles in a row are all the same height and top-aligned (if one wrapped to two lines, the others ended up
                                        // lower and out of place)
                                        Layout.fillHeight: datos.tipo === "mosaico"; Layout.alignment: Qt.AlignTop
                                        property var datos: panel.mapa[modelData] || ({})
                                        sourceComponent: datos.tipo === "mosaico" ? mosaico : datos.tipo === "editorColores" ? editorCol : fila
                                        // what's visible on open is built now; the rest over the following frames. The Bar tab
                                        // (70 rows) froze the main thread for ~240 ms on open (dev/rendimiento.py)
                                        asynchronous: !(sec.index === 0 && index < 8)
                                        property int tono: sec.index
                                        property int orden: sec.index * 3 + index
                                    }
                                }
                            }
                        }
                    }
                    Texto { visible: panel.visibles.length === 0 && panel.busca; text: "Nada coincide con «" + panel.busca + "». Prueba: color, barra, dock, fondo, sonido…"; color: Paleta.suave }
                    Texto { visible: panel.visibles.length === 0 && !panel.busca; text: panel.pestana === "arranque" ? "Cargando lo que se abre al entrar…"
                        // (no look set, e.g. right after installing, showed "Editar «»" and "Muy pronto aquí.")
                        : panel.pestana === "editor" ? (S.Centro.editorPendiente || !S.Centro.editorId ? "Aún no hay ninguna estética puesta: elige una en «Estética» o pon un fondo (Super+N) y luego la editas aquí." : "Cargando la estética…")
                        : "Aquí no hay nada todavía."; color: Paleta.suave }
                }
            }
            Component { id: editorCol; EditorColores { property var f: parent ? parent.datos : ({}); roles: f.roles || []
                onAplicar: (p) => f.aplicar(p); onCuentagotas: (k) => f.cuentagotas(k); onGuardar: (n) => f.guardar(n); onDescartar: f.descartar(); onRetocar: (c) => f.retocar(c) } }
            Component { id: fila; Fila { f: parent ? parent.datos : ({}); tono: parent ? parent.tono : 0; orden: parent ? parent.orden : 0; animar: panel.animarEntrada } }
            Component {
                id: mosaico
                // Home tile: tinted with the section's tone, a seal with the icon, the shortcut "key"; lifts on hover
                Item {
                    id: mo
                    readonly property var f: parent ? parent.datos : ({})
                    readonly property int tonoI: parent ? parent.tono : 0
                    readonly property color t: Estilo.tono(tonoI)
                    readonly property bool encima: zm.containsMouse
                    // the description can take 2 lines ("Reloj, calendario con tus even…" was being cut)
                    implicitHeight: Math.max(104, colMo.implicitHeight + 24)
                    opacity: panel.animarEntrada ? 0 : 1
                    Component.onCompleted: if (panel.animarEntrada) aparece.start()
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
                            // looks and example desktops: what they look like, drawn (bar, frame, dock, widgets)
                            MiniEscritorio { visible: !!mo.f.mini; Layout.fillWidth: true; Layout.preferredHeight: visible ? implicitHeight : 0; Layout.bottomMargin: visible ? 8 : 0
                                aj: mo.f.mini ? mo.f.mini.aj : ({}); colores: mo.f.mini ? mo.f.mini.colores : []; widgets: mo.f.mini ? mo.f.mini.widgets : [] }
                            // palettes: what the colours look like (surface with "Aa" in its text colour, accent dots, and every colour in a strip)
                            Item { visible: !!mo.f.muestras && mo.f.muestras.length >= 8; Layout.fillWidth: true; Layout.preferredHeight: visible ? 74 : 0; Layout.bottomMargin: visible ? 8 : 0
                                readonly property var m: mo.f.muestras || []
                                Rectangle { anchors.fill: parent; anchors.bottomMargin: 16; radius: Math.round(10 * Estilo.radioPeq / 12); color: parent.m[0] || "transparent"
                                    border.width: 1; border.color: parent.m[7] || "transparent"
                                    Rectangle { x: 8; y: 8; width: parent.width * 0.42; height: parent.height - 16; radius: 6; color: parent.parent.m[1] || "transparent"
                                        Text { anchors.centerIn: parent; text: "Aa"; font.pixelSize: 17; font.weight: Font.DemiBold; color: parent.parent.parent.m[2] || "white" } }
                                    Row { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                                        Repeater { model: [3, 4, 5, 6]
                                            Rectangle { required property int modelData; width: 14; height: 14; radius: 7; color: parent.parent.parent.m[modelData] || "transparent" } } } }
                                Row { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 10
                                    Repeater { model: 8
                                        Rectangle { required property int index; width: parent.width / 8; height: 10; color: parent.parent.m[index] || "transparent"
                                            radius: index === 0 || index === 7 ? 3 : 0 } } } }
                            RowLayout { Layout.fillWidth: true
                                Item { implicitWidth: 34; implicitHeight: 34
                                    Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.alfa(mo.t, mo.encima ? 0.3 : 0.18) }
                                    Icono { anchors.centerIn: parent; text: mo.f.i; tam: 18; color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : mo.t } }
                                Item { Layout.fillWidth: true }
                                Rectangle { visible: !!mo.f.atajo; implicitWidth: tecla.implicitWidth + 10; implicitHeight: 18
                                    radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.velo(0.06); border.width: 0
                                    Texto { id: tecla; anchors.centerIn: parent; text: mo.f.atajo || ""; font.pixelSize: Math.round(10 * Estilo.escala); font.family: Estilo.fuenteMono; color: Paleta.suave } } }
                            Item { implicitHeight: 10 }      // (spare space goes at the bottom: titles in a row line up)
                            Texto { text: mo.f.t; font.weight: Font.DemiBold; font.pixelSize: Math.round(15 * Estilo.escala); color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : Paleta.texto; Layout.fillWidth: true; elide: Text.ElideRight }
                            Texto { text: mo.f.sub; font.pixelSize: Estilo.textoPeq; color: mo.f.activo ? Estilo.sobreTono(mo.tonoI) : Paleta.suave; Layout.fillWidth: true
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                // examples always reserve 2 lines so titles in the same row stay aligned
                                Layout.minimumHeight: mo.f.dosLineas ? fontMetrics.height * 2 : 0
                                FontMetrics { id: fontMetrics; font.pixelSize: Estilo.textoPeq } }
                            Item { Layout.fillHeight: true }
                        }
                        MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mo.f.hacer() }
                    }
                }
            }

            // Store: community desktops (irokai tienda …); install = add to your profiles, "Ponerlo" = also apply it now
            ColumnLayout {
                visible: panel.pestana === "tienda" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                RowLayout {
                    Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                    Opciones { opciones: ["Tendencia", "Populares", "Nuevos"]; valores: ["tendencia", "populares", "nuevos"]; actual: S.Centro.tiendaOrden
                        onElegido: (v) => { S.Centro.tiendaOrden = v; S.Centro.cargarTienda() } }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.velo(0.07)
                        TextInput { id: buscaTienda; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                            color: Paleta.texto; font.family: Estilo.fuente; clip: true
                            onAccepted: { S.Centro.tiendaBusca = text.trim(); S.Centro.cargarTienda() }
                            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: "Buscar: oscuro, minimal, anime… (Enter)"; color: Paleta.suave } }
                    }
                    Boton { icono: S.Centro.tiendaCargando ? "󰔟" : "󰑐"; onPulsado: S.Centro.cargarTienda() }
                }
                // trying one: 30 s and it goes back to your desktop on its own, unless you keep it
                Rectangle {
                    visible: !!S.Centro.d.probando; Layout.fillWidth: true; implicitHeight: 44; radius: Math.round(14 * Estilo.radio / 18); color: Paleta.alfa(Paleta.acento, 0.18)
                    RowLayout { anchors.fill: parent; anchors.margins: 8; spacing: Math.round(10 * Estilo.aire)
                        Texto { text: "Estás probando un escritorio de la tienda: en unos segundos vuelves al tuyo."; Layout.fillWidth: true; elide: Text.ElideRight }
                        Boton { texto: "Quedármelo"; activo: true; onPulsado: S.Centro.orden(["tienda", "quedar"]) } }
                }
                // Empty state: loading / offline / not open yet / search with no results / no desktops, each with a way out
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
                    Texto { Layout.alignment: Qt.AlignHCenter; font.pixelSize: Math.round(17 * Estilo.escala); font.bold: true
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
                    // (without the store there was nothing else to do here; example desktops always work, offline too)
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
                                    // ♥ once: marked immediately (the server only counts one per machine)
                                    Boton { icono: parent.parent.gusta ? "󰣐" : "󰋕"; activo: parent.parent.gusta; implicitHeight: 28; implicitWidth: 30
                                        onPulsado: if (!parent.parent.gusta) { S.Centro.tiendaMeGusta = Object.assign({}, S.Centro.tiendaMeGusta, { [pre.modelData.id]: true })
                                                                                S.Centro.orden(["tienda", "megusta", pre.modelData.id]) } } }
                            }
                        }
                    }
                }
            }
            // Command output (diagnostics, apps…)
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
