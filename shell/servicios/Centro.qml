pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Centre data: "irokai _centro-json" (look, mode, settings, looks, profiles…) and changes through "irokai _ajuste"
Singleton {
    id: raiz
    property var d: ({})
    property string ultimaPestana: ""
    // Store (irokai tienda lista): {presets: [{id, nombre, autor, likes, descargas, captura (local path)…}], error}
    property var tienda: ({})
    property var tiendaMeGusta: ({})     // ids liked in this session (to mark them immediately)
    // at least 0.6 s of "Cargando…": the store answers in 0.16 s and "Reintentar" looked like it did nothing
    property bool tiendaCargando: lectorTienda.running || tiendaMinimo.running
    Timer { id: tiendaMinimo; interval: 600 }
    property string tiendaOrden: "tendencia"
    property string tiendaBusca: ""
    // (searching or sorting again while a list is still coming: asked once more when it ends, not dropped)
    property bool tiendaOtraVez: false
    function cargarTienda() { tiendaMinimo.restart(); if (lectorTienda.running) { tiendaOtraVez = true; return }
        lectorTienda.command = [Irokai.bin, "tienda", "lista", tiendaOrden, tiendaBusca]; lectorTienda.running = true }
    Process { id: lectorTienda; onExited: if (raiz.tiendaOtraVez) { raiz.tiendaOtraVez = false; raiz.cargarTienda() }
        stdout: StdioCollector { onStreamFinished: { try { raiz.tienda = JSON.parse(text) } catch (e) { raiz.tienda = { error: Idioma.t("La tienda no responde") } } } } }   // the Centre's last tab (it goes back there when opened without asking for another)
    property bool cargando: false
    property string salidaTitulo: ""
    property string salida: ""
    property bool trabajando: false
    readonly property var c: d.conf || ({})
    readonly property var x: d.extra || ({})

    // Look editor: "irokai estilo ver|editar|restablecer" (share/estilo_editar.py validates every key and value)
    property var editor: null
    property string editorId: ""
    property bool editorPendiente: false
    // no id: the active look; if it isn't known yet (the Centre just opened), it loads as soon as the data arrives
    function cargarEditor(id) {
        editorId = id || d.estilo || ""
        editorPendiente = !editorId
        if (editorId) { lectorEd.command = [Irokai.bin, "estilo", "ver", editorId]; lectorEd.running = true }
    }
    onDChanged: if (editorPendiente && d.estilo) cargarEditor(d.estilo)
    function editar(clave, valor) {
        if (editor && editor.valores) { const v = Object.assign({}, editor.valores); v[clave] = "" + valor; editor = Object.assign({}, editor, { valores: v }) }
        encolar([Irokai.bin, "estilo", "editar", editorId, clave, "" + valor], "editor")
    }
    function restablecerEstilo() { encolar([Irokai.bin, "estilo", "restablecer", editorId], "editor") }
    Process { id: lectorEd; stdout: StdioCollector { onStreamFinished: { try { raiz.editor = JSON.parse(text) } catch (e) {} } } }
    property var arranque: []
    property string arranqueAviso: ""
    function cargarArranque() { if (!arr.running) arr.running = true }
    function cambiarArranque(orden, id) { encolar([Irokai.bin, "arranque", orden, id], "arranque") }
    Process { id: arr; command: [Irokai.bin, "arranque", "listar"]
        stdout: StdioCollector { onStreamFinished: { try { raiz.arranque = JSON.parse(text) } catch (e) {} } } }

    // Default apps (share/predeterminadas.py) and how each app opens (share/reglas_ventanas.py: Hyprland, sway, niri)
    property var predeterminadas: []
    property var reglas: []
    function cargarApps() { if (!pred.running) pred.running = true; if (!regl.running) regl.running = true }
    function ponerPredeterminada(tipo, archivo) {
        predeterminadas = predeterminadas.map(e => e.id === tipo ? Object.assign({}, e, { actual: archivo }) : e)
        encolar([Irokai.bin, "predeterminadas", "poner", tipo, archivo], "apps")
    }
    function ponerRegla(clase, clave, valor) {
        reglas = reglas.map(e => e.clase === clase ? Object.assign({}, e, { [clave]: valor }) : e)
        // dragging the opacity slider: only the last value is worth applying
        cola = cola.filter(t => !(t.tipo === "apps" && t.cmd[1] === "reglas" && t.cmd[2] === "poner" && t.cmd[3] === clase && t.cmd[4] === clave))
        encolar([Irokai.bin, "reglas", "poner", clase, clave, "" + valor], "apps")
    }
    function anadirRegla(clase) { encolar([Irokai.bin, "reglas", "anadir", clase], "apps") }
    function quitarRegla(clase) { encolar([Irokai.bin, "reglas", "quitar", clase], "apps") }
    Process { id: pred; command: [Irokai.bin, "predeterminadas", "listar"]
        stdout: StdioCollector { onStreamFinished: { if (raiz.pendienteApps()) return; try { raiz.predeterminadas = JSON.parse(text) } catch (e) {} } } }
    Process { id: regl; command: [Irokai.bin, "reglas", "listar"]
        stdout: StdioCollector { onStreamFinished: { if (raiz.pendienteApps()) return; try { raiz.reglas = JSON.parse(text) } catch (e) {} } } }
    // a list read while a change is still queued is already old: the queue reads it again when it empties
    function pendienteApps() { return (cambio.running && enCurso && enCurso.tipo === "apps") || cola.some(t => t.tipo === "apps") }

    // if a read is already in progress (one that started BEFORE the change), read again when it ends; otherwise the
    // Centre kept showing the previous state until the next change ("Qué pantallas usar" lagged one step behind)
    property bool releerOtraVez: false
    property string ultimoJson: ""
    function cargar() { if (lector.running) { releerOtraVez = true; return } cargando = true; lecturaDe = cambios; lector.running = true }
    // A read that started BEFORE your last change brings stale state, so it's discarded (the queue rereads when it's done).
    // Otherwise, touching two options in a row (pointer speed "Lenta" then "Normal") the reread from the first
    // arrived late and the control jumped back until the next read
    property int cambios: 0
    property int lecturaDe: 0
    // Changes are QUEUED. With a single process, changing something else while the previous change was being applied
    // (colours, mode, displays… take a while) silently dropped the second one. Now they all run in order and the real
    // state is reread when the queue empties. The control shows the new value immediately.
    property var cola: []
    property bool ocupado: cambio.running
    function encolar(cmd, tipo) { cola = cola.concat([{ cmd: cmd, tipo: tipo || "" }]); if (!cambio.running) siguiente() }
    property var enCurso: null
    property var relee: ({})
    function siguiente() {
        if (!cola.length) {
            const r = relee; relee = {}
            cargar(); if (r.editor) cargarEditor(editorId); if (r.arranque) cargarArranque(); if (r.apps) cargarApps()
            return
        }
        const t = cola[0]; cola = cola.slice(1); enCurso = t
        const n = Object.assign({}, relee); n[t.tipo || "centro"] = true; relee = n
        cambio.command = t.cmd; cambio.running = true; vigia.restart()
    }
    // if a command hangs, the queue doesn't stay stuck forever (nothing touched afterwards would apply)
    property bool cortada: false
    Timer { id: vigia; interval: 120000
        onTriggered: if (cambio.running) { raiz.cortada = true; cambio.running = false } }
    function ajuste(clave, valor) {
        const v = "" + valor, n = Object.assign({}, d)
        if (n.conf && clave in n.conf) n.conf = Object.assign({}, n.conf, { [clave]: v })
        if (n.extra && clave in n.extra) n.extra = Object.assign({}, n.extra, { [clave]: v })
        if (clave === "modo" || clave === "hz") n[clave] = v
        if (clave === "energia") n.energia = ({ ahorro: "power-saver", equilibrado: "balanced", rendimiento: "performance" })[v] || v
        if (clave === "PANTALLA_POS" && n.pantallas) n.pantallas = Object.assign({}, n.pantallas, { pos: v })
        cambios++; d = n; ultimoJson = ""     // (shows the new value now; if the command fails, the reread has to bring back the real one)
        encolar([Irokai.bin, "_ajuste", clave, v])
    }
    // Ctrl+Z after picking a palette: back to the previous one
    property string paletaAnterior: ""
    function recordarPaleta(p) { paletaAnterior = p || "fondo" }
    function deshacerPaleta() { if (paletaAnterior) { const a = paletaAnterior; ponerPaleta(a); paletaAnterior = "" } }
    function orden(args) { encolar([Irokai.bin].concat(args)) }
    // Picking a palette: the tile is marked at once (the real state is reread when the queue empties, ~1 s later)
    function ponerPaleta(id) {
        recordarPaleta(d.paleta); cambios++; ultimoJson = ""
        d = Object.assign({}, d, { paleta: id })
        orden(["paleta", "poner", id])
    }
    // Runs it and shows what it prints (diagnostics, apps…)
    // Asked again while another one is still working (a repair is never cut short): it runs when that one ends, and what
    // the first one prints isn't shown under the second one's title
    property var verLuego: null
    property string salidaDe: ""           // the command on screen ("diagnostico"): the title is already translated
    function ver(titulo, args) {
        salidaTitulo = titulo; salidaDe = args[0]; salida = ""; trabajando = true
        if (mirar.running) { verLuego = args; return }
        mirar.command = ["env", "NO_COLOR=1", Irokai.bin].concat(args); mirar.running = true
    }

    Process { id: lector; command: [Irokai.bin, "_centro-json"]
        // same as last time (the usual case when reopening the Centre): leave it alone. A new object rebuilt all 265 rows and
        // every row in the Bar tab rebuilt its buttons: ~230 ms with the main thread blocked on open
        stdout: StdioCollector { onStreamFinished: {
            if (raiz.lecturaDe === raiz.cambios && text !== raiz.ultimoJson) { try { raiz.d = JSON.parse(text); raiz.ultimoJson = text } catch (e) {} }
            raiz.cargando = false } }
        onExited: if (raiz.releerOtraVez) { raiz.releerOtraVez = false; raiz.cargando = true; lector.running = true } }
    Process { id: cambio
        stdout: StdioCollector { id: salCambio }
        stderr: StdioCollector { id: errCambio }
        onExited: (codigo) => {
            const t = raiz.enCurso
            vigia.stop()
            if (raiz.cortada && t) { raiz.cortada = false; Avisos.mostrar(Idioma.t("Se tardaba demasiado"), Idioma.t("Se paró «{}» para seguir con lo demás").replace("{}", t.cmd.filter(x => !/^(env$|IROKAI_|\/)/.test(x)).join(" ").slice(0, 80)), "alert"); raiz.siguiente(); return }
            if (t && t.tipo === "arranque") raiz.arranqueAviso = salCambio.text.trim()
            // if it fails, show it (a silent failure looked like a button that does nothing)
            if (codigo !== 0 && t) Avisos.mostrar(Idioma.t("No se pudo aplicar"), (errCambio.text || salCambio.text).replace(/\x1b\[[0-9;]*m/g, "").trim().split("\n").pop() || t.cmd.slice(1).join(" "), "alert")
            raiz.siguiente()
        } }
    Process { id: mirar
        stdout: StdioCollector { id: salMirar }
        stderr: StdioCollector { id: errMirar }
        onExited: {
            if (raiz.verLuego) { const a = raiz.verLuego; raiz.verLuego = null; raiz.ver(raiz.salidaTitulo, a); return }
            raiz.salida = [salMirar.text, errMirar.text].map(x => x.replace(/\x1b\[[0-9;]*m/g, "").replace(/\s+$/, "")).filter(Boolean).join("\n"); raiz.trabajando = false
        } }
}
