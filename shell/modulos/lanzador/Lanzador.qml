import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../compositor"
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Acciones.js" as Acc
import "Calculo.js" as Calc
import "Archivos.js" as Arch
import "Clip.js" as Clip
import "Web.js" as Web
import "Tempo.js" as Tempo
import "Rejilla.js" as Rej
import "Directo.js" as Directo
import "../../nucleo/Ejemplos.js" as Ejemplos
import "../../nucleo/Esquema.js" as Esq

// Universal search (Super+S): apps, windows, calculator, Irokai actions, clipboard, files and web.
// >action   :clipboard   /files   =maths   ?web
Panel {
    id: panel
    conFoco: false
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
    // the search face is only as tall as what it finds (three results left half a panel empty); up to 520 px
    readonly property int altoSpot: Math.min(520, 86 + 2 * Math.round(12 * Estilo.aire) + pista.implicitHeight + (resultados.length ? resultados.length * (altoFila + 2) - 2 : 90))
    readonly property int altoFila: Math.round((cajon ? 57 : enFilas ? 40 : 52) * Math.max(1, 0.35 + 0.65 * Estilo.escala))      // two lines of large text touched the next row
    Behavior on alto { enabled: panel.spot && panel.abierto; NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
    alto: soloBusqueda ? 86 : spot ? altoSpot : cajon ? 7 * 57 + 54 + 12 + 32 : inicio ? 700 : filas ? 480 : imagen ? 420 : columna ? Math.max(520, (screen ? screen.height : 1080) - 2 * margen) : 520
    property string consulta: ""
    property int sel: 0
    property var archivos: []
    property string calculo: ""
    onAbriendo: { campo.text = Paneles.argumento || ""; consulta = campo.text; sel = 0; categoria = inicio ? "todas" : "frecuentes"; todasInicio = false; campo.forceActiveFocus() }
    // Grid categories (freedesktop ones that have at least one app): frequent, all, Internet, Multimedia…
    property string categoria: "frecuentes"
    readonly property var nombresCat: [["frecuentes", Idioma.t("Frecuentes")], ["todas", Idioma.t("Todas")], ["Network", "Internet"], ["AudioVideo", Idioma.t("Multimedia")],
        ["Game", Idioma.t("Juegos")], ["Development", Idioma.t("Programación")], ["Office", Idioma.t("Oficina")], ["Graphics", Idioma.t("Gráficos")], ["Utility", Idioma.t("Utilidades")],
        ["Settings", Idioma.t("Ajustes")], ["System", Idioma.t("Sistema")]]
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
            "@portapapeles": () => { campo.text = ":"; return true }, "@atajos": () => Paneles.abrir("atajos"), "@anotar": () => Paneles.abrir("anotar"), "@enfoque": () => Paneles.abrir("enfoque"), "@vista": () => Paneles.abrir("vista"),
            "@hoy": () => Paneles.abrir("hoy"), "@sistema": () => Paneles.abrir("sistema"), "@actualizar": () => Irokai.enTerminal(["actualizar"]),
            "@diagnostico": () => Paneles.abrir("centro", "diagnostico"), "@bloquear": () => Sesion.bloquear(), "@suspender": () => Sesion.suspender(),
            "@reiniciar": () => Paneles.abrir("sesion", "reiniciar"), "@apagar": () => Paneles.abrir("sesion", "apagar"), "@salir": () => Paneles.abrir("sesion", "salir"),
            "@clima": () => Paneles.abrir("clima"), "@musica": () => Paneles.abrir("musica"), "@letras": () => Paneles.abrir("letras"), "@escritorios": () => Paneles.abrir("escritorios"),
            "@notificaciones": () => Paneles.abrir("notificaciones"), "@wifi": () => Paneles.abrir("rapidos", "wifi"), "@bluetooth": () => Paneles.abrir("rapidos", "bluetooth"), "@sonido": () => Paneles.abrir("rapidos", "sonido"),
            "@captura": () => Captura.sinPanel(), "@emoji": () => { campo.text = "."; return true } }
        return mapa[o] ? mapa[o]() : false
    }

    // Emoji list (shell/datos/emoji.json, from Unicode CLDR in Spanish): read the first time "." mode is used
    property var emojis: []
    property bool quiereEmojis: false
    FileView { id: emojiArchivo; path: panel.quiereEmojis ? Quickshell.shellPath("datos/emoji.json") : ""
        onLoaded: { try { panel.emojis = JSON.parse(text()).map(x => ({ e: x[0], n: x[1], k: Apps.plano(x[1] + " " + x[2]) })) } catch (e) { panel.emojis = [] } } }
    onModoChanged: { if (modo === "emoji") quiereEmojis = true; if (modo === "fondos" && !Fondos.todos.length) Fondos.cargar() }

    readonly property var accionesApps: Directo.preparar(Apps.todas, Apps.plano)

    readonly property var resultados: {
        const r = []
        const q = Apps.plano(panel.q)
        const apps = modo === "todo" ? Apps.buscar(panel.q) : []
        if (modo === "acciones" || (modo === "todo" && q.length >= 2)) {
            for (const a of Acc.lista) {
                const p = Math.max(Apps.puntuar(a[0], q), Apps.puntuar(Idioma.t(a[0]), q), Apps.puntuar(a[1], q) * 0.8)
                if (p >= (modo === "acciones" ? 1 : 60)) r.push({ p: modo === "acciones" ? p : Apps.accionPrimero(Idioma.t(a[0]), q, apps[0]) ? 151 : p - 25, titulo: Idioma.t(a[0]), sub: "Irokai", glifo: a[2], hacer: () => panel.accion(a) })
            }
        }
        if (modo === "todo") {
            // timers and alarms ("temporizador 10 min", "alarma 7:30"; Tempo.js) and the running ones
            const tm = Tempo.leer(panel.q)
            if (tm) r.push({ p: 210, titulo: Idioma.t(tm.etiqueta), sub: Idioma.t("Enter para empezar · te aviso con sonido"), glifo: "󰔛", hacer: () => Temporizadores.anadir(tm.ms, tm.nombre, tm.etiqueta) })
            // bare "temporizador" / "alarma": how to use it (Enter types an example)
            if (!tm && q.trim().length >= 4 && ["temporizador", "temporizadores", "alarma", "alarmas", "timer", "cuenta atras"].some(w => w.startsWith(q.trim())))
                r.push({ p: 204, titulo: Idioma.t("Escribe el tiempo: «temporizador 10 min», «t 1h 30m pasta» o «alarma 7:30»"), sub: Idioma.t("Enter para poner un ejemplo"), glifo: "󰔛",
                         hacer: () => { campo.text = q.trim().indexOf("alarm") === 0 ? "alarma 7:30" : "temporizador 10 min"; panel.consulta = campo.text; return true } })   // (true: the launcher stays open)
            if (q.length >= 3 && ("temporizadores".startsWith(q) || "alarmas".startsWith(q) || tm)) for (const t of Temporizadores.lista)
                r.push({ p: 205, titulo: Idioma.t(t.etiqueta || "Temporizador") + Idioma.t(" · quedan ") + Tempo.queda(t.fin - Temporizadores.ahora), sub: Idioma.t("En marcha · Enter para quitarlo"), glifo: "󰔟", quien: "tempo:" + t.id,
                         hacer: () => Temporizadores.quitar(t.id) })
            if (calculo) r.push({ p: 200, quien: "calculo", titulo: calculo, sub: Idioma.t("Resultado · Enter para copiar"), glifo: "󰃬", hacer: () => Quickshell.execDetached(["wl-copy", calculo.replace(/^.*= /, "")]) })
            apps.slice(0, 30).forEach((a, i) => r.push({ p: 150 - i, titulo: a.name, sub: a.genericName || a.comment || "", icono: a.icon, hacer: () => Apps.abrir(a), app: a }))
            // what the apps themselves offer: "privada" → Firefox's private window
            Directo.buscar(panel.accionesApps, q.trim(), apps[0]).forEach((x, i) => r.push({ p: (x.directa ? 118 : 149.5) - i * 0.1, titulo: x.accion.name, sub: x.app.name, icono: x.app.icon,
                hacer: () => Apps.lanzar(x.accion, x.app) }))
            // the ready-made desktops by name ("zen", "escritorio con kanji"); it can be undone, like in the Escritorios panel
            if (q.length >= 3) {
                const qe = q.trim().replace(/^(escritorio|desktop)\s+((de|con|with)\s+)?/, "")
                if (qe.length >= 3) Ejemplos.lista.map(e => ({ e: e, p: Math.max(Apps.puntuar(e[1], qe), Apps.puntuar(Idioma.t(e[1]), qe),
                                                                                                       qe === q.trim() ? 0 : Apps.puntuar(Idioma.t(e[2]), qe) - 0.5) }))   // ("escritorio kanji": what it has, too)
                    .filter(x => x.p >= 79).sort((x, y) => y.p - x.p).slice(0, 3)
                    .forEach(x => r.push({ p: x.p - (qe === q.trim() ? 22 : -40), titulo: Idioma.t(x.e[1]), sub: Idioma.t("Escritorio · Enter lo pone"), glifo: "󰕮", hacer: () => Perfiles.poner(x.e[0]) && false }))
            }
            if (q.length >= 2) for (const v of Escena.toplevels.values) {
                const t = (v.title || "") + " " + (v.wayland ? v.wayland.appId : "")
                const p = Apps.puntuar(t, q)
                if (p > 0) r.push({ p: p + 20, titulo: v.title, sub: Idioma.t("Ventana abierta · escritorio ") + (v.workspace ? v.workspace.name : ""), glifo: "󰖯",
                                    hacer: () => Hypr.enfocar(v.address) })
            }
            // Centre settings ("luz nocturna", "barra abajo"…): Enter opens the Centre with that search
            if (q.length >= 3) {
                const aj = []
                for (const e of Esq.lista()) {
                    if (!e.t || e.tipo === "dato" || !e.s) continue
                    const p = Math.max(Apps.puntuar(e.t, q), Apps.puntuar(Idioma.t(e.t), q))
                    if (p < 60) continue
                    const abrir = () => Paneles.abrir("centro", "buscar:" + e.t)
                    // on/off ones change right here and the launcher stays, so you see it; Ctrl+Enter opens the Centre.
                    // (the state is read by the row, not here: this list would be rebuilt on every change)
                    const cambia = e.tipo === "si" && !(e.mostrarSi && !e.mostrarSi(Ajustes.a))
                    aj.push({ p: p - 45, titulo: Idioma.t(e.t), sub: Idioma.t("Ajuste · ") + Estilo.mayus(Idioma.t(e.s).toLowerCase()), glifo: e.i || "󰒓",
                              clave: cambia ? e.k : "", otro: abrir, hacer: cambia ? () => { Ajustes.a[e.k] = !Ajustes.a[e.k]; return true } : abrir })
                }
                aj.sort((x, y) => y.p - x.p).slice(0, 3).forEach(x => r.push(x))
            }
            if (q.length >= 3 && r.length < 3) r.push({ p: 1, quien: "web", titulo: Idioma.t("Buscar «") + panel.q + Idioma.t("» en internet"), sub: Web.nombre(Ajustes.a.buscadorWeb), glifo: "󰖟", hacer: () => Qt.openUrlExternally(Web.url(Ajustes.a.buscadorWeb, panel.q)) })
        }
        if (modo === "calculo" && calculo) r.push({ p: 1, quien: "calculo", titulo: calculo, sub: Idioma.t("Enter para copiar el resultado"), glifo: "󰃬", hacer: () => Quickshell.execDetached(["wl-copy", calculo.replace(/^.*= /, "")]) })
        if (modo === "web") r.push({ p: 1, quien: "web", titulo: Idioma.t("Buscar «") + panel.q + "»", sub: Web.nombre(Ajustes.a.buscadorWeb), glifo: "󰖟", hacer: () => Qt.openUrlExternally(Web.url(Ajustes.a.buscadorWeb, panel.q)) })
        if (modo === "portapapeles") for (const e of Portapapeles.lista) {
            if (q && (e.tipo !== "texto" || Apps.plano(e.valor).indexOf(q) < 0)) continue
            r.push({ p: e.fijado ? 2 : 1, titulo: e.tipo === "imagen" ? Idioma.t("Imagen") : e.valor.replace(/\s+/g, " ").slice(0, 200), sub: Idioma.partes(Clip.sub(e)),
                     imagen: e.tipo === "imagen" ? e.valor : "", glifo: "󰅌", hacer: () => Portapapeles.copiar(e), clip: e })
        }
        // Emoji ("." + a Spanish word): Enter copies it
        if (modo === "emoji") {
            let n = 0
            const ps = q.split(/\s+/).filter(x => x)     // by words, in any order: "gato risa", "pulgar arriba"
            for (const e of panel.emojis) {
                if (!ps.every(x => e.k.indexOf(x) >= 0)) continue
                const nom = Apps.plano(e.n)     // names containing the words come first: "gato risa" → 😹 "gato llorando de risa"
                r.push({ p: (q && e.k.startsWith(q) ? 2 : 1) + (ps.length && ps.every(x => nom.indexOf(x) >= 0) ? 1 : 0) + 1 / (10 + e.n.length), titulo: e.n, sub: Idioma.t("Enter lo copia"), glifo: e.e, emoji: true,
                         hacer: () => { Quickshell.execDetached(["wl-copy", e.e]); Quickshell.execDetached(["notify-send", "-a", "Irokai", e.e + Idioma.t(" copiado"), Idioma.t("Pégalo con Ctrl+V")]) } })
                if (++n >= 80) break
            }
        }
        // ! command: runs in a terminal that stays open when it finishes (like "run" in other launchers)
        // exactly as typed (q is the lowercased, accent-free version used for searching: "cp Foto.JPG ~/Música" ran "cp foto.jpg ~/musica")
        if (modo === "orden" && q) r.push({ p: 1, quien: "orden", titulo: Idioma.t("Ejecutar: ") + panel.q, sub: Idioma.t("En una terminal · Enter"), glifo: "󰆍",
            hacer: () => Quickshell.execDetached([Irokai.bin, "_terminal", "--mantener", "-e", "sh", "-c", panel.q]) })
        // # wallpapers: by name, folder or colour ("# azul", "# anime noche"); Enter sets it (animated ones too)
        if (modo === "fondos") {
            const ps = Apps.plano(q).split(/\s+/).filter(x => x)
            for (const f of Fondos.todos) {
                const t = Apps.plano(f.n + " " + f.c + " " + (f.k || ""))
                if (ps.every(x => t.indexOf(x) >= 0)) r.push({ p: (f.f ? 2 : 1) + (ps.length && t.startsWith(ps[0]) ? 1 : 0), titulo: f.n, sub: (f.c || "") + (f.v ? Idioma.t(" · animado") : "") + (f.f ? " · ♥" : ""),
                                                             imagen: f.m || "", glifo: "󰸉", hacer: () => Fondos.poner(f) })
                if (r.length >= 60) break
            }
        }
        if (modo === "archivos") for (const f of archivos) r.push({ p: 1, titulo: f.nombre, sub: f.ruta.replace(Quickshell.env("HOME"), "~"), glifo: f.carpeta ? "󰉋" : "󰈔",
                                                          hacer: () => Qt.openUrlExternally(Irokai.url(f.ruta)) })
        // stable order: equal scores keep their arrival order (Qt's sort isn't stable and scrambled the clipboard)
        // typed exactly: that one goes first ("portapapeles" gave an app that only mentions it), and an app before the rest
        if (modo === "todo" && q.trim().length >= 3) for (const x of r) if (x.p < 153 && Apps.plano(x.titulo || "") === q.trim()) x.p = x.app ? 152 : 151
        r.forEach((x, i) => x.n = i)
        const l = r.sort((a, b) => b.p - a.p || a.n - b.n).slice(0, 50), vistas = {}
        // what each row IS, so it stays the same row while you type (its text can change: a timer counting down, a sum)
        for (const x of l) {
            const c = x.quien || (x.app ? "app:" + x.app.id : x.clip ? "clip:" + x.clip.id : [x.glifo || x.icono, x.titulo, x.sub].join("\n"))
            vistas[c] = (vistas[c] || 0) + 1; x.fila = vistas[c] > 1 ? c + "\n#" + vistas[c] : c
        }
        return l
    }
    readonly property var porFila: { const m = {}; for (const x of resultados) m[x.fila] = x; return m }
    onResultadosChanged: sel = Math.min(sel, Math.max(0, resultados.length - 1))
    onConsultaChanged: {
        // (modo and q are computed here: their bindings might not be up to date yet and "=2+2" gave no result)
        const modo = modoDe(consulta), q = textoDe(consulta)
        sel = 0
        if (modo === "archivos" && q.length >= 2) { buscaArchivos.running = false; buscaArchivos.running = true } else archivos = []
        const expr = modo === "calculo" ? q : (/^[\d\s.,+\-*/^()%a-z]*[\d)][\s]*[+\-*/^%][\s\d.(]/.test(consulta) || /^\s*\d.*\b(a|to|en)\b.*\b(km|m|mi|kg|lb|eur|usd|°c|°f|c|f|h|min|horas|minutos|segundos|dias|días|semanas|litros|kilos|libras|millas|gramos|metros|gb|mb|tb|kb)\b/i.test(consulta) ? consulta : "")
        // 3 s at most and no stdin (qalc can ask about exchange rates or hang on "99999999!");
        // restarted on every key, so the result always matches what's typed
        const q2 = Calc.preparar(expr, Idioma.ingles)      // (Calculo.js: %, units, decimals; tested in dev/ci/pruebas/lanzador_calculo.js)
        if (expr && Calc.calculable(expr) && !Tempo.leer(expr)) {   // ("t 5" is a timer, not a sum)
            calc.running = false; calc.command = ["env", "LC_ALL=C.UTF-8", "timeout", "3", "qalc", "-t", "-e", q2]; calc.running = true } else { calc.running = false; calculo = "" }
    }
    Process { id: calc; stdinEnabled: false; stdout: StdioCollector { onStreamFinished: { const t = Calc.resultado(text, panel.q, Idioma.ingles); panel.calculo = t ? panel.q + " = " + t : "" } } }
    Process {
        id: buscaArchivos
        // (Debian and Ubuntu call it "fdfind": file search never found anything there)
        command: ["sh", "-c", "f=$(command -v fd || command -v fdfind) && exec \"$f\" \"$@\"", "fd", "--max-results", "40", "--ignore-case", "--", Arch.patron(panel.q), Quickshell.env("HOME")]
        stdout: StdioCollector { onStreamFinished: panel.archivos = text.split("\n").filter(x => x).map(Arch.entrada) }
    }

    // ── Keyboard over what's on screen. With the grid showing, the arrows used to move an invisible selection in the hidden
    // list, and Enter opened that app: never the one you were looking at
    readonly property bool enRejilla: rejillaApps.visible
    readonly property var appsALaVista: enRejilla ? appsRejilla : vistaInicio ? ancladas.concat(recomendadas) : []
    property int selApp: 0
    onAppsALaVistaChanged: selApp = 0
    onSelAppChanged: if (enRejilla) rejillaApps.positionViewAtIndex(selApp, GridView.Contain)
    function moverApp(dir) { selApp = Rej.mover(selApp, dir, enRejilla ? [{ n: appsRejilla.length, cols: columna ? 3 : 6 }] : [{ n: ancladas.length, cols: 6 }, { n: recomendadas.length, cols: 2 }]) }
    function cambiarCategoria(d) { const i = categorias.findIndex(x => x[0] === categoria); categoria = categorias[(i + d + categorias.length) % categorias.length][0]; rejillaApps.positionViewAtBeginning() }
    function abrirApp(a) { if (!a) return; Apps.abrir(a); Paneles.cerrar() }
    function intro() { if (appsALaVista.length) abrirApp(appsALaVista[selApp]); else if (!soloBusqueda) lanzar(sel) }
    function introCon(k) {   // Ctrl+Enter: the row's other thing (a setting opens in the Centre)
        const r = k.modifiers & Qt.ControlModifier && !appsALaVista.length && !soloBusqueda ? resultados[sel] : null
        if (r && r.otro) r.otro(); else intro()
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
            Layout.fillWidth: true; implicitHeight: panel.inicio ? 40 : 54; radius: panel.cajon || panel.inicio ? height / 2 : Estilo.radio; color: panel.cajon ? Paleta.capa : Paleta.velo(0.07)
            border.width: 1; border.color: Paleta.velo(0.08)
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; spacing: Math.round(12 * Estilo.aire)
                Icono { tam: 18; color: Paleta.neon
                    text: ({ acciones: "󰘳", portapapeles: "󰅌", archivos: "󰈞", web: "󰖟", calculo: "󰃬", fondos: "󰸉", orden: "󰆍" })[panel.modo] || "󰍉" }
                TextInput {
                    id: campo; Layout.fillWidth: true; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Math.round(19 * Estilo.escala)
                    selectionColor: Paleta.neon; clip: true
                    onTextChanged: panel.consulta = text
                    Keys.onDownPressed: panel.appsALaVista.length ? panel.moverApp("abajo") : panel.sel = Math.min(panel.sel + 1, panel.resultados.length - 1)
                    Keys.onUpPressed: panel.appsALaVista.length ? panel.moverApp("arriba") : panel.sel = Math.max(panel.sel - 1, 0)
                    Keys.onReturnPressed: (k) => panel.introCon(k)
                    Keys.onEnterPressed: (k) => panel.introCon(k)      // (the number pad one)
                    Keys.onEscapePressed: Paneles.cerrar()
                    Keys.onTabPressed: panel.enRejilla && !panel.inicio ? panel.cambiarCategoria(1) : panel.appsALaVista.length ? panel.moverApp("derecha") : panel.sel = (panel.sel + 1) % Math.max(1, panel.resultados.length)
                    Keys.onBacktabPressed: panel.enRejilla && !panel.inicio ? panel.cambiarCategoria(-1) : panel.appsALaVista.length ? panel.moverApp("izquierda") : panel.sel = Math.max(panel.sel - 1, 0)
                    Keys.onPressed: (k) => {
                        const vista = panel.appsALaVista
                        // (only while the box is empty: with text, left and right belong to the text)
                        if (vista.length && !campo.text && (k.key === Qt.Key_Left || k.key === Qt.Key_Right)) { panel.moverApp(k.key === Qt.Key_Left ? "izquierda" : "derecha"); k.accepted = true; return }
                        const r = vista.length ? { app: vista[panel.selApp] } : panel.resultados[panel.sel]
                        // Shift+Del: clear the history (except pinned items)
                        if (k.key === Qt.Key_Delete && (k.modifiers & Qt.ShiftModifier) && panel.modo === "portapapeles") { Portapapeles.limpiar(); panel.sel = 0; k.accepted = true }
                        else if (k.key === Qt.Key_Delete && r && r.clip) { Portapapeles.borrar(r.clip); k.accepted = true }
                        if (k.key === Qt.Key_P && (k.modifiers & Qt.ControlModifier) && r) {
                            // (pinned ones go to the top: the selection goes with it)
                            if (r.clip) { const id = r.clip.id; Portapapeles.fijar(r.clip); panel.sel = Math.max(0, panel.resultados.findIndex(x => x.clip && x.clip.id === id)) }
                            else if (r.app) Dock.alternarFijada(r.app.id)
                            k.accepted = true
                        }
                    }
                    Texto { visible: !parent.text; color: Paleta.suave; font.pixelSize: Math.round(16 * Estilo.escala)
                        text: panel.inicio ? Idioma.t("Busca apps, ajustes y archivos") : Idioma.t("Buscar") }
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
            // (changing category keeps the apps both have: they slide to their new place instead of all being built again)
            model: ScriptModel { values: panel.appsRejilla }
            move: Transition { NumberAnimation { properties: "x,y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
            displaced: Transition { NumberAnimation { properties: "x,y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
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
                Rectangle { anchors.fill: parent; anchors.margins: 4; radius: Math.round(16 * Estilo.radio / 18); color: celda.index === panel.selApp ? Paleta.alfa(Paleta.acento, 0.22) : zc.containsMouse ? Paleta.velo(0.08) : "transparent" }
                Icono { visible: Dock.fijadas.indexOf(celda.modelData.id) >= 0; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 12; text: "󰐃"; tam: 12; color: Paleta.suave }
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(zc, m)) panel.selApp = celda.index }
                    onClicked: (m) => m.button === Qt.RightButton ? Dock.alternarFijada(celda.modelData.id) : panel.abrirApp(celda.modelData) }
            }
        }
        ListView {
            id: lista
            Layout.row: panel.cajon ? 0 : 3
            visible: !rejillaApps.visible && !panel.soloBusqueda && !panel.vistaInicio
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 2
            // (which rows, not the list: with the list, every key typed destroyed them all and they faded in again)
            model: ScriptModel { values: panel.resultados.map(x => x.fila) }
            // Not a binding: a new list puts currentIndex back to 0 by itself, and after deleting or pinning in the clipboard the
            // lit row was the first while Enter and Del acted on another
            function marcar() { currentIndex = Math.min(panel.sel, count - 1) }
            onCountChanged: marcar()
            Connections { target: panel; function onSelChanged() { lista.marcar() } function onResultadosChanged() { Qt.callLater(lista.marcar) } }     // (rows that swap places don't change the count)
            highlightMoveDuration: Estilo.rapido
            highlight: Rectangle { radius: panel.cajon ? 28 : panel.enFilas ? Estilo.radioPeq : Math.round(14 * Estilo.radio / 18); color: panel.cajon ? Paleta.capaAlta : Paleta.alfa(Paleta.acento, panel.enFilas ? 0.35 : 0.22) }
            ScrollBar.vertical: ScrollBar {}
            displaced: Transition { NumberAnimation { property: "y"; duration: Estilo.rapido; easing.type: Easing.OutCubic } }
            move: Transition { NumberAnimation { property: "y"; duration: Estilo.rapido; easing.type: Easing.OutCubic } }
            delegate: Item {
                id: fila
                required property string modelData
                property var ultimo: null
                readonly property var dato: panel.porFila[modelData] || ultimo || ({ titulo: "", sub: "" })
                onDatoChanged: ultimo = dato
                required property int index
                width: ListView.view.width; height: panel.altoFila
                opacity: 0; Component.onCompleted: aparecer.start()
                NumberAnimation { id: aparecer; target: fila; property: "opacity"; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: Math.round(12 * Estilo.aire)
                    Item {
                        implicitWidth: panel.cajon ? 36 : 32; implicitHeight: implicitWidth
                        IconImage { anchors.fill: parent; visible: !!fila.dato.icono; source: fila.dato.icono ? Irokai.icono(fila.dato.icono, "application-x-executable") : "" }
                        Image { anchors.fill: parent; visible: !!fila.dato.imagen; source: fila.dato.imagen ? Irokai.url(fila.dato.imagen) : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true }
                        Icono { anchors.centerIn: parent; visible: !fila.dato.icono && !fila.dato.imagen; text: fila.dato.glifo || ""; tam: 20; color: Paleta.neon }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        Texto { text: fila.dato.titulo; Layout.fillWidth: true; elide: Text.ElideRight; font.bold: fila.index === panel.sel }
                        Texto { text: fila.dato.sub; visible: text !== ""; Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                    }
                    Icono { visible: !!fila.dato.app && Dock.fijadas.indexOf(fila.dato.app ? fila.dato.app.id : "") >= 0; text: "󰐃"; tam: 13; color: Paleta.suave }
                    Interruptor { visible: !!fila.dato.clave; marcado: !!fila.dato.clave && !!Ajustes.a[fila.dato.clave]; scale: 0.8 }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: panel.lanzar(fila.index)
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(fila, m)) panel.sel = fila.index } }
            }
            Texto { anchors.centerIn: parent; visible: panel.resultados.length === 0; color: Paleta.suave
                text: panel.modo === "portapapeles" ? (panel.q ? Idioma.t("Nada copiado con ese texto") : Idioma.t("El portapapeles está vacío"))
                    : panel.modo === "archivos" && panel.q.length < 2 ? Idioma.t("Escribe el nombre del archivo")
                    : panel.modo === "calculo" ? (panel.q ? Idioma.t("No sé calcular eso todavía") : Idioma.t("Escribe una operación: 2+2, 15% de 80, 5 km a mi, 3 horas a minutos…"))
                    : panel.modo === "fondos" && !Fondos.todos.length ? (Fondos.cargando ? Idioma.t("Cargando fondos…") : Idioma.t("Aún no tienes fondos: pon tus imágenes en la carpeta de fondos"))
                    : panel.modo === "emoji" && !panel.q ? Idioma.t("Escribe qué buscas: corazón, risa, gato…")
                    : Idioma.t("Nada por aquí") }
        }
        // ── start menu: pinned and recommended
        ColumnLayout {
            Layout.row: 2
            visible: panel.vistaInicio
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 18; Layout.rightMargin: 18; spacing: Math.round(10 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 6
                Texto { text: Idioma.t("Anclado"); font.weight: Font.DemiBold; Layout.fillWidth: true }
                Boton { texto: Idioma.t("Todas las apps  ›"); implicitHeight: 26; onPulsado: { panel.todasInicio = true; panel.categoria = "todas" } }
            }
            Grid {
                Layout.fillWidth: true; columns: 6
                Repeater {
                    model: panel.ancladas
                    Item {
                        id: ancla
                        required property var modelData
                        required property int index
                        width: (parent.parent.width) / 6; height: 84
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Math.round(6 * Estilo.radioPeq / 12); color: ancla.index === panel.selApp ? Paleta.alfa(Paleta.acento, 0.22) : zAn.containsMouse ? Paleta.velo(0.08) : "transparent" }
                        Column { anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                            IconImage { anchors.horizontalCenter: parent.horizontalCenter; implicitSize: 32; source: Irokai.icono(ancla.modelData.icon, "application-x-executable") }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; width: ancla.width - 8; horizontalAlignment: Text.AlignHCenter
                                text: ancla.modelData.name; elide: Text.ElideRight; font.pixelSize: Math.round(11 * Estilo.escala) } }
                        MouseArea { id: zAn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPositionChanged: (m) => { if (panel.ratonSeMovio(zAn, m)) panel.selApp = ancla.index }
                            onClicked: (m) => m.button === Qt.RightButton ? Dock.alternarFijada(ancla.modelData.id) : panel.abrirApp(ancla.modelData) }
                    }
                }
            }
            Item { Layout.fillHeight: true }
            Texto { visible: panel.recomendadas.length > 0; text: Idioma.t("Recomendado"); font.weight: Font.DemiBold }
            Grid {
                Layout.fillWidth: true; columns: 2
                Repeater {
                    model: panel.recomendadas
                    Item {
                        id: reco
                        required property var modelData
                        required property int index
                        width: parent.parent.width / 2; height: 56
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Math.round(6 * Estilo.radioPeq / 12); color: reco.index + panel.ancladas.length === panel.selApp ? Paleta.alfa(Paleta.acento, 0.22) : zRe.containsMouse ? Paleta.velo(0.08) : "transparent" }
                        Row { x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                            IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 30; source: Irokai.icono(reco.modelData.icon, "application-x-executable") }
                            Column { anchors.verticalCenter: parent.verticalCenter
                                Texto { text: reco.modelData.name; width: reco.width - 70; elide: Text.ElideRight; font.pixelSize: Math.round(12 * Estilo.escala) }
                                Texto { text: Idioma.t("La usas a menudo"); font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave } } }
                        MouseArea { id: zRe; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPositionChanged: (m) => { if (panel.ratonSeMovio(zRe, m)) panel.selApp = reco.index + panel.ancladas.length }
                            onClicked: (m) => m.button === Qt.RightButton ? Dock.alternarFijada(reco.modelData.id) : panel.abrirApp(reco.modelData) }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
        RowLayout {   // "All apps": back
            Layout.row: 1
            visible: panel.inicio && panel.todasInicio && panel.modo === "todo" && !panel.q
            Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18
            Texto { text: Idioma.t("Todas las apps"); font.weight: Font.DemiBold; Layout.fillWidth: true }
            Boton { texto: Idioma.t("‹  Atrás"); implicitHeight: 26; onPulsado: panel.todasInicio = false }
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
                    Texto { anchors.centerIn: parent; visible: tuFoto.status !== Image.Ready; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); font.weight: Font.DemiBold }
                    ClippingRectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; visible: tuFoto.status === Image.Ready
                        Image { id: tuFoto; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true; cache: false; source: Irokai.cara ? Irokai.url(Irokai.cara) : "" } } }
                Texto { anchors.verticalCenter: parent.verticalCenter; text: Quickshell.env("USER") || Idioma.t("tú"); font.pixelSize: Math.round(13 * Estilo.escala) } }
            Item { anchors.right: parent.right; anchors.rightMargin: 36; anchors.verticalCenter: parent.verticalCenter; width: 38; height: 38
                Rectangle { anchors.fill: parent; radius: Math.round(6 * Estilo.radioPeq / 12); color: zAp.containsMouse ? Paleta.velo(0.1) : "transparent" }
                IconoM { anchors.centerIn: parent; text: "power_settings_new"; tam: 19; color: Paleta.texto }
                MouseArea { id: zAp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("sesion") } }
        }
        // (wraps to two lines when it doesn't fit: the shortcut list overflowed and its beginning was unreadable)
        Texto { id: pista; Layout.row: 4; visible: !panel.soloBusqueda && !panel.cajon && !panel.inicio; Layout.fillWidth: true; color: Paleta.alfa(Paleta.suave, 0.7); font.pixelSize: Estilo.textoPeq; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: panel.modo === "portapapeles" ? Idioma.t("Enter copia · Ctrl+P fija · Supr borra · Mayús+Supr vacía todo menos lo fijado")
                : panel.modo === "emoji" || panel.modo === "calculo" ? Idioma.t("↑↓ elegir · Enter copia")
                : panel.modo === "fondos" ? Idioma.t("↑↓ elegir · Enter lo pone de fondo")
                : panel.q && (panel.modo !== "todo" || panel.resultados[panel.sel] && !panel.resultados[panel.sel].app && !panel.resultados[panel.sel].clave) ? Idioma.t("↑↓ elegir · Enter")      // (pinning to the dock only makes sense for apps)
                : panel.q && panel.resultados[panel.sel] && panel.resultados[panel.sel].clave ? Idioma.t("↑↓ elegir · Enter lo cambia · Ctrl+Enter lo abre en el Centro")
                : panel.q ? Idioma.t("↑↓ elegir · Enter abrir · Ctrl+P fijar en el dock") : Idioma.t("Clic derecho fija en el dock · Tab cambia de grupo") + "\n" + Idioma.t("> acciones · : portapapeles · / archivos · = cálculo · # fondos · . emoji · ! orden · «t 10 min» temporizador") }
    }
}
