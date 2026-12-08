pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Datos del Centro: «irokai _centro-json» (estética, modo, ajustes, estéticas, perfiles…) y cambios con «irokai _ajuste»
Singleton {
    id: raiz
    property var d: ({})
    property string ultimaPestana: ""
    // Tienda (irokai tienda lista): {presets: [{id, nombre, autor, likes, descargas, captura (ruta local)…}], error}
    property var tienda: ({})
    property var tiendaMeGusta: ({})     // ids con ♥ en esta sesión (para marcarlos al momento)
    // al menos 0,6 s de «Cargando…»: la tienda contesta en 0,16 s y «Reintentar» parecía no hacer nada (04/12/2026)
    property bool tiendaCargando: lectorTienda.running || tiendaMinimo.running
    Timer { id: tiendaMinimo; interval: 600 }
    property string tiendaOrden: "tendencia"
    property string tiendaBusca: ""
    function cargarTienda() { tiendaMinimo.restart(); if (!lectorTienda.running) { lectorTienda.command = [Irokai.bin, "tienda", "lista", tiendaOrden, tiendaBusca]; lectorTienda.running = true } }
    Process { id: lectorTienda; stdout: StdioCollector { onStreamFinished: { try { raiz.tienda = JSON.parse(text) } catch (e) { raiz.tienda = { error: "La tienda no responde" } } } } }   // la última pestaña del Centro (vuelve a ella al abrirlo sin pedir otra)
    property bool cargando: false
    property string salidaTitulo: ""
    property string salida: ""
    property bool trabajando: false
    readonly property var c: d.conf || ({})
    readonly property var x: d.extra || ({})

    // Editor de estéticas: «irokai estilo ver|editar|restablecer» (share/estilo_editar.py valida cada clave y valor)
    property var editor: null
    property string editorId: ""
    property bool editorPendiente: false
    // sin id: la estética activa; si aún no se sabe cuál es (el Centro acaba de abrirse), se carga en cuanto llegan los datos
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

    // si ya se está leyendo (una lectura que empezó ANTES del cambio), se vuelve a leer al acabar: antes se saltaba y el
    // Centro enseñaba el estado de antes hasta el siguiente cambio (03/12/2026: «Qué pantallas usar» iba un paso por detrás)
    property bool releerOtraVez: false
    property string ultimoJson: ""
    function cargar() { if (lector.running) { releerOtraVez = true; return } cargando = true; lecturaDe = cambios; lector.running = true }
    // Una lectura que empezó ANTES de tu último cambio trae el estado viejo: se descarta (al acabar la cola se relee).
    // Antes, al tocar dos opciones seguidas (velocidad del puntero «Lenta» y luego «Normal»), la relectura de la primera
    // llegaba tarde y el control volvía a la anterior hasta la siguiente lectura (auditoría 07/12/2026)
    property int cambios: 0
    property int lecturaDe: 0
    // Cambios en COLA: antes había un solo proceso y, si cambiabas otra cosa mientras se aplicaba la anterior (colores, modo,
    // pantallas… tardan), la segunda se perdía sin avisar. Ahora se aplican todas, en orden, y al acabar la cola se relee
    // el estado real. El control enseña el valor nuevo al instante (antes volvía atrás hasta que terminaba la orden).
    property var cola: []
    property bool ocupado: cambio.running
    function encolar(cmd, tipo) { cola = cola.concat([{ cmd: cmd, tipo: tipo || "" }]); if (!cambio.running) siguiente() }
    property var enCurso: null
    property var relee: ({})
    function siguiente() {
        if (!cola.length) {
            const r = relee; relee = {}
            cargar(); if (r.editor) cargarEditor(editorId); if (r.arranque) cargarArranque()
            return
        }
        const t = cola[0]; cola = cola.slice(1); enCurso = t
        const n = Object.assign({}, relee); n[t.tipo || "centro"] = true; relee = n
        cambio.command = t.cmd; cambio.running = true; vigia.restart()
    }
    // si una orden se cuelga, la cola no se queda parada para siempre (todo lo que tocases después no se aplicaba)
    property bool cortada: false
    Timer { id: vigia; interval: 120000
        onTriggered: if (cambio.running) { raiz.cortada = true; cambio.running = false } }
    function ajuste(clave, valor) {
        const v = "" + valor, n = Object.assign({}, d)
        if (n.conf && clave in n.conf) n.conf = Object.assign({}, n.conf, { [clave]: v })
        if (n.extra && clave in n.extra) n.extra = Object.assign({}, n.extra, { [clave]: v })
        if (clave === "modo" || clave === "hz") n[clave] = v
        if (clave === "PANTALLA_POS" && n.pantallas) n.pantallas = Object.assign({}, n.pantallas, { pos: v })
        cambios++; d = n; ultimoJson = ""     // (enseña ya el valor nuevo; si la orden falla, la relectura tiene que devolver el de verdad)
        encolar([Irokai.bin, "_ajuste", clave, v])
    }
    function orden(args) { encolar([Irokai.bin].concat(args)) }
    // Ejecuta y enseña lo que dice (diagnóstico, apps…)
    function ver(titulo, args) { salidaTitulo = titulo; salida = ""; trabajando = true; mirar.command = ["env", "NO_COLOR=1", Irokai.bin].concat(args); mirar.running = true }

    Process { id: lector; command: [Irokai.bin, "_centro-json"]
        // igual que la vez anterior (lo normal al reabrir el Centro): no se toca. Un objeto nuevo rehacía las 265 filas y
        // cada fila de la pestaña Barra volvía a montar sus botones: ~230 ms con el hilo principal parado al abrir (04/12/2026)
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
            if (raiz.cortada && t) { raiz.cortada = false; Avisos.mostrar("Se tardaba demasiado", "Se paró «" + t.cmd.slice(1).join(" ") + "» para seguir con lo demás", "alert"); raiz.siguiente(); return }
            if (t && t.tipo === "arranque") raiz.arranqueAviso = salCambio.text.trim()
            // si falla, que se vea (antes fallaba en silencio y parecía que el botón no hacía nada)
            if (codigo !== 0 && t) Avisos.mostrar("No se pudo aplicar", (errCambio.text || salCambio.text).replace(/\x1b\[[0-9;]*m/g, "").trim().split("\n").pop() || t.cmd.slice(1).join(" "), "alert")
            raiz.siguiente()
        } }
    Process { id: mirar
        stdout: StdioCollector { onStreamFinished: { raiz.salida = text.replace(/\x1b\[[0-9;]*m/g, ""); raiz.trabajando = false } }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) raiz.salida += "\n" + text.replace(/\x1b\[[0-9;]*m/g, "") } }
}
