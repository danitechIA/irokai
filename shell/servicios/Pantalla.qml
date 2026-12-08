pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../nucleo"

// Luz nocturna, filtros de accesibilidad (shader de Hyprland, sin programas extra), brillo y cafeína
Singleton {
    id: raiz
    readonly property string cache: Quickshell.env("HOME") + "/.cache/irokai"
    property real brillo: 1
    property bool hayBrillo: false
    property bool cafeina: false
    // Modo presentación: cafeína + No molestar + widgets escondidos (sin guardarlo), y al quitarlo todo vuelve a como estaba
    property bool presentando: false
    property var antesDePresentar: ({})
    function presentar(si) {
        if (si === presentando) return
        // los widgets se esconden mirando «presentando» (Widgets.qml), sin tocar el ajuste guardado: antes, si el
        // escritorio se reiniciaba a mitad de una presentación, se quedaban ocultos para siempre
        if (si) { antesDePresentar = { cafeina: cafeina, noMolestar: Ajustes.a.noMolestar }
                  cafeina = true; Ajustes.a.noMolestar = true }
        else { const a = antesDePresentar; cafeina = !!a.cafeina; Ajustes.a.noMolestar = !!a.noMolestar }
        presentando = si
    }
    signal osdPrueba()      // el aviso de volumen con un valor de ejemplo (pruebas: no toca el volumen de verdad)
    IpcHandler { target: "osd"; function probar(): void { raiz.osdPrueba() } }
    readonly property bool nocheAhora: {
        const a = Ajustes.a
        if (!a.luzNocturna) return false
        if (!a.luzNocturnaHorario) return true
        if (Reloj.fecha.getTime() < raiz.luzForzadaHasta) return true   // encendida a mano fuera de su horario
        const h = Reloj.fecha.getHours() + Reloj.fecha.getMinutes() / 60
        // con el sol de tu ciudad (Tiempo baja la salida y la puesta de cada día): de la puesta a la salida
        const hora = (t) => { const p = String(t || "").split(":"); return p.length >= 2 ? (+p[0]) + (+p[1]) / 60 : NaN }
        // (el día de hoy por su fecha: con el tiempo guardado de ayer, dias[0] era ayer)
        const dias = (a.luzSol && Tiempo.hay && Tiempo.datos.dias) || []
        const f = Reloj.fecha, iso = f.getFullYear() + "-" + String(f.getMonth() + 1).padStart(2, "0") + "-" + String(f.getDate()).padStart(2, "0")
        const hoy = dias.find(d => d.fecha === iso) || dias[0]
        const pone = hoy ? hora(hoy.pone) : NaN, sale = hoy ? hora(hoy.sale) : NaN
        if (!isNaN(pone) && !isNaN(sale)) return h >= pone || h < sale
        if (a.luzDesde === a.luzHasta) return true      // (desde las 21 hasta las 21: todo el día; antes, nunca)
        return a.luzDesde > a.luzHasta ? (h >= a.luzDesde || h < a.luzHasta) : (h >= a.luzDesde && h < a.luzHasta)
    }
    // Encenderla a mano (ajustes rápidos, barra, Super+Alt+N) fuera de su horario la enciende YA, hasta el final del tramo
    // nocturno (la hora «hasta» o la salida del sol); antes se marcaba el botón y la pantalla seguía igual hasta las 21 h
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
    function alternarLuz(v) {       // v: true/false, o nada para alternar lo que se ve
        const quiero = v === undefined ? !nocheAhora : v
        if (quiero) { Ajustes.a.luzNocturna = true; if (!nocheAhora) luzForzadaHasta = finDelTramo() }
        else { luzForzadaHasta = 0; Ajustes.a.luzNocturna = false }
        Ajustes.guardar()
    }
    readonly property string clave: (nocheAhora ? Ajustes.a.luzCalidez : 0) + ":" + Ajustes.a.filtro
    onClaveChanged: aplicar.restart()

    // Monitores externos con DDC/CI (ddcutil): [{bus, nombre, brillo}]. Se buscan una vez, cuando se abren los ajustes rápidos
    property var externos: []
    property bool externosBuscados: false
    function buscarExternos() { if (!externosBuscados && !ddc.running) { externosBuscados = true; ddc.running = true } }
    function brilloExterno(bus, v) {
        v = Math.max(0, Math.min(1, v))
        externos = externos.map(e => e.bus === bus ? Object.assign({}, e, { brillo: v }) : e)
        ddcPoner.pendiente = [bus, Math.round(v * 100)]; ddcPoner.restart()      // al soltar: DDC es lento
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
        if (!isFinite(v)) return   // «brillo abc» daba NaN (auditoría de robustez)
        v = Math.max(0.03, Math.min(1, v)); brillo = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"])
    }

    Timer { id: aplicar; interval: 120; onTriggered: {
        if (Quickshell.env("IROKAI_DEV")) return   // una copia de pruebas no toca los filtros de la pantalla de verdad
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

    // Luz del teclado (portátiles: asus::kbd_backlight, tpacpi::kbd_backlight…): niveles 0..max, con brightnessctl
    property string teclado: ""
    property int tecladoNivel: 0
    property int tecladoMax: 0
    property int tecladoUltimo: 0       // el nivel que tenías: apagar y encender vuelve a él (antes, siempre al máximo)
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
    // el brillo de verdad (lo cambian también las teclas, hypridle al atenuar u otros programas): al arrancar y cada vez
    // que se abren los ajustes rápidos; antes el deslizador se quedaba con el valor del arranque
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
        // por el esquema (antes se guardaba cualquier texto; auditoría de robustez)
        function filtro(f: string): string { if (!Ajustes.fijar("filtro", f)) return "error: filtro no válido"; Ajustes.guardar(); return "" }
        function brillo(v: string): void { const n = parseFloat(v); raiz.fijarBrillo(/^[+-]/.test(v) ? raiz.brillo + n : n) }
        // luz del teclado: «+», «-», un nivel (0..max) o «alternar» (apagada ↔ la máxima)
        function teclado(v: string): void {
            if (v === "+" || v === "-") raiz.luzTeclado(raiz.tecladoNivel + (v === "+" ? 1 : -1))
            else if (v === "alternar") raiz.alternarTeclado()
            else if (!isNaN(parseInt(v))) raiz.luzTeclado(parseInt(v))
        }
    }
    // Cafeína: la pantalla no se apaga ni se bloquea mientras esté encendida
    PanelWindow {
        id: ventanaCafeina
        visible: raiz.cafeina; implicitWidth: 1; implicitHeight: 1; color: "transparent"
        exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Background; WlrLayershell.namespace: "irokai-cafeina"
        mask: Region {}
        IdleInhibitor { enabled: raiz.cafeina; window: ventanaCafeina }
    }
}
