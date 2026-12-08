pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Los colores de Irokai: lee la paleta del fondo (~/.cache/irokai/paleta-rapida.json, formato Material You)
// y se recarga sola al cambiar de fondo. Los cambios se animan para que no salten.
Singleton {
    id: raiz
    property var p: ({})
    function c(k, d) { return p[k] ? p[k] : d }
    // Por si llega una paleta en formato de Noctalia (mPrimary…) o dentro de "dark"/"light": se pasa a las claves Material.
    // (01/12/2026: con los colores bloqueados llegaba así y toda la interfaz salía con los colores de reserva, rosa.)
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
    // velo para tarjetas, campos y separadores: blanco translúcido en oscuro, negro en claro (antes siempre blanco,
    // y con una paleta clara las tarjetas, buscadores y pistas no se veían)
    function velo(a) { return claro ? Qt.rgba(0, 0, 0, Math.min(1, a * 1.15)) : Qt.rgba(1, 1, 1, a) }

    readonly property color fondo:        c("surface_container", "#1e1a1d")
    readonly property color fondoBajo:    c("surface_container_low", "#191517")
    // Paleta clara: en Material los contenedores claros casi no se distinguen del fondo (#e2eccb → #dee9c3) y las
    // tarjetas, las pistas de los deslizadores y los interruptores apagados desaparecían. Ahí se oscurecen a partir
    // del fondo, con el mismo salto que tienen en oscuro.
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

    // ── Cristal: acento del fondo tal cual y superficies translúcidas (Hyprland desenfoca detrás) ──
    readonly property color neon: acento          // (nombre antiguo: el acento de la interfaz)
    readonly property color neon2: secundario
    readonly property color neon3: terciario
    readonly property color negro: fondo           // superficie de los paneles
    readonly property color negro2: capa           // tarjetas dentro de un panel
    readonly property color negro3: capaAlta       // controles
    readonly property color sobreNeon: sobreAcento
    readonly property color brilloBorde: claro ? Qt.rgba(0, 0, 0, Ajustes.a.bordeLuz * 0.6) : Qt.rgba(1, 1, 1, Ajustes.a.bordeLuz)   // borde fino de luz del cristal (Centro → Diseño)

    // Compatibilidad con el prototipo
    readonly property string fuente: "JetBrainsMono Nerd Font"

    FileView {
        id: archivo
        // la pantalla de inicio de sesión lee la paleta que dejó el usuario (IROKAI_PALETA)
        path: Quickshell.env("IROKAI_PALETA") || (Quickshell.env("HOME") + "/.cache/irokai/paleta-rapida.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { raiz.p = raiz.normalizar(JSON.parse(text())) } catch (e) {} }
    }
}
