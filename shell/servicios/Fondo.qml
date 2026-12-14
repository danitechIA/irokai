pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// The desktop wallpaper is drawn by Irokai Shell. State in ~/.local/state/irokai/fondo-pantallas.json:
// {"todas": "/path.jpg", "pantallas": {"HDMI-A-1": "/other.jpg"}}
// When the main wallpaper changes it calls "irokai _gancho-fondo <path>" (colours and look).
Singleton {
    id: raiz
    property string actual: ""
    property var pantallas: ({})
    readonly property string transicion: Ajustes.a.fondoTransicion   // variado (a different one each time) | fundido | zoom | … | ninguna (Centre → Motion; list in Esquema.js)
    readonly property string archivoEstado: Quickshell.env("HOME") + "/.local/state/irokai/fondo-pantallas.json"
    property bool _listo: false

    // How light the wallpaper is (0 black … 1 white), for widget text drawn on top without a card (greeting,
    // big clock, weather): white on dark wallpapers and near-black on light ones (always-white text was unreadable
    // on a light wallpaper). ImageMagick measures it on a 32×32 copy (about 20 ms, only when it changes).
    property real claridad: 0.35
    readonly property bool claroDetras: claridad > 0.62
    function tinta(a) { return claroDetras ? Qt.rgba(0.07, 0.07, 0.08, a) : Qt.rgba(1, 1, 1, a) }
    readonly property color sombraTinta: claroDetras ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(0, 0, 0, 0.3)
    onActualChanged: if (/\.(jpe?g|png|webp|avif|bmp)$/i.test(actual)) { medir.command = ["magick", actual + "[0]", "-thumbnail", "32x32", "-colorspace", "gray", "-format", "%[fx:mean]", "info:"]; medir.running = true }
    Process { id: medir
        stdout: StdioCollector { onStreamFinished: { const v = parseFloat(text); if (v >= 0 && v <= 1) raiz.claridad = v } } }
    function rutaValida(r) { return typeof r === "string" && r.length > 1 && r.length < 4096 && r.charAt(0) === "/" && !/[\x00-\x1f]/.test(r) }
    function de(nombrePantalla) { return pantallas[nombrePantalla] || actual }
    // Only files that exist: "fondo poner /no/existe.png" left the desktop without a wallpaper and saved it as the default.
    // Checked with test -f before applying it.
    property var _pedido: null
    function poner(ruta, pantalla) {
        ruta = String(ruta || "").replace(/^file:\/\//, "")
        if (!rutaValida(ruta)) { console.warn("fondo: ruta no válida"); return }
        _pedido = [ruta, pantalla]
        if (!existe.running) { existe.command = ["test", "-f", ruta]; existe.running = true }
    }
    Process { id: existe
        onExited: (codigo) => { const p = raiz._pedido
            if (!p) return
            // another one arrived while checking: check that one (the latest wins)
            if (p[0] !== existe.command[2]) { existe.command = ["test", "-f", p[0]]; existe.running = true; return }
            raiz._pedido = null
            if (codigo === 0) raiz._aplicar(p[0], p[1]); else console.warn("fondo: no existe", p[0]) } }
    function _aplicar(ruta, pantalla) {
        if (pantalla && pantalla !== "todas") { const p = Object.assign({}, pantallas); p[pantalla] = ruta; pantallas = p }
        else {
            const cambia = ruta !== actual
            actual = ruta; pantallas = ({})
            if (cambia || true) Quickshell.execDetached([Irokai.bin, "_gancho-fondo", ruta])
        }
        guardar.restart()
    }

    Timer { id: guardar; interval: 300; onTriggered: estado.setText(JSON.stringify({ todas: raiz.actual, pantallas: raiz.pantallas }, null, 1)) }
    FileView {
        id: estado; path: raiz.archivoEstado; atomicWrites: true; printErrors: false; blockLoading: true
        onLoaded: { try { const j = JSON.parse(text())
            raiz.actual = raiz.rutaValida(j.todas) ? j.todas : ""
            const p = {}; if (j.pantallas && typeof j.pantallas === "object") for (const k in j.pantallas) if (raiz.rutaValida(j.pantallas[k])) p[k] = j.pantallas[k]
            raiz.pantallas = p } catch (e) {} }
    }
    // First run (or coming from Irokai 2.x): the last wallpaper Irokai set
    FileView {
        id: heredado; path: Quickshell.env("HOME") + "/.local/state/irokai/fondo"; printErrors: false; blockLoading: true
        // only a real path (with a damaged file it tried to open garbage)
        onLoaded: Qt.callLater(() => { const r = text().trim(); if (r && !raiz.actual && raiz.rutaValida(r)) raiz.actual = r })
    }
    IpcHandler {
        target: "fondo"
        function poner(ruta: string, pantalla: string): void { raiz.poner(ruta, pantalla) }
        function actual(pantalla: string): string { return pantalla ? raiz.de(pantalla) : raiz.actual }
        function transicion(t: string): void { Ajustes.fijar("fondoTransicion", t) }
    }
}
