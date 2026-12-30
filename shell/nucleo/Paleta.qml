pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Irokai's colours: reads the wallpaper palette (~/.cache/irokai/paleta-rapida.json, Material You format)
// and reloads itself when the wallpaper changes. Changes are blended in (see "mezclar") so nothing jumps.
Singleton {
    id: raiz
    property var p: ({})
    // Smooth change: a new palette is blended in from the one on screen over ~0.35 s (one short burst of rebinds, like the
    // wallpaper transition). Without it every colour jumped at once. The login screen and first load skip it.
    property var hacia: ({})
    // In 14 steps, not one per frame: every step makes the whole interface work its colours out again, and at 144 Hz that was ~50
    // times per wallpaper. The colours are read from text once, at the start (that was most of the cost).
    readonly property int pasos: 14
    property real avance: 1
    readonly property int paso: Math.floor(avance * pasos + 0.001)
    property var tramos: []         // [key, r, g, b, Δr, Δg, Δb] of what changes
    NumberAnimation { id: transicion; target: raiz; property: "avance"; from: 0; to: 1; duration: 350 }
    onPasoChanged: if (paso >= pasos) p = hacia; else if (paso > 0) { const q = 1 - paso / pasos; p = mezclar(hacia, tramos, 1 - q * q) }
    function preparar(a, b) {
        const r = [], v = /^#[0-9a-fA-F]{6}$/
        for (const k in b) {
            const x = a[k], y = b[k]
            if (x === y || typeof x !== "string" || typeof y !== "string" || !v.test(x) || !v.test(y)) continue
            const m = parseInt(x.slice(1), 16), n = parseInt(y.slice(1), 16), c = [m >> 16, m >> 8 & 255, m & 255]
            r.push([k, c[0], c[1], c[2], (n >> 16) - c[0], (n >> 8 & 255) - c[1], (n & 255) - c[2]])
        }
        return r
    }
    function mezclar(b, tramos, t) {
        const r = Object.assign({}, b)
        for (const x of tramos) r[x[0]] = "#" + (0x1000000 + (Math.round(x[1] + x[4] * t) << 16) + (Math.round(x[2] + x[5] * t) << 8) + Math.round(x[3] + x[6] * t)).toString(16).slice(1)
        return r
    }
    property bool deGolpe: false    // behind the picture of a wallpaper change (modulos/fondo/Telon.qml): no blend, the effect does it
    function poner(n) {
        if (JSON.stringify(n) === JSON.stringify(hacia)) return
        const primera = !Object.keys(p).length || Quickshell.env("IROKAI_PALETA")
        transicion.stop(); hacia = n
        if (primera || deGolpe) { avance = 1; p = n } else { tramos = preparar(p, n); avance = 0; transicion.restart() }
    }
    function c(k, d) { return p[k] ? p[k] : d }
    // In case a palette arrives in Noctalia's format (mPrimary…) or nested under "dark"/"light": map it to Material keys.
    // (With locked colours it arrived like that and the whole UI fell back to the pink reserve colours.)
    function normalizar(d) {
        if (!d || typeof d !== "object") return ({})
        if (!d.primary && !d.mPrimary) d = d[Quickshell.env("IROKAI_LADO") || "dark"] || d.dark || d.light || d
        if (d.primary || !d.mPrimary) return d
        const m = { primary: d.mPrimary, on_primary: d.mOnPrimary, secondary: d.mSecondary, on_secondary: d.mOnSecondary,
                    tertiary: d.mTertiary, on_tertiary: d.mOnTertiary, error: d.mError, surface: d.mSurface, on_surface: d.mOnSurface,
                    on_surface_variant: d.mOnSurfaceVariant, outline_variant: d.mOutline,
                    surface_container_low: d.mSurface, surface_container: d.mSurfaceVariant,
                    surface_container_high: d.mSurfaceVariant, surface_container_highest: d.mSurfaceVariant,
                    primary_container: d.mSurfaceVariant, on_primary_container: d.mPrimary, secondary_container: d.mSurfaceVariant }
        for (const k in m) if (!m[k]) delete m[k]
        return m
    }
    function alfa(col, a) { return Qt.rgba(col.r, col.g, col.b, a) }
    // veil for cards, fields and separators: translucent white on dark, black on light (always white made cards,
    // search boxes and slider tracks invisible on a light palette)
    function velo(a) { return claro ? Qt.rgba(0, 0, 0, Math.min(1, a * 1.15)) : Qt.rgba(1, 1, 1, a) }

    readonly property color fondo:        c("surface_container", "#1e1a1d")
    readonly property color fondoBajo:    c("surface_container_low", "#191517")
    // Light palette: Material's light containers are barely distinguishable from the background (#e2eccb → #dee9c3), so
    // cards, slider tracks and switches in the off state disappeared. Here they're darkened from the
    // background, with the same step they have in dark mode.
    readonly property bool claro: (0.2126 * fondo.r + 0.7152 * fondo.g + 0.0722 * fondo.b) > 0.5
    readonly property color capa:         claro ? Qt.darker(fondo, 1.07) : c("surface_container_high", "#2a2428")
    readonly property color capaAlta:     claro ? Qt.darker(fondo, 1.15) : c("surface_container_highest", "#352e32")
    readonly property color superficie:   c("surface", "#141113")
    readonly property color texto:        c("on_surface", "#ece0e6")
    readonly property color suave:        c("on_surface_variant", "#b8a8b2")
    readonly property color borde:        c("outline_variant", "#4d4248")
    readonly property color acento:       c("primary", "#f457ac")
    readonly property color sobreAcento:  c("on_primary", "#25181f")
    readonly property color acentoCaja:   c("primary_container", "#7a1f52")
    readonly property color sobreAcentoCaja: c("on_primary_container", "#ffd8e8")
    readonly property color secundario:   c("secondary", "#d6955c")
    readonly property color secundarioCaja: c("secondary_container", "#6a3d16")
    readonly property color sobreSecundario: c("on_secondary", "#251819")
    readonly property color sobreSecundarioCaja: c("on_secondary_container", "#ffdcc2")
    readonly property color terciario:    c("tertiary", "#a3c98a")
    readonly property color sobreTerciario: c("on_tertiary", "#1a2414")
    readonly property color error:        c("error", "#ffb4ab")
    readonly property color sombra:       "#000000"

    // ── Glass: the wallpaper accent as-is and translucent surfaces (Hyprland blurs what's behind) ──
    readonly property color neon: acento          // (old name for the UI accent)
    readonly property color neon2: secundario
    readonly property color negro: fondo           // panel surface
    readonly property color negro3: capaAlta       // controls
    readonly property color sobreNeon: sobreAcento
    readonly property color brilloBorde: claro ? Qt.rgba(0, 0, 0, Ajustes.a.bordeLuz * 0.6) : Qt.rgba(1, 1, 1, Ajustes.a.bordeLuz)   // thin light edge on the glass (Centre → Design)

    // Compatibility with the prototype
    readonly property string fuente: "JetBrainsMono Nerd Font"

    FileView {
        id: archivo
        // the login screen reads the palette the user left (IROKAI_PALETA)
        path: Quickshell.env("IROKAI_PALETA") || (Quickshell.env("HOME") + "/.cache/irokai/paleta-rapida.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { raiz.poner(raiz.normalizar(JSON.parse(text()))) } catch (e) {} }
    }
    // no palette yet (new install, cache emptied): a missing file isn't watched, so look again until the first one is made
    Timer { interval: 4000; repeat: true; running: !archivo.loaded; onTriggered: archivo.reload() }
}
