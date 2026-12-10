import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Acciones.js" as Acc
import "Calculo.js" as Calc
import "Archivos.js" as Arch
import "Clip.js" as Clip
import "Web.js" as Web
import "Tempo.js" as Tempo
import "../../nucleo/Esquema.js" as Esq

// Universal search (Super+S): apps, windows, calculator, Irokai actions, clipboard, files and web.
// >action   :clipboard   /files   =maths   ?web
Panel {
    id: panel
    nombre: "lanzador"
    // Faces (Centre → Bar → "Launcher shape"): grid (apps in a grid), spotlight (just the search box; results
    // appear below as you type, as on macOS), column (tall and narrow from the bar's side, like a start
    // menu) and drawer (rises from the bottom: a list of 57 px rows, 7 visible, with the search at the bottom, like "Riel")
    // and start (rises centred from the taskbar: search, "Anclado" in 6 columns, "Recomendado" in two columns and
    // you plus the power button at the bottom, like the start menu in "Burbujas", "Tareas" / Windows 11)
    readonly property string cara: Ajustes.a.lanzadorCara
    readonly property bool spot: cara === "spotlight"
    readonly property bool columna: cara === "columna"
    readonly property bool cajon: cara === "cajon"
    readonly property bool inicio: cara === "inicio"
    // list (rows: centred and narrow, search on top and one 40 px row per app, the selected one in primary, like "Texto")
    readonly property bool filas: cara === "lista"   // (not "lista": that's the ListView's id and would shadow it)
    // image (the wallpaper on the left with a strip of modes, and the list on the right, like "Hojas")
    readonly property bool imagen: cara === "imagen"
    readonly property bool enFilas: filas || imagen
    property bool todasInicio: false            // "All apps" inside the start menu
    readonly property bool vistaInicio: inicio && modo === "todo" && !q && !todasInicio
    // pinned: the dock's pinned apps plus, up to 3 rows, the most used; recommended: the most used ones not already there
    readonly property var ancladas: {
        if (!inicio) return []
        const r = []
        for (const id of Dock.fijadas) { const a = Apps.todas.find(x => x.id === id || x.id === id + ".desktop" || DesktopEntries.heuristicLookup(id) === x); if (a && r.indexOf(a) < 0) r.push(a) }
        const usadas = Apps.todas.slice().sort((a, b) => (Apps.uso[b.id] || 0) - (Apps.uso[a.id] || 0))
        for (const a of usadas) { if (r.length >= 18) break; if (r.indexOf(a) < 0) r.push(a) }
        return r
    }
    readonly property var recomendadas: inicio ? Apps.todas.slice().sort((a, b) => (Apps.uso[b.id] || 0) - (Apps.uso[a.id] || 0)).filter(a => ancladas.indexOf(a) < 0).slice(0, 6) : []
    readonly property bool soloBusqueda: spot && consulta === ""
    desde: columna ? (Ajustes.a.barraPosicion === "derecha" ? "derecha" : "izquierda") : cajon ? "abajo" : inicio ? (Ajustes.a.barraPosicion === "arriba" ? "arriba" : "abajo") : "centro"
    arribaFijo: spot ? 0.22 : -1
    oscurecer: spot ? 0.15 : columna ? 0.2 : cajon || inicio ? 0 : 0.3
    ancho: spot ? 700 : columna ? 420 : cajon ? 600 + 32 : inicio ? 660 : filas ? 520 : imagen ? 780 : 640
    alto: soloBusqueda ? 86 : cajon ? 7 * 57 + 54 + 12 + 32 : inicio ? 700 : filas ? 480 : imagen ? 420 : columna ? Math.max(520, (screen ? screen.height : 1080) - 2 * margen) : 520
    property string consulta: ""
    property int sel: 0
    property var archivos: []
    property string calculo: ""
    onAbriendo: { campo.text = Paneles.argumento || ""; consulta = campo.text; sel = 0; categoria = inicio ? "todas" : "frecuentes"; todasInicio = false; campo.forceActiveFocus() }
    // Grid categories (freedesktop ones that have at least one app): frequent, all, Internet, Multimedia…
    property string categoria: "frecuentes"
    readonly property var nombresCat: [["frecuentes", "Frecuentes"], ["todas", "Todas"], ["Network", "Internet"], ["AudioVideo", "Multimedia"],
        ["Game", "Juegos"], ["Development", "Programación"], ["Office", "Oficina"], ["Graphics", "Gráficos"], ["Utility", "Utilidades"],
        ["Settings", "Ajustes"], ["System", "Sistema"]]
    readonly property var categorias: nombresCat.filter(c => c[0] === "frecuentes" || c[0] === "todas" || Apps.todas.some(a => (a.categories || []).indexOf(c[0]) >= 0))
    readonly property var appsRejilla: categoria === "frecuentes" ? Apps.todas.slice().sort((a, b) => (Apps.uso[b.id] || 0) - (Apps.uso[a.id] || 0)).slice(0, 24)
        : categoria === "todas" ? Apps.todas : Apps.todas.filter(a => (a.categories || []).indexOf(categoria) >= 0)

    function modoDe(c) {
        return ({ ">": "acciones", ":": "portapapeles", "/": "archivos", "?": "web", "=": "calculo", ".": "emoji", "#": "fondos", "!": "orden" })[c.charAt(0)] || "todo"
    }
    function textoDe(c) { return modoDe(c) === "todo" ? c.trim() : c.slice(1).trim() }
    readonly property string modo: modoDe(consulta)
    readonly property string q: textoDe(consulta)

    function accion(a) {
        const o = a[3]
        if (typeof o !== "string") { Irokai.ejecutar(o); return }
        const mapa = { "@centro": () => Paneles.abrir("centro"), "@fondos": () => Paneles.abrir("fondos"), "@estetica": () => Paneles.abrir("centro", "esteticas"),
            "@portapapeles": () => { campo.text = ":"; return true }, "@atajos": () => Paneles.abrir("atajos"), "@anotar": () => Paneles.abrir("anotar"), "@vista": () => Paneles.abrir("vista"),
            "@hoy": () => Paneles.abrir("hoy"), "@sistema": () => Paneles.abrir("sistema"), "@actualizar": () => Irokai.enTerminal(["actualizar"]),
            "@diagnostico": () => Paneles.abrir("centro", "diagnostico"), "@bloquear": () => Sesion.bloquear(), "@suspender": () => Sesion.suspender(),
            "@reiniciar": () => Paneles.abrir("sesion", "reiniciar"), "@apagar": () => Paneles.abrir("sesion", "apagar"), "@salir": () => Paneles.abrir("sesion", "salir"),
            "@captura": () => Captura.editar(), "@emoji": () => { campo.text = "."; return true } }
        return mapa[o] ? mapa[o]() : false
    }

    // Emoji list (shell/datos/emoji.json, from Unicode CLDR in Spanish): read the first time "." mode is used
    property var emojis: []
    property bool quiereEmojis: false
    FileView { id: emojiArchivo; path: panel.quiereEmojis ? Quickshell.shellPath("datos/emoji.json") : ""
        onLoaded: { try { panel.emojis = JSON.parse(text()).map(x => ({ e: x[0], n: x[1], k: Apps.plano(x[1] + " " + x[2]) })) } catch (e) { panel.emojis = [] } } }
    onModoChanged: { if (modo === "emoji") quiereEmojis = true; if (modo === "fondos" && !Fondos.todos.length) Fondos.cargar() }

    readonly property var resultados: {
        const r = []
        const q = Apps.plano(panel.q)
        if (modo === "acciones" || (modo === "todo" && q.length >= 2)) {
            for (const a of Acc.lista) {
                const p = Math.max(Apps.puntuar(a[0], q), Apps.puntuar(a[1], q) * 0.8)
                if (p >= (modo === "acciones" ? 1 : 60)) r.push({ p: modo === "acciones" ? p : p - 25, titulo: a[0], sub: "Irokai", glifo: a[2], hacer: () => panel.accion(a) })
            }
        }
        if (modo === "todo") {
            // timers and alarms ("temporizador 10 min", "alarma 7:30"; Tempo.js) and the running ones
            const tm = Tempo.leer(panel.q)
            if (tm) r.push({ p: 210, titulo: tm.etiqueta, sub: "Enter para empezar · te aviso con sonido", glifo: "󰔛", hacer: () => Temporizadores.anadir(tm.ms, tm.nombre, tm.etiqueta) })
            // bare "temporizador" / "alarma": how to use it (Enter types an example)
            if (!tm && q.trim().length >= 4 && ["temporizador", "temporizadores", "alarma", "alarmas", "timer", "cuenta atras"].some(w => w.startsWith(q.trim())))
                r.push({ p: 204, titulo: "Escribe el tiempo: «temporizador 10 min», «t 1h 30m pasta» o «alarma 7:30»", sub: "Enter para poner un ejemplo", glifo: "󰔛",
                         hacer: () => { campo.text = q.trim().indexOf("alarm") === 0 ? "alarma 7:30" : "temporizador 10 min"; panel.consulta = campo.text; return true } })   // (true: the launcher stays open)
            if (q.length >= 3 && ("temporizadores".startsWith(q) || "alarmas".startsWith(q) || tm)) for (const t of Temporizadores.lista)
                r.push({ p: 205, titulo: (t.etiqueta || "Temporizador") + " · quedan " + Tempo.queda(t.fin - Temporizadores.ahora), sub: "En marcha · Enter para quitarlo", glifo: "󰔟",
                         hacer: () => Temporizadores.quitar(t.id) })
            if (calculo) r.push({ p: 200, titulo: calculo, sub: "Resultado · Enter para copiar", glifo: "󰃬", hacer: () => Quickshell.execDetached(["wl-copy", calculo.replace(/^.*= /, "")]) })
            const apps = Apps.buscar(panel.q)
            apps.slice(0, 30).forEach((a, i) => r.push({ p: 150 - i, titulo: a.name, sub: a.genericName || a.comment || "", icono: a.icon, hacer: () => Apps.abrir(a), app: a }))
            if (q.length >= 2) for (const v of Hyprland.toplevels.values) {
                const t = (v.title || "") + " " + (v.wayland ? v.wayland.appId : "")
                const p = Apps.puntuar(t, q)
                if (p > 0) r.push({ p: p + 20, titulo: v.title, sub: "Ventana abierta · escritorio " + (v.workspace ? v.workspace.name : ""), glifo: "󰖯",
                                    hacer: () => Hypr.enfocar(v.address) })
            }
            // Centre settings ("luz nocturna", "barra abajo"…): Enter opens the Centre with that search
            if (q.length >= 3) {
                const aj = []
                for (const e of Esq.lista()) {
                    if (!e.t || e.tipo === "dato" || !e.s) continue
                    const p = Apps.puntuar(e.t, q)
                    if (p >= 60) aj.push({ p: p - 45, titulo: e.t, sub: "Ajuste · " + Estilo.mayus(e.s.toLowerCase()), glifo: e.i || "󰒓",
                                           hacer: () => Paneles.abrir("centro", "buscar:" + e.t) })
                }
                aj.sort((x, y) => y.p - x.p).slice(0, 3).forEach(x => r.push(x))
            }
            if (q.length >= 3 && r.length < 3) r.push({ p: 1, titulo: "Buscar «" + panel.q + "» en internet", sub: Web.nombre(Ajustes.a.buscadorWeb), glifo: "󰖟", hacer: () => Qt.openUrlExternally(Web.url(Ajustes.a.buscadorWeb, panel.q)) })
        }
        if (modo === "calculo" && calculo) r.push({ p: 1, titulo: calculo, sub: "Enter para copiar el resultado", glifo: "󰃬", hacer: () => Quickshell.execDetached(["wl-copy", calculo.replace(/^.*= /, "")]) })
        if (modo === "web") r.push({ p: 1, titulo: "Buscar «" + panel.q + "»", sub: Web.nombre(Ajustes.a.buscadorWeb), glifo: "󰖟", hacer: () => Qt.openUrlExternally(Web.url(Ajustes.a.buscadorWeb, panel.q)) })
        if (modo === "portapapeles") for (const e of Portapapeles.lista) {
            if (q && (e.tipo !== "texto" || Apps.plano(e.valor).indexOf(q) < 0)) continue
            r.push({ p: e.fijado ? 2 : 1, titulo: e.tipo === "imagen" ? "Imagen" : e.valor.replace(/\s+/g, " ").slice(0, 200), sub: Clip.sub(e),
                     imagen: e.tipo === "imagen" ? e.valor : "", glifo: "󰅌", hacer: () => Portapapeles.copiar(e), clip: e })
        }
        // Emoji ("." + a Spanish word): Enter copies it
        if (modo === "emoji") {
            let n = 0
            const ps = q.split(/\s+/).filter(x => x)     // by words, in any order: "gato risa", "pulgar arriba"
            for (const e of panel.emojis) {
                if (!ps.every(x => e.k.indexOf(x) >= 0)) continue
                const nom = Apps.plano(e.n)     // names containing the words come first: "gato risa" → 😹 "gato llorando de risa"
                r.push({ p: (q && e.k.startsWith(q) ? 2 : 1) + (ps.length && ps.every(x => nom.indexOf(x) >= 0) ? 1 : 0) + 1 / (10 + e.n.length), titulo: e.n, sub: "Enter lo copia", glifo: e.e, emoji: true,
                         hacer: () => { Quickshell.execDetached(["wl-copy", e.e]); Quickshell.execDetached(["notify-send", "-a", "Irokai", e.e + " copiado", "Pégalo con Ctrl+V"]) } })
                if (++n >= 80) break
            }
        }
        // ! command: runs in a terminal that stays open when it finishes (like "run" in other launchers)
        // exactly as typed (q is the lowercased, accent-free version used for searching: "cp Foto.JPG ~/Música" ran "cp foto.jpg ~/musica")
        if (modo === "orden" && q) r.push({ p: 1, titulo: "Ejecutar: " + panel.q, sub: "En una terminal · Enter", glifo: "󰆍",
            hacer: () => Quickshell.execDetached(["kitty", "--hold", "sh", "-c", panel.q]) })
        // # wallpapers: by name, folder or colour ("# azul", "# anime noche"); Enter sets it (animated ones too)
        if (modo === "fondos") {
            const ps = Apps.plano(q).split(/\s+/).filter(x => x)
            for (const f of Fondos.todos) {
                const t = Apps.plano(f.n + " " + f.c + " " + (f.k || ""))
                if (ps.every(x => t.indexOf(x) >= 0)) r.push({ p: (f.f ? 2 : 1) + (ps.length && t.startsWith(ps[0]) ? 1 : 0), titulo: f.n, sub: (f.c || "") + (f.v ? " · animado" : "") + (f.f ? " · ♥" : ""),
                                                             imagen: f.m || "", glifo: "󰸉", hacer: () => Fondos.poner(f) })
                if (r.length >= 60) break
            }
        }
        if (modo === "archivos") for (const f of archivos) r.push({ p: 1, titulo: f.nombre, sub: f.ruta.replace(Quickshell.env("HOME"), "~"), glifo: f.carpeta ? "󰉋" : "󰈔",
                                                          hacer: () => Qt.openUrlExternally(Irokai.url(f.ruta)) })
        // stable order: equal scores keep their arrival order (Qt's sort isn't stable and scrambled the clipboard)
        r.forEach((x, i) => x.n = i)
        return r.sort((a, b) => b.p - a.p || a.n - b.n).slice(0, 50)
    }
    onResultadosChanged: sel = Math.min(sel, Math.max(0, resultados.length - 1))
    onConsultaChanged: {
        // (modo and q are computed here: their bindings might not be up to date yet and "=2+2" gave no result)
        const modo = modoDe(consulta), q = textoDe(consulta)
        sel = 0
        if (modo === "archivos" && q.length >= 2) { buscaArchivos.running = false; buscaArchivos.running = true } else archivos = []
        const expr = modo === "calculo" ? q : (/^[\d\s.,+\-*/^()%a-z]*[\d)][\s]*[+\-*/^%][\s\d.(]/.test(consulta) || /^\s*\d.*\b(a|to|en)\b.*\b(km|m|mi|kg|lb|eur|usd|°c|°f|c|f|h|min|horas|minutos|segundos|dias|días|semanas|litros|kilos|libras|millas|gramos|metros|gb|mb|tb|kb)\b/i.test(consulta) ? consulta : "")
        // 3 s at most and no stdin (qalc can ask about exchange rates or hang on "99999999!");
        // restarted on every key, so the result always matches what's typed
        const q2 = Calc.preparar(expr)      // (Calculo.js: %, units, decimals; tested in dev/ci/pruebas/lanzador_calculo.js)
        if (expr && Calc.calculable(expr) && !Tempo.leer(expr)) {   // ("t 5" is a timer, not a sum)
            calc.running = false; calc.command = ["env", "LC_ALL=C.UTF-8", "timeout", "3", "qalc", "-t", "-e", q2]; calc.running = true } else { calc.running = false; calculo = "" }
    }
    Process { id: calc; stdinEnabled: false; stdout: StdioCollector { onStreamFinished: { const t = Calc.resultado(text, panel.q); panel.calculo = t ? panel.q + " = " + t : "" } } }
    Process {
        id: buscaArchivos
        command: ["fd", "--max-results", "40", "--ignore-case", "--", Arch.patron(panel.q), Quickshell.env("HOME")]
        stdout: StdioCollector { onStreamFinished: panel.archivos = text.split("\n").filter(x => x).map(Arch.entrada) }
    }

    function lanzar(i) {
        const r = resultados[i]; if (!r) return
        const seguir = r.hacer()
        // only if the launcher is still open: if the action opened another panel (Centre, Wallpapers, Power…), closing would dismiss it instantly
        if (seguir !== true && Paneles.abierto === "lanzador") Paneles.cerrar()
    }

    Tarjeta { anchors.fill: parent }
    // (one column; with the drawer the search goes to the bottom, hence explicit rows)
    // ── "imagen" face: mode strip and current wallpaper on the left (the GridLayout sits on the right)
    Item {
        id: ladoImagen
        visible: panel.imagen
        width: panel.imagen ? 340 : 0; height: parent.height
        Rectangle {   // the mode strip: all · files · clipboard · emoji
            id: tiraModos
            width: 44; height: parent.height; color: Paleta.alfa(Paleta.texto, 0.05)
            topLeftRadius: Estilo.radio; bottomLeftRadius: Estilo.radio
            Column {
                anchors.centerIn: parent; spacing: Math.round(10 * Estilo.aire)
                Repeater {
                    model: [["apps", ""], ["folder", "/"], ["content_paste", ":"], ["mood", "."]]
                    Rectangle {
                        id: modoI
                        required property var modelData
                        readonly property bool es: modelData[1] === "" ? panel.modo === "todo" : panel.consulta.startsWith(modelData[1])
                        width: 30; height: 30; radius: Math.round(15 * Estilo.radio / 18); color: es ? Paleta.acento : zM.containsMouse ? Paleta.alfa(Paleta.texto, 0.12) : "transparent"
                        IconoM { anchors.centerIn: parent; text: modoI.modelData[0]; tam: 16; color: modoI.es ? Paleta.sobreAcento : Paleta.suave }
                        MouseArea { id: zM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { campo.text = modoI.modelData[1]; campo.forceActiveFocus() } }
                    }
                }
            }
        }
        Image {
            x: tiraModos.width; width: parent.width - tiraModos.width; height: parent.height
            source: panel.imagen && Fondo.actual ? "file://" + Fondo.actual : ""
            fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false
            sourceSize.width: 600; sourceSize.height: 840
        }
    }
    GridLayout {
        anchors.fill: parent; anchors.margins: 16; anchors.leftMargin: 16 + ladoImagen.width; columns: 1; rowSpacing: Math.round(12 * Estilo.aire)
        Rectangle {
            Layout.row: panel.cajon ? 3 : 0
            Layout.fillWidth: true; implicitHeight: panel.inicio ? 40 : 54; radius: panel.cajon || panel.inicio ? height / 2 : 18; color: panel.cajon ? Paleta.capa : Paleta.velo(0.07)
            border.width: 1; border.color: Paleta.velo(0.08)
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; spacing: Math.round(12 * Estilo.aire)
                Icono { tam: 18; color: Paleta.neon
                    text: ({ acciones: "󰘳", portapapeles: "󰅌", archivos: "󰈞", web: "󰖟", calculo: "󰃬", fondos: "󰸉", orden: "󰆍" })[panel.modo] || "󰍉" }
                TextInput {
                    id: campo; Layout.fillWidth: true; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Math.round(19 * Estilo.escala)
                    selectionColor: Paleta.neon; clip: true
                    onTextChanged: panel.consulta = text
                    Keys.onDownPressed: panel.sel = Math.min(panel.sel + 1, panel.resultados.length - 1)
                    Keys.onUpPressed: panel.sel = Math.max(panel.sel - 1, 0)
                    Keys.onReturnPressed: panel.lanzar(panel.sel)
                    Keys.onEscapePressed: Paneles.cerrar()
                    Keys.onTabPressed: panel.sel = (panel.sel + 1) % Math.max(1, panel.resultados.length)
                    Keys.onPressed: (k) => {
                        const r = panel.resultados[panel.sel]
                        // Shift+Del: clear the history (except pinned items)
                        if (k.key === Qt.Key_Delete && (k.modifiers & Qt.ShiftModifier) && panel.modo === "portapapeles") { Portapapeles.limpiar(); panel.sel = 0; k.accepted = true }
                        else if (k.key === Qt.Key_Delete && r && r.clip) { Portapapeles.borrar(r.clip); k.accepted = true }
                        if (k.key === Qt.Key_P && (k.modifiers & Qt.ControlModifier) && r) {
                            if (r.clip) Portapapeles.fijar(r.clip)
                            else if (r.app) Dock.alternarFijada(r.app.id)
                            k.accepted = true
                        }
                    }
                    Texto { visible: !parent.text; color: Paleta.suave; font.pixelSize: Math.round(16 * Estilo.escala)
                        text: panel.inicio ? "Busca apps, ajustes y archivos" : "Buscar" }
                }
            }
        }
        Flow {
            Layout.row: 1
            visible: rejillaApps.visible && !panel.spot && !panel.inicio; Layout.fillWidth: true; spacing: 6
            Repeater {
                model: panel.categorias
                Boton { required property var modelData; texto: modelData[1]; implicitHeight: 28; activo: panel.categoria === modelData[0]
                    onPulsado: { panel.categoria = modelData[0]; rejillaApps.positionViewAtBeginning() } }
            }
        }
        GridView {
            id: rejillaApps
            Layout.row: 2
            visible: panel.modo === "todo" && !panel.q && !panel.spot && !panel.cajon && !panel.enFilas && (!panel.inicio || panel.todasInicio)
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: width / (panel.columna ? 3 : 6); cellHeight: 104
            model: panel.appsRejilla
            delegate: Item {
                id: celda
                required property var modelData
                required property int index
                width: rejillaApps.cellWidth; height: 104
                opacity: 0; scale: 0.9
                Component.onCompleted: entra.start()
                // cascading: the pause goes first (inside a ParallelAnimation it delayed nothing)
                SequentialAnimation { id: entra
                    PauseAnimation { duration: Ajustes.a.listasCascada ? Math.min(celda.index, 24) * 14 : 0 }     // "Cascading lists"
                    ParallelAnimation {
                        NumberAnimation { target: celda; property: "opacity"; to: 1; duration: Estilo.normal }
                        NumberAnimation { target: celda; property: "scale"; to: 1; duration: Estilo.lento; easing.type: Easing.OutBack } } }
                Rectangle { anchors.fill: parent; anchors.margins: 4; radius: Math.round(16 * Estilo.radio / 18); color: zc.containsMouse ? Paleta.velo(0.08) : "transparent" }
                Column {
                    anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                    Item { anchors.horizontalCenter: parent.horizontalCenter; width: 48; height: 48
                        IconImage { id: ic; anchors.fill: parent; source: Irokai.icono(celda.modelData.icon, "application-x-executable") }
                        Rectangle { anchors.fill: parent; radius: Math.round(14 * Estilo.radio / 18); visible: ic.source == ""; color: Paleta.alfa(Paleta.acento, 0.25)
                            Texto { anchors.centerIn: parent; text: celda.modelData.name.charAt(0).toUpperCase(); font.pixelSize: Math.round(22 * Estilo.escala); font.weight: Font.Bold } } }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; width: celda.width - 12; horizontalAlignment: Text.AlignHCenter
                        text: celda.modelData.name; elide: Text.ElideRight; font.pixelSize: Estilo.textoPeq }
                }
                MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Apps.abrir(celda.modelData); Paneles.cerrar() } }
            }
        }
        ListView {
            id: lista
            Layout.row: panel.cajon ? 0 : 3
            visible: !rejillaApps.visible && !panel.soloBusqueda && !panel.vistaInicio
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 2
            model: panel.resultados
            currentIndex: panel.sel
            highlightMoveDuration: Estilo.rapido
            highlight: Rectangle { radius: panel.cajon ? 28 : panel.enFilas ? Estilo.radioPeq : 14; color: panel.cajon ? Paleta.capaAlta : Paleta.alfa(Paleta.acento, panel.enFilas ? 0.35 : 0.22) }
            ScrollBar.vertical: ScrollBar {}
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Estilo.rapido } }
            delegate: Item {
                id: fila
                required property var modelData
                required property int index
                width: ListView.view.width; height: panel.cajon ? 57 : panel.enFilas ? 40 : 52
                opacity: 0; Component.onCompleted: aparecer.start()
                NumberAnimation { id: aparecer; target: fila; property: "opacity"; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: Math.round(12 * Estilo.aire)
                    Item {
                        implicitWidth: panel.cajon ? 36 : 32; implicitHeight: implicitWidth
                        IconImage { anchors.fill: parent; visible: !!fila.modelData.icono; source: fila.modelData.icono ? Irokai.icono(fila.modelData.icono, "application-x-executable") : "" }
                        Image { anchors.fill: parent; visible: !!fila.modelData.imagen; source: fila.modelData.imagen ? Irokai.url(fila.modelData.imagen) : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true }
                        Icono { anchors.centerIn: parent; visible: !fila.modelData.icono && !fila.modelData.imagen; text: fila.modelData.glifo || ""; tam: 20; color: Paleta.neon }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        Texto { text: fila.modelData.titulo; Layout.fillWidth: true; elide: Text.ElideRight; font.bold: fila.index === panel.sel }
                        Texto { text: fila.modelData.sub; visible: text !== ""; Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                    }
                    Icono { visible: !!fila.modelData.app && Dock.fijadas.indexOf(fila.modelData.app ? fila.modelData.app.id : "") >= 0; text: "󰐃"; tam: 13; color: Paleta.suave }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: panel.lanzar(fila.index)
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(fila, m)) panel.sel = fila.index } }
            }
            Texto { anchors.centerIn: parent; visible: panel.resultados.length === 0; color: Paleta.suave
                text: panel.modo === "portapapeles" ? (panel.q ? "Nada copiado con ese texto" : "El portapapeles está vacío")
                    : panel.modo === "archivos" && panel.q.length < 2 ? "Escribe el nombre del archivo"
                    : panel.modo === "calculo" ? (panel.q ? "No sé calcular eso todavía" : "Escribe una operación: 2+2, 15% de 80, 5 km a mi, 3 horas a minutos…")
                    : panel.modo === "fondos" && !Fondos.todos.length ? (Fondos.cargando ? "Cargando fondos…" : "Aún no tienes fondos: genera uno en el selector (mantén Super+N)")
                    : panel.modo === "emoji" && !panel.q ? "Escribe qué buscas: corazón, risa, gato…"
                    : "Nada por aquí" }
        }
        // ── start menu: pinned and recommended
        ColumnLayout {
            Layout.row: 2
            visible: panel.vistaInicio
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 18; Layout.rightMargin: 18; spacing: Math.round(10 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 6
                Texto { text: "Anclado"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Boton { texto: "Todas las apps  ›"; implicitHeight: 26; onPulsado: { panel.todasInicio = true; panel.categoria = "todas" } }
            }
            Grid {
                Layout.fillWidth: true; columns: 6
                Repeater {
                    model: panel.ancladas
                    Item {
                        id: ancla
                        required property var modelData
                        width: (parent.parent.width) / 6; height: 84
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Math.round(6 * Estilo.radioPeq / 12); color: zAn.containsMouse ? Paleta.velo(0.08) : "transparent" }
                        Column { anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                            IconImage { anchors.horizontalCenter: parent.horizontalCenter; implicitSize: 32; source: Irokai.icono(ancla.modelData.icon, "application-x-executable") }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; width: ancla.width - 8; horizontalAlignment: Text.AlignHCenter
                                text: ancla.modelData.name; elide: Text.ElideRight; font.pixelSize: Math.round(11 * Estilo.escala) } }
                        MouseArea { id: zAn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Apps.abrir(ancla.modelData); Paneles.cerrar() } }
                    }
                }
            }
            Item { Layout.fillHeight: true }
            Texto { text: "Recomendado"; font.weight: Font.DemiBold }
            Grid {
                Layout.fillWidth: true; columns: 2
                Repeater {
                    model: panel.recomendadas
                    Item {
                        id: reco
                        required property var modelData
                        width: parent.parent.width / 2; height: 56
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Math.round(6 * Estilo.radioPeq / 12); color: zRe.containsMouse ? Paleta.velo(0.08) : "transparent" }
                        Row { x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                            IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 30; source: Irokai.icono(reco.modelData.icon, "application-x-executable") }
                            Column { anchors.verticalCenter: parent.verticalCenter
                                Texto { text: reco.modelData.name; width: reco.width - 70; elide: Text.ElideRight; font.pixelSize: Math.round(12 * Estilo.escala) }
                                Texto { text: "La usas a menudo"; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave } } }
                        MouseArea { id: zRe; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Apps.abrir(reco.modelData); Paneles.cerrar() } }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
        RowLayout {   // "All apps": back
            Layout.row: 1
            visible: panel.inicio && panel.todasInicio && panel.modo === "todo" && !panel.q
            Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18
            Texto { text: "Todas las apps"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Boton { texto: "‹  Atrás"; implicitHeight: 26; onPulsado: panel.todasInicio = false }
        }
        // ── bottom: you and the power button
        Rectangle {
            Layout.row: 5
            visible: panel.inicio
            Layout.fillWidth: true; Layout.leftMargin: -16; Layout.rightMargin: -16; Layout.bottomMargin: -16
            implicitHeight: 62; color: Paleta.velo(0.04)
            bottomLeftRadius: panel.radioCaja; bottomRightRadius: panel.radioCaja
            Rectangle { width: parent.width; height: 1; color: Paleta.velo(0.08) }
            Row { x: 40; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                Rectangle { width: 32; height: 32; radius: Math.round(16 * Estilo.radio / 18); color: Paleta.alfa(Paleta.acento, 0.3); anchors.verticalCenter: parent.verticalCenter
                    Texto { anchors.centerIn: parent; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); font.weight: Font.DemiBold } }
                Texto { anchors.verticalCenter: parent.verticalCenter; text: Quickshell.env("USER") || "tú"; font.pixelSize: Math.round(13 * Estilo.escala) } }
            Item { anchors.right: parent.right; anchors.rightMargin: 36; anchors.verticalCenter: parent.verticalCenter; width: 38; height: 38
                Rectangle { anchors.fill: parent; radius: Math.round(6 * Estilo.radioPeq / 12); color: zAp.containsMouse ? Paleta.velo(0.1) : "transparent" }
                IconoM { anchors.centerIn: parent; text: "power_settings_new"; tam: 19; color: Paleta.texto }
                MouseArea { id: zAp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("sesion") } }
        }
        // (wraps to two lines when it doesn't fit: the shortcut list overflowed and its beginning was unreadable)
        Texto { Layout.row: 4; visible: !panel.soloBusqueda && !panel.cajon && !panel.inicio; Layout.fillWidth: true; color: Paleta.alfa(Paleta.suave, 0.7); font.pixelSize: Estilo.textoPeq; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: panel.modo === "portapapeles" ? "Enter copia · Ctrl+P fija · Supr borra · Mayús+Supr vacía todo menos lo fijado"
                : panel.modo === "emoji" || panel.modo === "calculo" ? "↑↓ elegir · Enter copia"
                : panel.modo === "fondos" ? "↑↓ elegir · Enter lo pone de fondo"
                : panel.q && panel.modo !== "todo" ? "↑↓ elegir · Enter"      // (pinning to the dock only makes sense for apps)
                : panel.q ? "↑↓ elegir · Enter abrir · Ctrl+P fijar en el dock" : "> acciones · : portapapeles · / archivos · = cálculo · # fondos · . emoji · ! orden · «t 10 min» temporizador" }
    }
}
