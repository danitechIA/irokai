pragma Singleton
import QtQuick
import Quickshell

// El lenguaje visual de Irokai: radios, espacios, tiempos y curvas (Material 3, como el perfil «fluida» de Hyprland)
Singleton {
    function mayus(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : "" }
    function fechaLarga(d) { return mayus(Qt.locale("es_ES").toString(d, "dddd, d 'de' MMMM")) }
    // Letra de la interfaz: Inter (proporcional, muy legible); si no está, Noto Sans. Cifras e iconos: la Nerd Font.
    readonly property var familias: Qt.fontFamilies()
    // una letra monoespaciada que no está (p. ej. el look «Mono» pide JetBrainsMono, que Irokai ya no instala) pasa a la
    // monoespaciada que haya, no a Inter: el look seguiría pareciendo el suyo
    readonly property string fuente: Ajustes.a.fuente && familias.indexOf(Ajustes.a.fuente) >= 0 ? Ajustes.a.fuente
        : /mono/i.test(Ajustes.a.fuente || "") ? fuenteMono
        : familias.indexOf("Inter") >= 0 ? "Inter" : familias.indexOf("Inter Variable") >= 0 ? "Inter Variable" : "Noto Sans"
    readonly property string fuenteTexto: fuente
    // (Irokai instala Maple Mono NF; JetBrainsMono, si el usuario la tiene)
    readonly property string fuenteMono: ["JetBrainsMono Nerd Font", "Maple Mono NF", "Maple Mono"].find(f => familias.indexOf(f) >= 0) || "monospace"
    readonly property string fuenteIconos: {
        const pref = ["Symbols Nerd Font", "Symbols Nerd Font Mono", "JetBrainsMono Nerd Font", "FantasqueSansM Nerd Font"]
        for (const f of pref) if (familias.indexOf(f) >= 0) return f
        return familias.find(f => f.indexOf("Nerd Font") >= 0) || "Symbols Nerd Font"
    }
    // Tonos de Irokai: cada sección usa uno (primario, secundario, terciario) y se van alternando
    function tono(i) { return [Paleta.acento, Paleta.secundario, Paleta.terciario][((i % 3) + 3) % 3] }
    function sobreTono(i) { return [Paleta.sobreAcento, Paleta.sobreSecundario, Paleta.sobreTerciario][((i % 3) + 3) % 3] }
    // Todo lo que sigue sale de los ajustes (Centro → Diseño y Movimiento)
    readonly property int corte: Ajustes.a.radio          // radio de las tarjetas
    readonly property string fuenteHud: fuente
    readonly property real espaciado: 0
    function indice(n) { return "" }
    readonly property string fuenteTitulo: Ajustes.a.fuenteNumeros === "interfaz" ? fuente : Ajustes.a.fuenteNumeros === "mono" ? fuenteMono : "Irokai Display"
    readonly property int pesoTitulos: Ajustes.a.pesoTitulos      // «Títulos» (Centro → Diseño → Letra): los de los paneles (fuenteTitulo, textoGrande)
    readonly property int radio: Ajustes.a.radio
    readonly property int radioPeq: Ajustes.a.radioPeq
    // «Espacio entre elementos» (Centro → Diseño): escala el aire entre bloques de los paneles (los 8/10/12/14 px),
    // suave: 2 → ×0,62 · 8 (de fábrica) → ×1 · 20 → ×1,75. Antes no lo usaba nadie y el deslizador no hacía nada.
    readonly property real aire: 0.5 + Ajustes.a.espaciado / 16
    readonly property real escala: Ajustes.a.escalaTexto
    readonly property int texto: Math.round(14 * escala)
    readonly property int textoPeq: Math.round(12 * escala)
    readonly property int textoGrande: Math.round(19 * escala)
    // Opacidad del cristal de los paneles y su borde de luz
    readonly property real opacidadPanel: Ajustes.a.panelOpacidad
    readonly property real bordeLuz: Ajustes.a.bordeLuz
    readonly property bool sombras: Ajustes.a.sombras
    // Velocidad: la del ajuste; si Rendimiento pide ahorrar, casi nada
    readonly property real factor: (Rendimiento.ahorro ? 0.35 : 1.0) * Ajustes.a.animVelocidad
    readonly property int rapido: Math.round(160 * factor)
    readonly property int normal: Math.round(280 * factor)
    readonly property int lento: Math.round(450 * factor)
    // Curvas por estilo (Centro → Movimiento → Curva): [entrada, salida, normal]
    readonly property var curvas: ({
        fluida: [[0.05, 0.7, 0.1, 1, 1, 1], [0.3, 0, 0.8, 0.15, 1, 1], [0.2, 0, 0, 1, 1, 1]],      // Material 3 «emphasized»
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
