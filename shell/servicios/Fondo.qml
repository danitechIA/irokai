pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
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

    // How light the wallpaper is (0 black … 1 white), for what is drawn right on top of it: white ink on the dark parts,
    // near-black on the light ones. ImageMagick shrinks it to LADO×LADO greys (some 20 ms, only when it changes), so each
    // widget looks at its own piece: with one average for all, a clock over dark hills under a bright sky came out black.
    readonly property int lado: 16
    property var grises: []                     // LADO×LADO values, by rows; empty = not measured (a video)
    property var ruidos: []                     // same grid: how much the greys jump about inside each piece (0 flat … 0.5 black and white lines)
    readonly property real claridad: grises.length ? grises.reduce((s, v) => s + v, 0) / grises.length : 0.35
    // around a widget (its "x" and "y" are its centre, 0 to 1); without a widget, the whole picture
    function claridadEn(d) {
        if (!grises.length || !d || typeof d.x !== "number" || typeof d.y !== "number") return claridad
        const cx = Math.max(0, Math.min(lado - 1, Math.floor(d.x * lado))), cy = Math.max(0, Math.min(lado - 1, Math.floor(d.y * lado)))
        let s = 0, n = 0
        for (let j = Math.max(0, cy - 1); j <= Math.min(lado - 1, cy + 1); j++) for (let i = Math.max(0, cx - 1); i <= Math.min(lado - 1, cx + 1); i++) { s += grises[j * lado + i]; n++ }
        return s / n
    }
    function claroEn(d) { return claridadEn(d) > 0.55 }
    // (d.velado: a widget with a veil under it, see Widgets.qml: what counts is the veil, not the wallpaper)
    function tinta(a, d) { return d && d.velado ? Paleta.alfa(Paleta.texto, a) : claroEn(d) ? Qt.rgba(0.07, 0.07, 0.08, a) : Qt.rgba(1, 1, 1, a) }
    // mid-tones where neither white nor black text reaches 7:1 (their muted lines would fall under 4.5): a shadow isn't enough there
    // (dark ink asks for more: the darkened widgets end up dark grey, not black)
    function tonoMedio(d) { const l = Math.pow(claridadEn(d), 2.2); return grises.length > 0 && 1.05 / (l + 0.05) < 7 && (l + 0.05) / 0.055 < 9 }
    // half over the sun, half over the night sky: the average picks one ink and the other half can't be read. x, y, w, h: the
    // widget's box, 0 to 1. True when a sixth of it, or a third of one
    // of its lines, falls where that ink stays under 3:1
    // or when it's full of strokes (a manga page: 0.22 to 0.25 on average; skies and hills stay under 0.12): thin letters get lost among them
    function partido(d, x, y, w, h) {
        if (!grises.length || !(w > 0) || !(h > 0)) return false
        const claro = claroEn(d), de = v => Math.max(0, Math.min(lado - 1, Math.floor(v * lado)))
        const x0 = de(x), x1 = de(x + w - 0.001)
        let mal = 0, n = 0, ruido = 0
        for (let j = de(y); j <= de(y + h - 0.001); j++) {
            let fila = 0, trazos = 0
            for (let i = x0; i <= x1; i++) { const g = grises[j * lado + i]; trazos += ruidos[j * lado + i] || 0; if (claro ? g < 0.37 : g > 0.58) fila++ }
            if (fila * 3 >= x1 - x0 + 1) return true        // a whole line of text sits on it (the date, under a big weekday)
            if (trazos / (x1 - x0 + 1) > (claro ? 0.15 : 0.24)) return true      // or among branches and blossom
            mal += fila; ruido += trazos; n += x1 - x0 + 1
        }
        return mal / n >= 1 / 6 || ruido / n > (claro ? 0.11 : 0.16)       // (dark ink on white suffers sooner: the muted lines are grey)
    }
    // A palette colour drawn right on the wallpaper. The palette comes from that same picture, so a pink accent over pink blossom
    // couldn't be seen: it moves towards the ink that reads there, just as much as it takes to reach
    // "min": 3:1 for big signs, 4.5:1 for text
    function luz(c) { const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b) }
    function legible(c, d, min) {
        if (!grises.length || (d && d.velado)) return c
        const l = Math.pow(claridadEn(d), 2.2), hacia = tinta(1, d)
        let r = c
        for (let t = 0; t <= 1; t += 0.1) {
            r = Qt.rgba(c.r + (hacia.r - c.r) * t, c.g + (hacia.g - c.g) * t, c.b + (hacia.b - c.b) * t, 1)
            const k = luz(r)
            if ((Math.max(k, l) + 0.05) / (Math.min(k, l) + 0.05) >= (min || 3)) break
        }
        return r
    }
    // the widgets' "text colour" option: acento|secundario|terciario|negro|blanco, anything else = whatever reads on this wallpaper
    function tintaDe(c, a, d) {
        const tono = c === "acento" ? Paleta.acento : c === "secundario" ? Paleta.secundario : c === "terciario" ? Paleta.terciario : null
        return tono !== null ? Paleta.alfa(legible(tono, d, 4.5), a)
             : c === "negro" ? Qt.rgba(0.07, 0.07, 0.08, a) : c === "blanco" ? Qt.rgba(1, 1, 1, a) : tinta(a, d)
    }
    function sombraTinta(d) { return d && d.velado ? "transparent" : claroEn(d) ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(0, 0, 0, 0.3) }
    // A box or bar of the palette's background, as see-through as asked but never so much that its own text stops reading
    // over this wallpaper: a dark one needs body over the bright parts, a light one over the dark parts. "borde" = the
    // edge a bar is on (arriba|abajo|izquierda|derecha); it answers to the worst quarter of what's behind it. The limit leaves
    // room for the muted and accent texts too, not just the white one (at 0.42 a box over cream was a dull grey).
    // (worked out once per wallpaper: velo() runs for every box on every frame of a colour change, and sorting here each time
    // took 150 ms per wallpaper, right during its transition)
    readonly property var cuartos: {            // edge ("" = the whole picture) → average of its [darkest, lightest] quarter
        const r = {}, n = lado, g = grises
        if (!g.length) return r
        const de = { "": () => true, arriba: (x, y) => y === 0, abajo: (x, y) => y === n - 1, izquierda: x => x === 0, derecha: x => x === n - 1 }
        for (const b in de) {
            const v = g.filter((_, i) => de[b](i % n, Math.floor(i / n))).sort((p, q) => p - q), k = Math.max(1, v.length >> 2)
            const media = l => l.reduce((s, x) => s + x, 0) / l.length
            r[b] = [media(v.slice(0, k)), media(v.slice(-k))]
        }
        return r
    }
    function velo(op, borde) {
        if (!grises.length) return op
        const c = (cuartos[borde] || cuartos[""])[Paleta.claro ? 0 : 1]
        const f = 0.299 * Paleta.fondo.r + 0.587 * Paleta.fondo.g + 0.114 * Paleta.fondo.b
        const falta = Paleta.claro ? (c < 0.76 && f > c ? (0.76 - c) / (f - c) : 0) : (c > 0.3 && c > f ? (c - 0.3) / (c - f) : 0)
        return Math.max(op, Math.min(1, falta))
    }
    onActualChanged: {
        // (a video has no picture to measure: back to the middle, not to what the previous wallpaper was)
        if (!/\.(jpe?g|png|webp|avif|bmp|gif)$/i.test(actual)) { grises = []; ruidos = []; return }
        medir.running = false
        medir.command = ["magick", actual + "[0]", "-thumbnail", "512x512!", "-colorspace", "gray", "-depth", "16",
            "(", "-clone", "0", "-evaluate", "pow", "2", ")", "-scale", lado + "x" + lado + "!", "-append", "-compress", "none", "pgm:-"]      // the averages and, below, the averages of the squares
        medir.running = true
    }
    Process { id: medir
        stdout: StdioCollector { onStreamFinished: { const m = raiz.medidas(text); if (m) { raiz.ruidos = m[1]; raiz.grises = m[0] } } } }
    function medidas(texto) {                   // P2 width height max, then the two grids → [greys, noise] or null
        const v = texto.trim().split(/\s+/), n = lado * lado, max = Number(v[3])
        if (v[0] !== "P2" || v.length !== 4 + 2 * n || !(max > 0)) return null
        const t = v.slice(4).map(x => Math.max(0, Math.min(1, Number(x) / max || 0))), g = t.slice(0, n)
        return [g, g.map((x, i) => Math.sqrt(Math.max(0, t[n + i] - x * x)))]
    }
    function rutaValida(r) { return typeof r === "string" && r.length > 1 && r.length < 4096 && r.charAt(0) === "/" && !/[\x00-\x1f]/.test(r) }
    function de(nombrePantalla) { return pantallas[nombrePantalla] || actual }
    // Only files that exist: "fondo poner /no/existe.png" left the desktop without a wallpaper and saved it as the default.
    // Checked with test -f before applying it.
    property var _pedido: null
    // where the pointer was when the wallpaper was asked for ({x, y} in layout coordinates), or null: each display's
    // transition opens from there ("De dónde sale el cambio"). Only Hyprland tells where the pointer is.
    property var raton: null
    function _mirar(ruta) { existe.command = ["sh", "-c", 'test -f "$1" || exit 1; [ "$2" = raton ] && timeout 1 hyprctl cursorpos -j 2>/dev/null; exit 0', "sh", ruta, Escena.hyprland ? Ajustes.a.fondoOrigen : "azar"]; existe.running = true }
    function poner(ruta, pantalla) {
        ruta = String(ruta || "").replace(/^file:\/\//, "")
        if (!rutaValida(ruta)) { console.warn("fondo: ruta no válida"); return }
        _pedido = [ruta, pantalla]
        if (!existe.running) _mirar(ruta)
    }
    Process { id: existe
        stdout: StdioCollector { id: puntero }
        onExited: (codigo) => { const p = raiz._pedido
            if (!p) return
            // another one arrived while checking: check that one (the latest wins)
            if (p[0] !== existe.command[4]) { raiz._mirar(p[0]); return }
            raiz._pedido = null
            try { const c = JSON.parse(puntero.text); raiz.raton = isFinite(c.x) && isFinite(c.y) ? c : null } catch (e) { raiz.raton = null }
            if (codigo === 0) raiz._aplicar(p[0], p[1]); else console.warn("fondo: no existe", p[0]) } }
    function _aplicar(ruta, pantalla) {
        if (pantalla && pantalla !== "todas") { const p = Object.assign({}, pantallas); p[pantalla] = ruta; pantallas = p }
        else {
            // With the colours following the effect: first a picture of each display (Telon.qml), then the change behind it
            if (ruta !== actual && conTelon()) {
                _ruta = ruta; fase = "foto"
                // (a panel that is still closing, the wallpaper picker, would stay in the picture)
                espera.interval = Math.max(1, Math.min(Estilo.normal, _cerrado + Estilo.normal + 30 - Date.now())); espera.restart()
                return
            }
            if (fase === "foto") { espera.stop(); tope.stop(); fase = "" }
            _cambiar(ruta)
        }
        guardar.restart()
    }
    function _cambiar(ruta) {
        actual = ruta; pantallas = ({}); guardar.restart()
        Quickshell.execDetached([Irokai.bin, "_gancho-fondo", ruta])
    }

    // ── The colours change with the wallpaper's own effect (modulos/fondo/Telon.qml) ──
    // fase: "" · "foto" (waiting for the displays' pictures) · "colores" (changed behind them, waiting for the palette)
    property string fase: ""
    onFaseChanged: if (Quickshell.env("IROKAI_DEPURAR")) console.log("fondo", Date.now() % 100000, "fase", fase || "efecto")
    property string _ruta: ""
    property int telones: 0
    property int _faltan: 0
    property real _cerrado: 0
    signal fotografiar()
    Connections { target: Paneles; function onAbiertoChanged() { if (Paneles.abierto === "") raiz._cerrado = Date.now() } }
    function conTelon() {
        return Ajustes.a.fondoColores && telones > 0 && actual !== "" && transicion !== "ninguna" && Rendimiento.nivel !== "ligero"
            && !Rendimiento.pantallaCompleta && !Sesion.bloqueada && !Quickshell.env("IROKAI_SIN_COPIA")
    }
    Timer { id: espera; onTriggered: { raiz._faltan = raiz.telones; tope.restart(); raiz.fotografiar() } }
    function fotoHecha() { if (fase === "foto" && --_faltan <= 0) _detras() }
    Timer { id: tope; interval: 250; onTriggered: if (raiz.fase === "foto") raiz._detras() }       // a display that doesn't answer: go on without it
    function _detras() {
        tope.stop(); fase = "colores"; Paleta.deGolpe = true; suelta.interval = 1000; suelta.restart()
        if (_ruta) _cambiar(_ruta)
    }
    // The effect starts when bar, borders and terminals have the new colours: "irokai" says so (coloreado), and a moment more so that
    // they're painted. Starting before, they jumped at once half way. If nobody says it (a wallpaper set from outside), after 1 s
    Timer { id: suelta; onTriggered: { const solo = !raiz._ruta; raiz.fase = ""; Paleta.deGolpe = false; if (solo) raiz.soloColores() } }
    function coloreado() { if (fase === "colores" && suelta.interval > 100) { suelta.interval = 60; suelta.restart() } }
    // only the colours change (light/dark theme): same picture, same effect, no new wallpaper
    signal soloColores()
    function tapar() { if (fase === "" && conTelon()) { _ruta = ""; fase = "foto"; espera.interval = 1; espera.restart() } }

    function escribirEstado() { estado.setText(JSON.stringify({ todas: actual, pantallas: pantallas }, null, 1)) }
    Timer { id: guardar; interval: 300; onTriggered: raiz.escribirEstado() }
    Connections { target: Ajustes; function onASalvo() { if (guardar.running) { guardar.stop(); estado.blockWrites = true; raiz.escribirEstado(); estado.blockWrites = false } } }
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
        // "no" while the picture of the screen isn't taken yet: whoever recolours the apps waits for it (lib/irokai/50-wallpaper.sh)
        function foto(): string { return raiz._pedido !== null || existe.running || raiz.fase === "foto" ? "no" : "si" }
        function coloreado(): void { raiz.coloreado() }
        function tapar(): void { raiz.tapar() }
        function transicion(t: string): void { Ajustes.fijar("fondoTransicion", t) }
    }
}
