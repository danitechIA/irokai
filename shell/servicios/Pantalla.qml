pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../nucleo"

// Night light, accessibility filters (Hyprland shader, no extra programs), brightness and caffeine
Singleton {
    id: raiz
    readonly property string cache: Quickshell.env("HOME") + "/.cache/irokai"
    property real brillo: 1
    property bool hayBrillo: false
    property bool cafeina: false
    // Presentation mode: caffeine + Do not disturb + widgets hidden (not saved); turning it off restores everything
    property bool presentando: false
    property var antesDePresentar: ({})
    function presentar(si) {
        if (si === presentando) return
        // widgets hide by looking at "presentando" (Widgets.qml) without touching the saved setting: if the
        // desktop restarted mid-presentation they would otherwise stay hidden for good
        if (si) { antesDePresentar = { cafeina: cafeina, noMolestar: Ajustes.a.noMolestar }
                  cafeina = true; Ajustes.a.noMolestar = true }
        else { const a = antesDePresentar; cafeina = !!a.cafeina; Ajustes.a.noMolestar = !!a.noMolestar }
        presentando = si
    }
    signal osdPrueba()      // the volume OSD with a sample value (tests: doesn't touch the real volume)
    IpcHandler { target: "osd"; function probar(): void { raiz.osdPrueba() } }
    readonly property bool nocheAhora: {
        const a = Ajustes.a
        if (!a.luzNocturna) return false
        if (!a.luzNocturnaHorario) return true
        if (Reloj.fecha.getTime() < raiz.luzForzadaHasta) return true   // turned on by hand outside its schedule
        const h = Reloj.fecha.getHours() + Reloj.fecha.getMinutes() / 60
        // with your city's sun (Tiempo fetches each day's sunrise and sunset): from sunset to sunrise
        const hora = (t) => { const p = String(t || "").split(":"); return p.length >= 2 ? (+p[0]) + (+p[1]) / 60 : NaN }
        // (today picked by date: with yesterday's cached weather, dias[0] was yesterday)
        const dias = (a.luzSol && Tiempo.hay && Tiempo.datos.dias) || []
        const f = Reloj.fecha, iso = f.getFullYear() + "-" + String(f.getMonth() + 1).padStart(2, "0") + "-" + String(f.getDate()).padStart(2, "0")
        const hoy = dias.find(d => d.fecha === iso) || dias[0]
        const pone = hoy ? hora(hoy.pone) : NaN, sale = hoy ? hora(hoy.sale) : NaN
        if (!isNaN(pone) && !isNaN(sale)) return h >= pone || h < sale
        if (a.luzDesde === a.luzHasta) return true      // (from 21 to 21: all day)
        return a.luzDesde > a.luzHasta ? (h >= a.luzDesde || h < a.luzHasta) : (h >= a.luzDesde && h < a.luzHasta)
    }
    // Turning it on by hand (quick settings, bar, Super+Alt+N) outside its schedule turns it on NOW, until the end of the
    // night window (the "hasta" time or sunrise); otherwise the button lit up and the screen stayed the same until 21:00
    property real luzForzadaHasta: 0
    function finDelTramo() {
        const a = Ajustes.a, f = new Date(Reloj.fecha.getTime())
        const dias = (a.luzSol && Tiempo.hay && Tiempo.datos.dias) || []
        const sale = dias.length ? String(dias[0].sale || "").split(":") : []
        const h = sale.length >= 2 ? +sale[0] : a.luzHasta, m = sale.length >= 2 ? +sale[1] : 0
        const fin = new Date(f.getFullYear(), f.getMonth(), f.getDate(), h, m)
        if (fin.getTime() <= f.getTime()) fin.setDate(fin.getDate() + 1)
        return fin.getTime()
    }
    function alternarLuz(v) {       // v: true/false, or nothing to toggle what's shown
        const quiero = v === undefined ? !nocheAhora : v
        if (quiero) { Ajustes.a.luzNocturna = true; if (!nocheAhora) luzForzadaHasta = finDelTramo() }
        else { luzForzadaHasta = 0; Ajustes.a.luzNocturna = false }
        Ajustes.guardar()
    }
    readonly property string clave: (nocheAhora ? Ajustes.a.luzCalidez : 0) + ":" + Ajustes.a.filtro
    onClaveChanged: aplicar.restart()

    // External monitors with DDC/CI (ddcutil): [{bus, nombre, brillo}]. Looked up once, when quick settings open
    property var externos: []
    property bool externosBuscados: false
    function buscarExternos() { if (!externosBuscados && !ddc.running) { externosBuscados = true; ddc.running = true } }
    function brilloExterno(bus, v) {
        v = Math.max(0, Math.min(1, v))
        externos = externos.map(e => e.bus === bus ? Object.assign({}, e, { brillo: v }) : e)
        ddcPoner.pendiente = [bus, Math.round(v * 100)]; ddcPoner.restart()      // on release: DDC is slow
    }
    Timer { id: ddcPoner; property var pendiente: null; interval: 250
        onTriggered: if (pendiente) Quickshell.execDetached(["ddcutil", "--bus", "" + pendiente[0], "--noverify", "setvcp", "10", "" + pendiente[1]]) }
    Process {
        id: ddc
        command: ["sh", "-c", "command -v ddcutil >/dev/null || exit 0; ddcutil detect --terse 2>/dev/null | awk '/^Display/{d=1} /^Invalid/{d=0} d&&/I2C bus/{b=$3} d&&/Monitor:/{sub(/.*Monitor: */,\"\"); print b\"|\"$0}' | while IFS='|' read -r b m; do n=${b##*-}; v=$(ddcutil --bus $n getvcp 10 --terse 2>/dev/null | awk '{print $4\"/\"$5}'); echo \"$n|$m|$v\"; done"]
        stdout: StdioCollector { onStreamFinished: {
            raiz.externos = text.trim().split("\n").filter(l => l).map(l => { const c = l.split("|"), v = (c[2] || "50/100").split("/")
                return { bus: parseInt(c[0]), nombre: (c[1] || "Monitor").split(":")[1] || c[1], brillo: (parseInt(v[0]) || 50) / (parseInt(v[1]) || 100) } })
        } }
    }
    function fijarBrillo(v) {
        if (!isFinite(v)) return   // "brillo abc" gave NaN
        v = Math.max(0.03, Math.min(1, v)); brillo = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"])
    }

    Timer { id: aplicar; interval: 120; onTriggered: {
        if (Quickshell.env("IROKAI_DEV")) return   // a test copy doesn't touch the real display filters
        const calidez = raiz.nocheAhora ? Ajustes.a.luzCalidez : 0
        const filtros = ["ninguno", "grises", "protanopia", "deuteranopia", "tritanopia", "invertir"]
        const f = Math.max(0, filtros.indexOf(Ajustes.a.filtro))
        if (calidez <= 0 && f === 0) { Hypr.ajustar("decoration:screen_shader", ""); return }
        const ruta = raiz.cache + "/filtro.frag"
        shader.setText(base.text().replace("@CALIDEZ@", calidez.toFixed(2)).replace("@FILTRO@", f))
        Hypr.ajustar("decoration:screen_shader", ruta)
    } }
    FileView { id: base; path: Qt.resolvedUrl("../shaders/filtro.frag").toString().replace("file://", ""); blockLoading: true }
    FileView { id: shader; path: raiz.cache + "/filtro.frag"; atomicWrites: true; printErrors: false }

    // Keyboard backlight (laptops: asus::kbd_backlight, tpacpi::kbd_backlight…): levels 0..max, via brightnessctl
    property string teclado: ""
    property int tecladoNivel: 0
    property int tecladoMax: 0
    property int tecladoUltimo: 0       // the level you had: off and on returns to it
    function alternarTeclado() { luzTeclado(tecladoNivel > 0 ? 0 : (tecladoUltimo || tecladoMax)) }
    function luzTeclado(n) {
        if (!teclado) return
        tecladoNivel = Math.max(0, Math.min(tecladoMax, Math.round(n)))
        if (tecladoNivel > 0) tecladoUltimo = tecladoNivel
        Quickshell.execDetached(["brightnessctl", "-q", "-d", teclado, "set", String(tecladoNivel)])
    }
    Process {
        id: leerTeclado
        running: true
        command: ["sh", "-c", "brightnessctl -m -c leds -l 2>/dev/null | grep -m1 kbd_backlight"]
        stdout: StdioCollector { onStreamFinished: { const c = text.trim().split(","); if (c.length >= 5 && parseInt(c[4]) > 0) {
            raiz.teclado = c[0]; raiz.tecladoNivel = parseInt(c[2]) || 0; raiz.tecladoMax = parseInt(c[4])
            if (raiz.tecladoNivel > 0) raiz.tecladoUltimo = raiz.tecladoNivel } } }
    }
    // the real brightness (keys, hypridle dimming or other programs change it too): at startup and whenever
    // quick settings open; otherwise the slider kept the startup value
    function releerBrillo() { if (!leerBrillo.running) leerBrillo.running = true; if (!leerTeclado.running) leerTeclado.running = true }
    Process {
        id: leerBrillo
        running: true
        command: ["sh", "-c", "brightnessctl -m -c backlight info 2>/dev/null | cut -d, -f4"]
        stdout: StdioCollector { onStreamFinished: { const v = parseInt(text); if (!isNaN(v)) { raiz.hayBrillo = true; raiz.brillo = v / 100 } } }
    }

    IpcHandler {
        target: "pantalla"
        function luzNocturna(v: string): void { raiz.alternarLuz(v === "si" ? true : v === "no" ? false : undefined) }
        function luzEstado(): string { return JSON.stringify({ ajuste: Ajustes.a.luzNocturna, ahora: raiz.nocheAhora, hasta: raiz.luzForzadaHasta }) }
        function cafeina(v: string): void { raiz.cafeina = v === "si" ? true : v === "no" ? false : !raiz.cafeina }
        function presentacion(v: string): void { raiz.presentar(v === "si" ? true : v === "no" ? false : !raiz.presentando) }
        // through the schema (validated, not any text)
        function filtro(f: string): string { if (!Ajustes.fijar("filtro", f)) return "error: filtro no válido"; Ajustes.guardar(); return "" }
        function brillo(v: string): void { const n = parseFloat(v); raiz.fijarBrillo(/^[+-]/.test(v) ? raiz.brillo + n : n) }
        // keyboard backlight: "+", "-", a level (0..max) or "alternar" (off ↔ max)
        function teclado(v: string): void {
            if (v === "+" || v === "-") raiz.luzTeclado(raiz.tecladoNivel + (v === "+" ? 1 : -1))
            else if (v === "alternar") raiz.alternarTeclado()
            else if (!isNaN(parseInt(v))) raiz.luzTeclado(parseInt(v))
        }
    }
    // Caffeine: the screen doesn't turn off or lock while it's on
    PanelWindow {
        id: ventanaCafeina
        visible: raiz.cafeina; implicitWidth: 1; implicitHeight: 1; color: "transparent"
        exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Background; WlrLayershell.namespace: "irokai-cafeina"
        mask: Region {}
        IdleInhibitor { enabled: raiz.cafeina; window: ventanaCafeina }
    }
}
