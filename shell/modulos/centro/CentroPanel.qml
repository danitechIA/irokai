import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../compositor"
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S
import "../imagenes"
import "Filas.js" as F

// Irokai Centre (Super+M): all of Irokai without a terminal. A search box that looks through every tab at once.
Panel {
    id: panel
    nombre: "centro"
    alEscapar: () => { if (!selectorFoto) return false; elegirFotoVista.escapar(); return true }
    desde: "centro"; oscurecer: 0.4; duraEntrada: Estilo.normal; duraSalida: Estilo.rapido      // (opened all day long: brisk)
    ancho: Math.min(1100, screen.width - 100); alto: Math.min(780, screen.height - 120)
    property string pestana: "inicio"
    onPestanaChanged: { rumbo(); cambioPestana.restart(); entradaAnimada(); if (pestanas.some(p => p[0] === pestana)) S.Centro.ultimaPestana = pestana }
    // Changing tab: the content comes in from the side you are heading to (below when going down the sidebar). The title, the search box
    // and the close button stay put: fading them too made the whole panel blink on every tab
    property int sitio: 0
    property int sentido: 1
    property real entraTab: 1
    readonly property real corre: 16 * sentido * (1 - entraTab)
    NumberAnimation { id: cambioPestana; target: panel; property: "entraTab"; from: 0; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
    function rumbo() { const i = pestanas.findIndex(p => p[0] === pestana); if (i < 0) return; sentido = i < sitio ? -1 : 1; sitio = i }
    property string busca: ""
    property bool selectorFoto: false
    Process { id: procFoto; onExited: S.Irokai.refrescarCara() }
    // [id, icon, name, group it opens]: what you see · how the computer behaves · desktops
    readonly property string nombreUsuario: { const u = Quickshell.env("USER") || ""; return u ? u.charAt(0).toUpperCase() + u.slice(1) : "" }
    readonly property var pestanas: [["inicio", "󰋜", Idioma.t("Inicio")],
        ["usuario", "󰀄", (Ajustes.a.usuarioNombre && nombreUsuario) ? nombreUsuario : Idioma.t("Usuario")],
        ["apariencia", "󰏘", Idioma.t("Colores"), Idioma.t("Aspecto")], ["diseno", "󰢡", Idioma.t("Diseño")], ["barra", "󰕮", Idioma.t("Barra y dock")], ["widgets", "󰜬", "Widgets"], ["movimiento", "󰓅", Idioma.t("Movimiento")],
        ["avisos", "󰂚", Idioma.t("Avisos y volumen"), Idioma.t("Sistema")], ["pantalla", "󰍹", Idioma.t("Pantalla y bloqueo")], ["arranque", "󰀻", Idioma.t("Apps y arranque")], ["atajos", "󰌌", Idioma.t("Atajos")], ["ajustes", "󰒓", Idioma.t("Ajustes")],
        ["perfiles", "󰆓", Idioma.t("Perfiles"), Idioma.t("Escritorios")], ["tienda", "󰓜", Idioma.t("Tienda")]]
    onAbriendo: {
        selectorFoto = false
        S.Centro.cargar(); busca = ""; buscador.text = ""; entradaAnimada()
        let a = Paneles.argumento
        // "widgets:N": the Widgets tab with widget N already expanded (the ⚙ button in edit mode)
        const mw = /^widgets:(\d+)$/.exec(a || ""); abrirPuesto = mw ? "PUESTO " + (parseInt(mw[1]) + 1) : ""; bajando = mw ? 25 : 0; if (mw) a = "widgets"
        // no tab requested: the last one you used (as on macOS); otherwise that one
        pestana = !a ? (S.Centro.ultimaPestana || "inicio")
            : pestanas.some(p => p[0] === a) || a === "bienvenida" || a === "salida" || a === "editor" ? a : (a === "esteticas" || a === "estetica" ? "apariencia" : a === "pantallas" ? "ajustes" : a === "diagnostico" ? "salida" : "inicio")
        if (a === "diagnostico") S.Centro.ver(Idioma.t("Diagnóstico"), ["diagnostico"])
        // "buscar:luz nocturna" (from the launcher): the search box already filled in
        if (/^buscar:/.test(Paneles.argumento || "")) { buscador.text = Paneles.argumento.slice(7); pestana = S.Centro.ultimaPestana || "inicio" }
        if (pestana === "arranque") { S.Centro.cargarArranque(); S.Centro.cargarApps() }
        if (pestana === "tienda") S.Centro.cargarTienda()
        if (pestana === "editor") S.Centro.cargarEditor("")
        caja.forceActiveFocus()
    }
    readonly property alias bienvenida: bienvenida
    // 1234 → "1,2 k", 99999 → "100 k", 2500000 → "2,5 M"
    function corto(n) {
        const f = (x) => (x >= 10 ? Math.round(x) : Math.round(x * 10) / 10).toString().replace(".", Idioma.ingles ? "." : ",")
        return n >= 1e6 ? f(n / 1e6) + " M" : n >= 1000 ? f(n / 1000) + " k" : "" + n
    }   // (to draw each step in tests: dev/render.sh)
    // Actions used by the rows
    readonly property var acc: ({
        irA: (p) => { panel.pestana = p; panel.busca = ""; buscador.text = ""; if (p === "arranque") { S.Centro.cargarArranque(); S.Centro.cargarApps() } if (p === "tienda") S.Centro.cargarTienda(); if (p === "editor") S.Centro.cargarEditor("") },
        panel: (n, arg) => Paneles.abrir(n, arg),
        elegirFoto: () => { panel.selectorFoto = true; elegirFotoVista.reiniciar() },
        recortarRuta: (v) => elegirFotoVista.abrirRuta(v),
        terminal: (args) => { if (panel.prueba) { panel.registro.push("terminal " + args.join(" ")); return }; Paneles.cerrar(); S.Irokai.enTerminal(args) },
        irokai: (args, cerrar) => { if (cerrar) Paneles.cerrar(); S.Irokai.ejecutar(args) },
        quitarFoto: () => { procFoto.command = ["sh", "-c", 'gio trash "$1" 2>/dev/null || mv -f "$1" "$1.anterior"', "sh", S.Irokai.rutaCara];   // (to the trash: it may be the only copy)
            procFoto.running = true },
        ejecutar: (cmd, cerrar) => { if (cerrar) Paneles.cerrar(); Quickshell.execDetached(cmd) },
        ver: (t, args) => { panel.pestana = "salida"; S.Centro.ver(t, args) },
        cerrar: () => Paneles.cerrar(),
        hyprland: Escena.hyprland, motor: Escena.motor,
        entrada: ["hyprland", "sway", "niri"].indexOf(Escena.motor) >= 0,
        home: Quickshell.env("HOME"),
        pantallas: Quickshell.screens.map(x => x.name),
        enfocada: Escena.focusedMonitor ? Escena.focusedMonitor.name : ""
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
            panel.hechas = panel.visibles.length       // (heights are only final once every row is there)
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
        function deEntrada(n: int): void { panel.deEntrada = n }      // rows built before the rest (to compare: 9999 = all at once)
        // how long (ms) computing every row and switching tabs takes, inside the desktop (dev/rendimiento.py)
        function tiempos(pest: string): string {
            let t = Date.now(); for (let i = 0; i < 5; i++) F.filas(S.Centro, Ajustes, acc, S); const filas = (Date.now() - t) / 5
            t = Date.now(); panel.pestana = pest; const cambiar = Date.now() - t
            return JSON.stringify({ filas: filas, cambiar: cambiar, n: panel.todas.length, visibles: panel.visibles.length })
        }
    }
    readonly property var visibles: {
        const q = S.Apps.plano(busca.trim())
        if (q) return F.busqueda(todas, q, Idioma.t)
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
    // …and brought into view: it opened below the fold and the tab looked like any other day. The rows above are built over
    // the next frames, so it follows the section for a second and a half; touching the list or changing tab stops it
    property int bajando: 0
    Timer {
        interval: 60; repeat: true; running: panel.bajando > 0
        onTriggered: {
            panel.bajando--
            if (panel.pestana !== "widgets" || panel.busca || lista.moving) { panel.bajando = 0; return }
            for (const it of secs.children) if (it.modelData === panel.abrirPuesto) { lista.contentY = Math.max(0, Math.min(it.y, lista.contentHeight - lista.height)); return }
        }
    }
    function plegable(sec) { return sec.indexOf("PUESTO ") === 0 && !busca }
    function alternarSeccion(sec) { const n = Object.assign({}, abiertas); n[sec] = !n[sec]; abiertas = n }
    property var porSeccion: ({})
    // What fits on screen is built first; the rest, a few rows per frame once the tab has finished coming in. All at once it
    // was one long frame in the middle of the animation: ~1 ms per row, 119 ms in Bar and dock
    property int deEntrada: 14
    property int hechas: deEntrada
    property var desde0: ({})          // how many rows there are above each section
    property string vista: ""
    Timer { interval: 16; repeat: true; running: panel.visible && panel.entraTab >= 1 && panel.hechas < panel.visibles.length; onTriggered: panel.hechas += 4 }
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
        const d0 = {}; let n = 0
        for (const sec of ss) { d0[sec] = n; n += ps[sec].length }
        const v = busca ? "?" : pestana                      // (typing goes on with the rows it has)
        if (v !== vista) { vista = v; hechas = deEntrada }
        desde0 = d0; firma = f; porSeccion = ps
        if (ss.join("\n") !== secciones.join("\n")) secciones = ss
    }
    // entry animations (rows cascading in) only when you open the Centre, change tab or search: never because a
    // button you pressed made a row appear (that "refresh" moved the whole menu under the pointer)
    property bool animarEntrada: true
    function entradaAnimada() { animarEntrada = true; finEntrada.restart() }
    Timer { id: finEntrada; interval: 900; onTriggered: panel.animarEntrada = false }
    onBuscaChanged: { entradaAnimada(); if (busca && !S.Centro.predeterminadas.length) S.Centro.cargarApps() }   // (so the search finds them too)
    onMapaChanged: reordenar()
    Component.onCompleted: reordenar()
    caja.Keys.onPressed: (k) => {
        if (selectorFoto) { elegirFotoVista.Keys.pressed(k); k.accepted = true; return }
        if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier) && !buscador.activeFocus) { if (S.Centro.paletaAnterior && pestana === "apariencia") S.Centro.deshacerPaleta(); else Ajustes.deshacer(); k.accepted = true; return }
        if (k.key === Qt.Key_Escape) { if (busca) { buscador.text = "" } else Paneles.cerrar(); k.accepted = true; return }
        const paso = !(k.modifiers & Qt.ControlModifier) ? 0 : k.key === Qt.Key_Backtab || k.key === Qt.Key_PageUp ? -1 : k.key === Qt.Key_Tab || k.key === Qt.Key_PageDown ? 1 : 0
        if (paso) {
            // (through irA: Apps and Store read their lists on the way in)
            const i = pestanas.findIndex(p => p[0] === pestana); acc.irA(pestanas[(i + paso + pestanas.length) % pestanas.length][0]); k.accepted = true; return }
        // the list without a mouse
        const vista = pestana === "tienda" && !busca ? rejillaTienda : pestana === "salida" && !busca ? flickSalida : lista
        const salto = ({ [Qt.Key_Down]: 90, [Qt.Key_Up]: -90, [Qt.Key_PageDown]: vista.height * 0.85, [Qt.Key_PageUp]: -vista.height * 0.85, [Qt.Key_Home]: -1e6, [Qt.Key_End]: 1e6 })[k.key]
        if (salto && !buscador.activeFocus) { vista.contentY = Math.max(0, Math.min(Math.max(0, vista.contentHeight - vista.height), vista.contentY + salto)); k.accepted = true; return }
        if (k.key === Qt.Key_F && (k.modifiers & Qt.ControlModifier)) { buscador.forceActiveFocus(); buscador.selectAll(); k.accepted = true; return }
        // (Ctrl+letter carries an invisible control character: it got into the search and nothing was ever found)
        if (/^[^\s\x00-\x1f\x7f]/.test(k.text) && !buscador.activeFocus) { buscador.forceActiveFocus(); buscador.text += k.text; k.accepted = true }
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
                // on short screens (768 px) tabs shrink (down to 26 px: 13 of them on a 720 px screen) so they all fit; otherwise "Perfiles" and
                // "Tienda" ended up hidden behind "Diagnóstico" with no hint that there was more
                readonly property int altoTab: Math.max(26, Math.min(38, Math.floor((height - 64 - 3 * altoGrupo) / Math.max(1, panel.pestanas.length)) - 2))
                readonly property int altoGrupo: Math.round(26 * Estilo.escala)
                x: 14; y: 14; width: parent.width - 28; height: parent.height - 28 - 48
                contentHeight: lateral.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
            // the selection is one pill that glides to the tab you pick (as on macOS), not a colour that jumps
            Rectangle {
                id: pildora
                readonly property Item destino: lateral.tabActiva
                visible: !!destino && !panel.busca
                x: 0; width: lateral.width - 10; height: flickLateral.altoTab
                y: destino ? destino.y + destino.altoRotulo : 0
                radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.alfa(Paleta.acento, 0.18)
                border.width: 1; border.color: Paleta.alfa(Paleta.acento, 0.22)
                Behavior on y { enabled: panel.progreso >= 1; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaNormal } }
            }
            Column {
                id: lateral; width: parent.width; spacing: 2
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
                        readonly property int altoRotulo: modelData[3] ? flickLateral.altoGrupo : 0
                        width: parent.width; height: flickLateral.altoTab + altoRotulo
                        Texto { visible: !!tab.modelData[3]; x: 12; y: tab.altoRotulo - implicitHeight - 4; text: tab.modelData[3] || ""; color: Paleta.alfa(Paleta.suave, 0.75); font.pixelSize: Math.round(11 * Estilo.escala); font.weight: Font.DemiBold }
                        Item { y: tab.altoRotulo; width: parent.width; height: flickLateral.altoTab
                        Rectangle { anchors.fill: parent; anchors.rightMargin: 10; radius: Math.round(12 * Estilo.radioPeq / 12)
                            color: zt.containsMouse && !tab.activa ? Paleta.velo(0.06) : "transparent"
                            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                        Row {
                            // the tab under the pointer leans in a little; pressed, it sinks
                            x: 12 + (zt.containsMouse && !tab.activa ? 3 : 0); anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                            Behavior on x { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                            scale: zt.pressed ? 0.97 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                            Item {
                                id: icTab; width: Math.max(icTabIcono.implicitWidth, Math.round(16 * 1.25)); height: 20; anchors.verticalCenter: parent.verticalCenter
                                readonly property bool conAvatar: tab.modelData[0] === "usuario" && Ajustes.a.usuarioFotoBarra && S.Irokai.caraUrl !== ""
                                Avatar { visible: icTab.conAvatar; anchors.centerIn: parent; tam: 20; fuente: S.Irokai.caraUrl; inicial: S.Irokai.inicial }
                                Icono { id: icTabIcono; visible: !icTab.conAvatar; anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tab.modelData[1]; tam: 16; color: tab.activa ? Paleta.acento : Paleta.suave }
                            }
                            Texto { width: Math.min(implicitWidth, tab.width - 12 - icTab.width - 12 - 14); elide: Text.ElideRight; text: tab.modelData[2]; font.weight: tab.activa ? Font.DemiBold : Font.Normal; color: tab.activa ? Paleta.texto : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: zt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.acc.irA(tab.modelData[0]) }
                        }
                    }
                }
            }
            }
            // still more below (large font on a short screen): say so
            Icono { visible: flickLateral.contentHeight - flickLateral.height - flickLateral.contentY > 12; anchors.horizontalCenter: parent.horizontalCenter; y: flickLateral.y + flickLateral.height - 8; text: "󰅀"; tam: 14; color: Paleta.suave }
            Boton { x: 14; width: parent.width - 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                icono: "󰒡"; texto: Idioma.t("Diagnóstico"); onPulsado: panel.acc.ver(Idioma.t("Diagnóstico"), ["diagnostico"]); izquierda: true }
        }
        // ── Body ──
        ColumnLayout {
            id: cuerpo
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 18; spacing: Math.round(14 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ColumnLayout {
                    spacing: 0; Layout.fillWidth: true
                    Texto { Layout.fillWidth: true; elide: Text.ElideRight      // (fills the row: a nested layout with nothing that fills is only as wide as its text, and the search box sat next to it, moving with each tab)
                        text: (panel.busca ? Idioma.t("Resultados") : (panel.pestana === "usuario" && Ajustes.a.usuarioNombre && panel.nombreUsuario) ? panel.nombreUsuario + " · " + Idioma.t("Usuario") : (panel.pestanas.find(p => p[0] === panel.pestana) || ["", "", panel.pestana === "salida" ? S.Centro.salidaTitulo : panel.pestana === "editor" ? ((S.Centro.editor && S.Centro.editor.valores.NOMBRE) ? Idioma.t("Editar «") + S.Centro.editor.valores.NOMBRE + "»" : Idioma.t("Editar la estética")) : Idioma.t("Bienvenida")])[2])
                        font.pixelSize: Math.round(26 * Estilo.escala); font.weight: Font.Bold }
                }
                Item {
                    Layout.preferredWidth: 300; height: 36
                    Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.velo(0.07); border.width: 1; border.color: buscador.activeFocus ? Paleta.alfa(Paleta.acento, 0.7) : Paleta.velo(0.08) }
                    Icono { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; color: Paleta.suave }
                    TextInput { id: buscador; anchors.fill: parent; anchors.leftMargin: 40; anchors.rightMargin: 14; verticalAlignment: TextInput.AlignVCenter
                        color: Paleta.texto; font.family: Estilo.fuente; clip: true; onTextChanged: panel.busca = text
                        Keys.onEscapePressed: { if (text) text = ""; else Paneles.cerrar() }
                        Texto { visible: !parent.text; text: Idioma.t("Buscar: color, dock, sonido…"); color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
                }
                Boton { icono: "󰅖"; onPulsado: Paneles.cerrar() }
            }

            // Home: current state + new version notice
            RowLayout {
                opacity: panel.entraTab; transform: Translate { y: panel.corre }
                visible: panel.pestana === "inicio" && !panel.busca; Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                ClippingRectangle {
                    Layout.fillWidth: true; implicitHeight: Math.round(104 * Math.max(1, Estilo.escala)); radius: Math.round(20 * Estilo.radio / 18); color: Paleta.capa
                    // the current wallpaper, with a gradient in the look's colour so text on top is readable
                    Image { anchors.fill: parent; source: S.Fondo.actual ? S.Irokai.url(S.Fondo.actual) : ""; fillMode: Image.PreserveAspectCrop
                        asynchronous: true; sourceSize: Qt.size(900, 300); cache: false }
                    Rectangle { anchors.fill: parent
                        gradient: Gradient { orientation: Gradient.Horizontal
                            // solid under the text and only then clears (with a manga page behind, the letters got lost in the dots)
                            GradientStop { position: 0; color: Paleta.alfa(Paleta.negro, 0.97) }
                            GradientStop { position: 0.42; color: Paleta.alfa(Paleta.negro, 0.9) }
                            GradientStop { position: 0.75; color: Paleta.alfa(Paleta.negro, 0.35) }
                            GradientStop { position: 1; color: Paleta.alfa(Paleta.negro, 0.1) } } }

                    RowLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 16
                        ColumnLayout {
                            spacing: 2; Layout.fillWidth: true
                            Texto { text: Idioma.t("Ahora  ·  Irokai 3 beta: puede contener errores"); font.pixelSize: Estilo.textoPeq; color: Paleta.alfa(Paleta.texto, 0.7); elide: Text.ElideRight; Layout.fillWidth: true }
                            Texto { text: [S.Centro.d.nombreEst, Estilo.mayus(S.Centro.d.fondo || "")].filter(Boolean).join("  ·  ") || Idioma.t("Tu escritorio"); font.bold: true; font.pixelSize: Math.round(20 * Estilo.escala); color: Paleta.texto; elide: Text.ElideRight; Layout.fillWidth: true }
                            Texto { text: Idioma.t("Modo ") + Idioma.t(S.Centro.d.modo || "normal") + Idioma.t(" · efectos ") + Idioma.t(S.Centro.d.nivel || "auto") + (parseInt(S.Centro.d.hz) ? " · " + S.Centro.d.hz + " Hz" : ""); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                        }
                        Boton { icono: "󰒝"; texto: Idioma.t("Fondo al azar"); onPulsado: S.Irokai.ejecutar(["fondo", "aleatorio"])
                            // its own backing: it sits on the clear end of the picture, whatever its colour
                            Rectangle { z: -1; anchors.fill: parent; radius: Math.min(12, height / 2); color: Paleta.alfa(Paleta.negro, 0.85) } }
                    }
                }
                Rectangle {
                    visible: !!S.Centro.d.actualizacion; implicitWidth: 380; implicitHeight: 74; radius: Estilo.radio; color: Paleta.alfa(Paleta.terciario, 0.2); border.width: 1; border.color: Paleta.terciario
                    RowLayout { anchors.fill: parent; anchors.margins: 12
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Texto { text: "Irokai " + S.Centro.d.actualizacion + Idioma.t(" disponible"); font.bold: true }
                            Texto { text: Idioma.t("Si algo fallara, vuelve sola atrás"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                        Boton { icono: "󰇚"; texto: Idioma.t("Actualizar ahora"); activo: true; onPulsado: panel.acc.terminal(["actualizar", "comprobar"]) } }   // same words as the login reminder
                }
            }

            Bienvenida {
                id: bienvenida
                opacity: panel.entraTab; transform: Translate { y: panel.corre }
                visible: panel.pestana === "bienvenida" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true
                onTerminar: panel.acc.irA("inicio")
            }
            // Row list (or tiles on Home), grouped by section
            Flickable {
                id: lista
                opacity: panel.entraTab; transform: Translate { y: panel.corre }
                visible: (panel.pestana !== "salida" && panel.pestana !== "bienvenida" && panel.pestana !== "tienda") || panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; contentHeight: secs.implicitHeight
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: secs; width: lista.width - 12; spacing: 22
                    Repeater {
                        // (ScriptModel, here and below: only the rows that come or go. A plain list rebuilt whole sections on every key of the search)
                        model: ScriptModel { values: panel.secciones }
                        ColumnLayout {
                            id: sec
                            required property string modelData
                            required property int index
                            readonly property bool plegada: panel.plegable(modelData) && !panel.abiertas[modelData] && !(panel.abrirPuesto && modelData === panel.abrirPuesto)
                            readonly property var todas: panel.porSeccion[modelData] || []
                            readonly property var claves: plegada ? todas.slice(0, 1) : todas
                            readonly property var primera: todas.length ? panel.mapa[todas[0]] : null
                            // "ASPECTO 美" → title and kanji
                            readonly property var partes: Idioma.t(modelData).match(/^(.*?)\s*([\u3000-\u9fff]+)?$/)
                            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Seccion { Layout.fillWidth: true; titulo: sec.partes[1]; kanji: sec.partes[2] || ""; tono: sec.index
                                Boton { visible: panel.plegable(sec.modelData); implicitHeight: 24
                                    icono: sec.plegada ? "󰅀" : "󰅃"; texto: sec.plegada ? Idioma.t("Opciones (") + (sec.todas.length - 1) + ")" : Idioma.t("Plegar")
                                    onPulsado: panel.alternarSeccion(sec.modelData) } }
                            GridLayout {
                                readonly property bool enMosaico: !!sec.primera && (sec.primera.tipo === "mosaico" || sec.primera.tipo === "perfil")
                                // 5 tiles: five columns, not four and one left alone below
                                Layout.fillWidth: true; columns: !enMosaico ? 1 : sec.primera.tipo === "perfil" ? 3 : sec.claves.length === 5 && !sec.primera.mini && !sec.primera.muestras ? 5 : 4; columnSpacing: Math.round(10 * Estilo.aire); rowSpacing: enMosaico ? columnSpacing : 2
                                Repeater {
                                    model: ScriptModel { values: sec.claves }
                                    Loader {
                                        // (saved desktops: a third of the width each, also when there is only one)
                                        Layout.maximumWidth: datos && datos.tipo === "perfil" ? (sec.width - 20 * Estilo.aire) / 3 : Number.POSITIVE_INFINITY
                                        required property string modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        // tiles in a row are all the same height and top-aligned (if one wrapped to two lines, the others ended up
                                        // lower and out of place)
                                        Layout.fillHeight: datos.tipo === "mosaico"; Layout.alignment: Qt.AlignTop
                                        property var datos: panel.mapa[modelData] || ({})
                                        sourceComponent: datos.tipo === "mosaico" ? mosaico : datos.tipo === "perfil" ? perfil : datos.tipo === "editorColores" ? editorCol : datos.tipo === "uso" ? uso : datos.tipo === "muestraFondo" ? muestraFondo : fila
                                        // what's visible on open is built now; the rest over the following frames. The Bar tab
                                        // (70 rows) froze the main thread for ~240 ms on open (dev/rendimiento.py)
                                        asynchronous: !(sec.index === 0 && index < 8)
                                        // (once built it stays, whatever moves above it)
                                        property bool tocaYa: false
                                        readonly property bool toca: (panel.desde0[sec.modelData] || 0) + index < panel.hechas
                                        onTocaChanged: if (toca) tocaYa = true
                                        Component.onCompleted: if (toca) tocaYa = true
                                        active: tocaYa
                                        readonly property bool primera: index === 0
                                        readonly property bool ultima: index === sec.claves.length - 1
                                        property int tono: sec.index
                                        property int orden: sec.index * 3 + index
                                    }
                                }
                            }
                        }
                    }
                    Texto { visible: panel.visibles.length === 0 && panel.busca; text: Idioma.t("Nada coincide con «") + panel.busca + Idioma.t("». Prueba: color, barra, dock, fondo, sonido…"); color: Paleta.suave }
                    Texto { visible: panel.visibles.length === 0 && !panel.busca; text: panel.pestana === "arranque" ? Idioma.t("Cargando lo que se abre al entrar…")
                        // (no look set, e.g. right after installing, showed "Editar «»" and "Muy pronto aquí.")
                        : panel.pestana === "editor" ? (S.Centro.editorPendiente || !S.Centro.editorId ? Idioma.t("Aún no hay ninguna estética puesta: elige una en «Estética» o pon un fondo (Super+N) y luego la editas aquí.") : Idioma.t("Cargando la estética…"))
                        : Idioma.t("Aquí no hay nada todavía."); color: Paleta.suave }
                }
            }
            Component { id: editorCol; EditorColores { property var f: parent ? parent.datos : ({}); roles: f.roles || []
                onAplicar: (p) => f.aplicar(p); onCuentagotas: (k) => f.cuentagotas(k); onGuardar: (n) => f.guardar(n); onDescartar: f.descartar(); onRetocar: (c) => f.retocar(c) } }
            Component { id: perfil; TarjetaPerfil { f: parent ? parent.datos : ({}); tono: parent ? parent.tono : 0 } }
            Component { id: muestraFondo; MuestraFondo { tinte: Estilo.tono(parent ? parent.tono : 0) } }
            Component { id: uso; UsoFila { tinte: Estilo.tono(parent ? parent.tono : 0) } }
            Component { id: fila; Fila { primera: parent ? parent.primera : true; ultima: parent ? parent.ultima : true; f: parent ? parent.datos : ({}); tono: parent ? parent.tono : 0; orden: parent ? parent.orden : 0; animar: panel.animarEntrada && orden < 14 } }
            Component {
                id: mosaico
                // Home tile: tinted with the section's tone, a seal with the icon, the shortcut "key"; lifts on hover
                Item {
                    id: mo
                    readonly property var f: parent ? parent.datos : ({})
                    readonly property int tonoI: parent ? parent.tono : 0
                    readonly property color t: Estilo.tono(tonoI)
                    readonly property bool encima: zm.containsMouse
                    // a tile that already shows what it does (a small desktop, a palette) needs no icon, and when chosen gets an outline
                    // instead of being flooded with colour, which hid the very colours you were choosing
                    readonly property bool dibujo: !!f.mini || (!!f.muestras && f.muestras.length >= 8)
                    readonly property bool lleno: !!f.activo && !dibujo
                    // the description can take 2 lines ("Reloj, calendario con tus even…" was being cut)
                    implicitHeight: Math.max(104, colMo.implicitHeight + 24)
                    Component.onCompleted: if (panel.animarEntrada && (!parent || parent.orden < 14)) { opacity = 0; aparece.start() }     // (not a binding: see Fila.qml)
                    SequentialAnimation { id: aparece
                        PauseAnimation { duration: Ajustes.a.listasCascada ? Math.max(0, Math.min(mo.parent ? mo.parent.orden : 0, 10)) * 12 : 0 }
                        NumberAnimation { target: mo; property: "opacity"; to: 1; duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                    Item {
                        width: parent.width; height: parent.height
                        y: mo.encima ? -3 : 0
                        Behavior on y { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                        scale: zm.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                        Chaflan { anchors.fill: parent; corte: 14
                            relleno: mo.f.activo ? (mo.dibujo ? Paleta.alfa(mo.t, 0.16) : mo.t) : mo.encima ? Paleta.velo(0.1) : Paleta.velo(0.045)
                            borde: mo.f.activo && mo.dibujo ? mo.t : Paleta.velo(mo.encima ? 0.16 : 0.07); brillo: mo.encima }
                        ColumnLayout {
                            id: colMo
                            anchors.fill: parent; anchors.margins: 12; spacing: 2
                            // looks and example desktops: what they look like, drawn (bar, frame, dock, widgets)
                            MiniEscritorio { visible: !!mo.f.mini; Layout.fillWidth: true; Layout.preferredHeight: visible ? implicitHeight : 0; Layout.bottomMargin: visible ? 8 : 0
                                aj: mo.f.mini ? mo.f.mini.aj : ({}); colores: mo.f.mini ? mo.f.mini.colores : []; widgets: mo.f.mini ? mo.f.mini.widgets : [] }
                            // palettes: what the colours look like (surface with "Aa" in its text colour, accent dots, and every colour in a strip)
                            Item { id: muestra; visible: !!mo.f.muestras && mo.f.muestras.length >= 8; Layout.fillWidth: true; Layout.preferredHeight: visible ? 74 : 0; Layout.bottomMargin: visible ? 8 : 0
                                readonly property var m: mo.f.muestras || []
                                Rectangle { anchors.fill: parent; anchors.bottomMargin: 16; radius: Math.round(10 * Estilo.radioPeq / 12); color: muestra.m[0] || "transparent"
                                    border.width: 1; border.color: muestra.m[7] || "transparent"
                                    Rectangle { x: 8; y: 8; width: parent.width * 0.42; height: parent.height - 16; radius: 6; color: muestra.m[1] || "transparent"
                                        Text { anchors.centerIn: parent; text: "Aa"; font.pixelSize: 17; font.weight: Font.DemiBold; color: muestra.m[2] || "white" } }
                                    Row { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                                        Repeater { model: [3, 4, 5, 6]
                                            Rectangle { required property int modelData; width: 14; height: 14; radius: 7; color: muestra.m[modelData] || "transparent" } } } }
                                Row { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 10
                                    Repeater { model: 8
                                        Rectangle { required property int index; width: muestra.width / 8; height: 10; color: muestra.m[index] || "transparent"
                                            radius: index === 0 || index === 7 ? 3 : 0 } } } }
                            RowLayout { Layout.fillWidth: true; visible: !mo.dibujo
                                Item { implicitWidth: 34; implicitHeight: 34
                                    Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.alfa(mo.t, mo.encima ? 0.3 : 0.18) }
                                    Icono { anchors.centerIn: parent; text: mo.f.i; tam: 18; color: mo.lleno ? Estilo.sobreTono(mo.tonoI) : mo.t } }
                                Item { Layout.fillWidth: true }
                                Rectangle { implicitWidth: Math.min(tecla.implicitWidth + 10, mo.width - 68); implicitHeight: 18      // (wider than its card, it pushed the title out too)
                                    // on a small screen there's no room for a long one: hidden rather than spilling over (it's in Atajos too)
                                    visible: !!mo.f.atajo && mo.f.atajo.length * tecla.font.pixelSize * 0.6 * 0.8 <= mo.width - 76
                                    radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.velo(0.06); border.width: 0
                                    Texto { id: tecla; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 8); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7; text: mo.f.atajo || ""; font.pixelSize: Math.round(10 * Estilo.escala); font.family: Estilo.fuenteMono; color: Paleta.suave } } }
                            Item { visible: !mo.dibujo; implicitHeight: 10 }      // (spare space goes at the bottom: titles in a row line up)
                            Texto { text: Idioma.t(mo.f.t); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; font.weight: Font.DemiBold; font.pixelSize: Math.round(15 * Estilo.escala); color: mo.lleno ? Estilo.sobreTono(mo.tonoI) : Paleta.texto; Layout.fillWidth: true; elide: Text.ElideRight }
                            Texto { text: Idioma.t(mo.f.sub); visible: text !== ""; font.pixelSize: Estilo.textoPeq; color: mo.lleno ? Estilo.sobreTono(mo.tonoI) : Paleta.suave; Layout.fillWidth: true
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
                opacity: panel.entraTab; transform: Translate { y: panel.corre }
                visible: panel.pestana === "tienda" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                RowLayout {
                    Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                    Opciones { opciones: [Idioma.t("Tendencia"), Idioma.t("Populares"), Idioma.t("Nuevos")]; valores: ["tendencia", "populares", "nuevos"]; actual: S.Centro.tiendaOrden
                        onElegido: (v) => { S.Centro.tiendaOrden = v; S.Centro.cargarTienda() } }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.velo(0.07)
                        TextInput { id: buscaTienda; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                            color: Paleta.texto; font.family: Estilo.fuente; clip: true
                            onAccepted: { S.Centro.tiendaBusca = text.trim(); S.Centro.cargarTienda() }
                            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: Idioma.t("Buscar: oscuro, minimal, anime… (Enter)"); color: Paleta.suave } }
                    }
                    Boton { icono: S.Centro.tiendaCargando ? "󰔟" : "󰑐"; onPulsado: S.Centro.cargarTienda() }
                }
                // trying one: 30 s and it goes back to your desktop on its own, unless you keep it
                Rectangle {
                    visible: !!S.Centro.d.probando; Layout.fillWidth: true; implicitHeight: 44; radius: Math.round(14 * Estilo.radio / 18); color: Paleta.alfa(Paleta.acento, 0.18)
                    RowLayout { anchors.fill: parent; anchors.margins: 8; spacing: Math.round(10 * Estilo.aire)
                        Texto { text: Idioma.t("Estás probando un escritorio de la tienda: en unos segundos vuelves al tuyo."); Layout.fillWidth: true; elide: Text.ElideRight }
                        Boton { texto: Idioma.t("Quedármelo"); activo: true; onPulsado: S.Centro.orden(["tienda", "quedar"]) } }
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
                        text: ({ cargando: Idioma.t("Cargando la tienda…"), red: Idioma.t("Sin conexión con la tienda"), error: vacioTienda.err,
                                 busca: Idioma.t("Nada con «") + S.Centro.tiendaBusca + "»", vacia: Idioma.t("Aún no hay escritorios") })[vacioTienda.caso] || "" }
                    Texto { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 440; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: Paleta.suave
                        visible: text !== ""
                        text: ({ red: Idioma.t("Mira que tengas internet y vuelve a intentarlo."), error: Idioma.t("Vuelve a mirar dentro de un rato."),
                                 busca: Idioma.t("Prueba con otra palabra: un color, «minimal», «anime»…"), vacia: Idioma.t("Sé el primero: sube el tuyo desde Perfiles → «Subir».") })[vacioTienda.caso] || "" }
                    Boton { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6; activo: true; visible: ["red", "error", "busca", "vacia"].indexOf(vacioTienda.caso) >= 0
                        texto: vacioTienda.caso === "busca" ? Idioma.t("Ver todos") : vacioTienda.caso === "vacia" ? Idioma.t("Ir a Perfiles") : Idioma.t("Reintentar")
                        onPulsado: {
                            if (vacioTienda.caso === "busca") { buscaTienda.text = ""; S.Centro.tiendaBusca = ""; S.Centro.cargarTienda() }
                            else if (vacioTienda.caso === "vacia") panel.acc.irA("perfiles")
                            else S.Centro.cargarTienda()
                        } }
                    // (without the store there was nothing else to do here; example desktops always work, offline too)
                    Boton { Layout.alignment: Qt.AlignHCenter; visible: vacioTienda.caso === "red" || vacioTienda.caso === "error"
                        texto: Idioma.t("Mientras, prueba un escritorio de ejemplo"); onPulsado: panel.acc.irA("perfiles") }
                }
                }
                // (with few desktops the shop was a big gap that never said how to add yours)
                Rectangle {
                    visible: vacioTienda.caso === "" && !S.Centro.tiendaBusca; Layout.fillWidth: true; implicitHeight: 48; radius: Math.round(14 * Estilo.radio / 18); color: Paleta.velo(0.05)
                    RowLayout { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 8; spacing: Math.round(10 * Estilo.aire)
                        Icono { text: "󰕒"; tam: 18; color: Paleta.acento }
                        Texto { text: Idioma.t("¿Te gusta cómo te ha quedado el tuyo? Guárdalo en Perfiles y súbelo desde ahí."); Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave }
                        Boton { texto: Idioma.t("Subir el mío"); implicitHeight: 32; onPulsado: panel.acc.irA("perfiles") } }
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
                                Texto { text: Idioma.t("por ") + (pre.modelData.autor || Idioma.t("Anónimo")) + "  ·  ♥ " + panel.corto((pre.modelData.likes || 0) + (parent.gusta ? 1 : 0)) + "  ·  ↓ " + panel.corto(pre.modelData.descargas || 0)
                                    color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
                                RowLayout { spacing: 4; Layout.fillWidth: true
                                    Boton { texto: Idioma.t("Probar"); activo: true; implicitHeight: 28; onPulsado: S.Centro.orden(["tienda", "probar", pre.modelData.id, "30"]) }
                                    Boton { texto: Idioma.t("Ponerlo"); implicitHeight: 28; onPulsado: S.Centro.orden(["tienda", "instalar", pre.modelData.id, "--poner"]) }
                                    Item { Layout.fillWidth: true }
                                    // (no separate "save" button: «Ponerlo» already keeps it in your profiles; an unlabeled disk icon only confused)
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
                opacity: panel.entraTab; transform: Translate { y: panel.corre }
                visible: panel.pestana === "salida" && !panel.busca
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: Estilo.radio; color: Paleta.fondoBajo
                    Flickable {
                        id: flickSalida
                        anchors.fill: parent; anchors.margins: 14; clip: true; contentHeight: textoSalida.implicitHeight
                        ScrollBar.vertical: ScrollBar {}
                        Texto { id: textoSalida; width: parent.width; text: S.Centro.trabajando ? Idioma.t("Comprobando…") : S.Centro.salida; wrapMode: Text.Wrap; textFormat: Text.PlainText }
                    }
                }
                RowLayout {
                    visible: ["diagnostico", "reparar"].indexOf(S.Centro.salidaDe) >= 0 && !S.Centro.trabajando      // (by command: the title is translated)
                    Boton { icono: "󰁨"; texto: Idioma.t("Reparar"); activo: true; onPulsado: S.Centro.ver(Idioma.t("Reparar"), ["reparar"]) }
                    Boton { icono: "󰑐"; texto: Idioma.t("Comprobar otra vez"); onPulsado: S.Centro.ver(Idioma.t("Diagnóstico"), ["diagnostico"]) }
                    Boton { icono: "󰘥"; texto: Idioma.t("Pedir ayuda"); onPulsado: panel.acc.terminal(["soporte"]) }
                }
            }
        }
    }

    // Your picture picker, on top of Settings: Settings stays open around it. It comes in and goes out like a centred
    // panel (componentes/Panel.qml): same durations, curves and "How panels open" style, instant with "Al instante"
    Item {
        id: capaFoto
        anchors.fill: parent; z: 50
        visible: panel.selectorFoto || progreso > 0
        property real progreso: 0
        readonly property string estiloAnim: Ajustes.a.panelAnim
        readonly property bool conMuelle: estiloAnim === "muelle" || estiloAnim === "balanceo"
        readonly property bool mueve: estiloAnim === "deslizar" || estiloAnim === "muelle"
        readonly property real resto: 1 - progreso
        function entrar() { salidaFoto.stop(); progreso = 0; entradaFoto.restart() }
        function salir() { entradaFoto.stop(); salidaFoto.restart() }
        Connections { target: panel; function onSelectorFotoChanged() { if (panel.selectorFoto) capaFoto.entrar(); else capaFoto.salir() } }
        NumberAnimation { id: entradaFoto; target: capaFoto; property: "progreso"; to: 1
            duration: capaFoto.estiloAnim === "ninguna" ? 1 : capaFoto.conMuelle ? Math.round(Estilo.lento * 1.5) : Estilo.lento
            easing.type: capaFoto.conMuelle ? Easing.OutBack : Easing.BezierSpline; easing.overshoot: 1.6; easing.bezierCurve: Estilo.curvaEntrada }
        NumberAnimation { id: salidaFoto; target: capaFoto; property: "progreso"; to: 0; duration: capaFoto.estiloAnim === "ninguna" ? 1 : Estilo.normal
            easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaSalida }
        // backdrop: black, like the one behind every panel (a veil of the palette would lighten a light palette)
        Rectangle { anchors.fill: parent; radius: Math.round(Estilo.radio * 1.45); color: "black"; opacity: 0.45 * capaFoto.progreso }
        MouseArea { anchors.fill: parent; onClicked: (m) => m.accepted = true; onWheel: (w) => w.accepted = true }
        ElegirAvatar {
            id: elegirFotoVista
            anchors.centerIn: parent
            width: Math.min(900, parent.width - 72); height: Math.min(620, parent.height - 72)
            enabled: panel.selectorFoto
            opacity: capaFoto.progreso
            scale: capaFoto.estiloAnim === "escala" ? 0.82 + 0.18 * capaFoto.progreso : capaFoto.estiloAnim === "acercar" ? 1.14 - 0.14 * capaFoto.progreso
                : capaFoto.mueve ? 0.95 + 0.05 * capaFoto.progreso : 1
            transform: [
                Translate { y: capaFoto.estiloAnim !== "ninguna" && capaFoto.estiloAnim !== "fundido" ? 22 * capaFoto.resto * Ajustes.a.panelDesplazamiento : 0 },
                Scale { origin.x: elegirFotoVista.width / 2; origin.y: elegirFotoVista.height / 2
                    yScale: capaFoto.estiloAnim === "desplegar" ? 1 - 0.75 * capaFoto.resto : 1 },
                Rotation { origin.x: elegirFotoVista.width / 2; origin.y: elegirFotoVista.height / 2; axis { x: 1; y: 0; z: 0 }
                    angle: capaFoto.estiloAnim === "inclinar" ? -48 * capaFoto.resto : 0 },
                Rotation { origin.x: elegirFotoVista.width / 2; origin.y: 0
                    angle: capaFoto.estiloAnim === "balanceo" ? 7 * capaFoto.resto : 0 }
            ]
            onCerrar: { panel.selectorFoto = false; panel.caja.forceActiveFocus() }
            onEncontrada: panel.selectorFoto = true
        }
    }
}
