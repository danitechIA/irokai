pragma Singleton
import QtQuick
import Quickshell

// Irokai's visual language: radii, spacing, durations and curves (Material 3, like Hyprland's "fluida" profile)
Singleton {
    function mayus(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : "" }
    function fechaLarga(d) { return mayus(Idioma.fecha(d, "dddd, d 'de' MMMM")) }
    // UI font: Inter (proportional, very legible); Noto Sans if it's missing. Numbers and icons: the Nerd Font.
    readonly property var familias: Qt.fontFamilies()
    // a missing monospace font (e.g. the "Mono" look asks for JetBrainsMono, which Irokai no longer installs) falls back
    // to whatever monospace font exists, not to Inter, so the look still looks like itself
    readonly property string fuente: Ajustes.a.fuente && familias.indexOf(Ajustes.a.fuente) >= 0 ? Ajustes.a.fuente
        : /mono/i.test(Ajustes.a.fuente || "") ? fuenteMono
        : familias.indexOf("Inter") >= 0 ? "Inter" : familias.indexOf("Inter Variable") >= 0 ? "Inter Variable" : "Noto Sans"
    // (Irokai installs Maple Mono NF; JetBrainsMono if the user has it)
    readonly property string fuenteMono: ["JetBrainsMono Nerd Font", "Maple Mono NF", "Maple Mono"].find(f => familias.indexOf(f) >= 0) || "monospace"
    readonly property string fuenteIconos: {
        const pref = ["Symbols Nerd Font", "Symbols Nerd Font Mono", "JetBrainsMono Nerd Font", "FantasqueSansM Nerd Font"]
        for (const f of pref) if (familias.indexOf(f) >= 0) return f
        return familias.find(f => f.indexOf("Nerd Font") >= 0) || "Symbols Nerd Font"
    }
    readonly property bool hayMaterial: familias.indexOf("Material Symbols Rounded") >= 0
    // Irokai's tones: each section uses one (primary, secondary, tertiary), alternating
    function tono(i) { return [Paleta.acento, Paleta.secundario, Paleta.terciario][((i % 3) + 3) % 3] }
    function sobreTono(i) { return [Paleta.sobreAcento, Paleta.sobreSecundario, Paleta.sobreTerciario][((i % 3) + 3) % 3] }
    // Everything below comes from the settings (Centre → Design and Motion)
    readonly property int corte: Ajustes.a.radio          // card radius
    readonly property real espaciado: 0
    readonly property string fuenteTitulo: Ajustes.a.fuenteNumeros === "interfaz" ? fuente : Ajustes.a.fuenteNumeros === "mono" ? fuenteMono : "Irokai Display"
    readonly property int pesoTitulos: Ajustes.a.pesoTitulos      // "Titles" (Centre → Design → Font): panel titles (fuenteTitulo, textoGrande)
    readonly property int radio: Ajustes.a.radio
    readonly property int radioPeq: Ajustes.a.radioPeq
    // "Spacing between elements" (Centre → Design): scales the gaps between panel blocks (the 8/10/12/14 px ones),
    // gently: 2 → ×0.62 · 8 (default) → ×1 · 20 → ×1.75.
    readonly property real aire: 0.5 + Ajustes.a.espaciado / 16
    readonly property real escala: Ajustes.a.escalaTexto
    // Whatever is drawn scaled (a panel shrunk to fit a small display, a resized widget) says so with "letraLibre" on an
    // ancestor: native text only looks right at 1:1, scaled it lost whole strokes ("Mín" read "M'n")
    function escalado(item) { for (let p = item ? item.parent : null; p; p = p.parent) if (p.letraLibre !== undefined) return p; return null }
    readonly property int texto: Math.round(14 * escala)
    readonly property int textoPeq: Math.round(12 * escala)
    readonly property int textoGrande: Math.round(19 * escala)
    // Panel glass opacity and its light edge
    readonly property real opacidadPanel: Ajustes.a.panelOpacidad
    readonly property real bordeLuz: Ajustes.a.bordeLuz
    readonly property bool sombras: Ajustes.a.sombras
    // Speed: the setting's; if Rendimiento asks to save power, almost none
    readonly property real factor: (Rendimiento.ahorro ? 0.35 : 1.0) * Ajustes.a.animVelocidad
    readonly property int rapido: Math.round(160 * factor)
    readonly property int normal: Math.round(280 * factor)
    readonly property int lento: Math.round(450 * factor)
    // Curves per style (Centre → Motion → Curve): [enter, exit, standard]
    readonly property var curvas: ({
        fluida: [[0.05, 0.7, 0.1, 1, 1, 1], [0.3, 0, 0.8, 0.15, 1, 1], [0.2, 0, 0, 1, 1, 1]],      // Material 3 "emphasized"
        suave:  [[0.25, 0.1, 0.25, 1, 1, 1], [0.42, 0, 1, 1, 1, 1], [0.25, 0.1, 0.25, 1, 1, 1]],
        rapida: [[0, 0, 0.2, 1, 1, 1], [0.4, 0, 1, 1, 1, 1], [0.2, 0, 0.2, 1, 1, 1]],
        rebote: [[0.34, 1.56, 0.64, 1, 1, 1], [0.36, 0, 0.66, -0.56, 1, 1], [0.34, 1.3, 0.64, 1, 1, 1]],
        lineal: [[0, 0, 1, 1, 1, 1], [0, 0, 1, 1, 1, 1], [0, 0, 1, 1, 1, 1]]
    })
    readonly property var curvaActual: curvas[Ajustes.a.animCurva] || curvas.fluida
    readonly property var curvaEntrada: curvaActual[0]
    readonly property var curvaSalida: curvaActual[1]
    readonly property var curvaNormal: curvaActual[2]
}
