pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Hace.js" as Hace
import "../nucleo"

// Weather from MET Norway (share/tiempo.py finds the city offline and downloads the forecast; commercial use allowed,
// attribution in share/AVISOS-TERCEROS.txt). City in Settings (empty = automatic, from the system time zone).
// Cached in ~/.cache/irokai/tiempo.json; downloaded every 30 min and when the city changes.
Singleton {
    id: raiz
    property var datos: null       // {ciudad, lat, lon, actual:{temp, codigo, viento, humedad, sensacion, dia}, horas:[…], dias:[…], hora}
    property string error: ""
    readonly property bool hay: datos !== null && datos.actual !== undefined
    readonly property string cache: Quickshell.env("HOME") + "/.cache/irokai/tiempo.json"

    // WMO codes → icon and text
    function icono(c, dia) {
        if (c === 0) return dia === false ? "󰖔" : "󰖙"
        if (c <= 2) return dia === false ? "󰼱" : "󰖕"
        if (c === 3) return "󰖐"
        if (c <= 48) return "󰖑"
        if (c <= 57) return "󰖗"
        if (c <= 67) return "󰖖"
        if (c <= 77) return "󰖘"
        if (c <= 82) return "󰖖"
        if (c <= 86) return "󰼶"
        return "󰖓"
    }
    function texto(c) {
        const t = { 0: "Despejado", 1: "Casi despejado", 2: "Algunas nubes", 3: "Nublado", 45: "Niebla", 48: "Niebla", 51: "Llovizna", 53: "Llovizna", 55: "Llovizna",
            61: "Lluvia débil", 63: "Lluvia", 65: "Lluvia fuerte", 66: "Lluvia helada", 67: "Lluvia helada", 71: "Nieve débil", 73: "Nieve", 75: "Nieve fuerte",
            77: "Granizo fino", 80: "Chubascos", 81: "Chubascos", 82: "Chubascos fuertes", 85: "Nevadas", 86: "Nevadas", 95: "Tormenta", 96: "Tormenta con granizo", 99: "Tormenta con granizo" }
        return t[c] || ""
    }
    function actualizar() { if (!proc.running) proc.running = true }

    // share/tiempo.py: locates (city or time zone) and downloads; output already has the shape of "datos"
    Process {
        id: proc
        environment: ({ CIUDAD: Ajustes.a.ciudad })
        command: ["python3", "-I", Irokai.share + "/tiempo.py"]
        stdout: StdioCollector { onStreamFinished: {
            if (!text) return
            try {
                const d = JSON.parse(text)
                if (!raiz.valido(d)) throw "forma"
                raiz.datos = d
                raiz.error = ""
                archivo.setText(JSON.stringify(raiz.datos))
            } catch (e) { raiz.error = "No se pudo leer el tiempo" }
        } }
        // 3 = city not found · 7 = offline (being offline used to say the city wasn't found)
        onExited: (codigo) => { if (codigo !== 0) { raiz.error = codigo === 3 ? (Ajustes.a.ciudad ? "No encuentro «" + Ajustes.a.ciudad + "»" : "No sé tu zona: pon tu ciudad") : "Sin conexión"; reintento.start() } }
    }
    FileView { id: archivo; path: raiz.cache; atomicWrites: true; printErrors: false
        // only if it has the right shape: a damaged file (or one from an old version) made the Hoy panel show "undefined°"
        // and throw errors; now it's discarded and fetched again
        onLoaded: { let d = null; try { d = JSON.parse(text()) } catch (e) {}
            if (!raiz.valido(d)) { raiz.actualizar(); return }
            raiz.datos = d; if (Date.now() - d.hora > 1800000) raiz.actualizar() }
        onLoadFailed: raiz.actualizar() }
    Timer { interval: 1800000; running: true; repeat: true; onTriggered: raiz.actualizar() }
    // Visible hours start at the current one even if the forecast was fetched a while ago (every 30 min:
    // at 15:10 the first entry was still "14:00")
    property real reloj: Date.now()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: raiz.reloj = Date.now() }
    // Stale data (offline for more than 2 h): say how old it is instead of passing it off as current
    function antiguedad() {
        if (!datos || !datos.hora || raiz.reloj - datos.hora < 7200000) return ""
        const h = Hace.hace(datos.hora, raiz.reloj)
        return "de " + (/^\d/.test(h) ? "hace " + h : h)
    }
    function valido(d) {
        const num = (x) => typeof x === "number" && isFinite(x)
        return !!d && typeof d === "object" && num(d.hora) && !!d.actual && typeof d.actual === "object" && num(d.actual.temp)
            && Array.isArray(d.dias) && d.dias.every(x => x && num(x.min) && num(x.max) && typeof x.fecha === "string")
            && Array.isArray(d.horas) && d.horas.every(x => x && num(x.temp) && typeof x.hora === "string")
    }
    function proximas(n) {
        const h = datos && datos.horas ? datos.horas : []
        return h.filter(x => x.ts === undefined || x.ts > raiz.reloj - 3600000).slice(0, n)
    }
    // offline at startup: retry after 2 min (not half an hour) and, as soon as the network is back, right away
    Timer { id: reintento; interval: 120000; onTriggered: raiz.actualizar() }
    Connections { target: Red
        function onTipoChanged() { if (Red.tipo !== "ninguna" && (!raiz.hay || raiz.error || Date.now() - raiz.datos.hora > 1200000)) vuelta.restart() } }
    Timer { id: vuelta; interval: 4000; onTriggered: raiz.actualizar() }   // (a few seconds so the network can resolve names)
    Connections { target: Ajustes.a; function onCiudadChanged() { raiz.actualizar() } }
    IpcHandler {
        target: "tiempo"
        // through the schema and capped (anything used to be saved: 5,000 characters, newlines)
        function ciudad(c: string): string {
            c = String(c || "").replace(/[\x00-\x1f]/g, " ").trim()
            if (c.length > 80) return "error: nombre de ciudad demasiado largo"
            Ajustes.fijar("ciudad", c === "auto" ? "" : c); Ajustes.guardar(); return ""
        }
        function actualizar(): void { raiz.actualizar() }
        function resumen(): string { return raiz.hay ? raiz.datos.ciudad + ": " + raiz.datos.actual.temp + "°, " + raiz.texto(raiz.datos.actual.codigo) : raiz.error }
    }
}
