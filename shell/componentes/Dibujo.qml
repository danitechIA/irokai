import QtQuick
import "../nucleo"
import "Trazos.js" as T

// Canvas to draw on (screenshot editor and screen annotator): strokes, undo and redo, text and, with "fuente"
// (an image), covering private things. The mouse and the toolbar (HerramientasDibujo) belong to whoever uses it.
Item {
    id: raiz
    property var trazos: []                  // see Trazos.js
    property var deshechos: []
    property var borrados: []                // what "clear all" took away, for undo to bring back
    property var actual: null
    property string herramienta: "lapiz"     // lapiz | resaltar | flecha | rect | circulo | texto | numero | tapar (others: ignored)
    property color tinta: "#ff3b30"
    property int grosor: 4
    property Item fuente: null               // the picture under the drawing; without it there's nothing to cover
    readonly property bool escribiendo: escritura.visible
    readonly property var colores: ["#ff3b30", "#ffcc00", "#34c759", "#0a84ff", "#ffffff", "#000000"]
    readonly property var grosores: [2, 4, 8]
    signal devolverTeclado()                 // the text field is done with the keyboard
    onTrazosChanged: hecho.requestPaint()

    function vaciar() { escritura.visible = false; campo.text = ""; actual = null; deshechos = []; borrados = []; trazos = []; hecho.requestPaint(); vivo.requestPaint() }
    function poner(t) { trazos = trazos.concat([t]); deshechos = [] }
    function limpiar() { fijarTexto(); if (!trazos.length) return; borrados = trazos; deshechos = []; trazos = [] }
    function deshacer() { if (!trazos.length && borrados.length) { trazos = borrados; borrados = []; return true } if (!trazos.length) return false; deshechos = deshechos.concat(trazos.slice(-1)); trazos = trazos.slice(0, -1); return true }
    function rehacer() { if (!deshechos.length) return false; trazos = trazos.concat(deshechos.slice(-1)); deshechos = deshechos.slice(0, -1); return true }
    function cambiarGrosor(paso) { const i = grosores.indexOf(grosor); grosor = grosores[Math.max(0, Math.min(grosores.length - 1, i + paso))] }
    // what's being typed becomes a stroke
    function fijarTexto() {
        if (!escritura.visible) return
        const t = campo.text; escritura.visible = false; campo.text = ""
        if (t.trim()) poner({ h: "texto", c: String(tinta), g: grosor, p: [escritura.x, escritura.y], t: t })
        devolverTeclado()
    }

    function pulsar(x, y) {
        if (escribiendo) { fijarTexto(); return }
        if (herramienta === "texto") { escritura.x = x; escritura.y = y; escritura.visible = true; campo.forceActiveFocus(); return }
        if (herramienta === "numero") { poner({ h: "numero", c: String(tinta), g: grosor, p: [x, y], n: T.siguienteNumero(trazos) }); return }
        actual = { h: herramienta, c: String(tinta), g: grosor, p: [x, y] }; vivo.requestPaint()
    }
    function mover(x, y, recto) {
        if (!actual) return
        if (T.esLibre(actual.h)) { actual.p.push(x, y); vivo.requestPaint(); return }
        const a = actual.p, f = recto ? T.recto(actual.h, a[0], a[1], x, y) : [x, y]
        actual = { h: actual.h, c: actual.c, g: actual.g, p: [a[0], a[1], f[0], f[1]] }; vivo.requestPaint()
    }
    function soltar() {
        const t = actual; actual = null; vivo.requestPaint()
        if (t && (T.esLibre(t.h) || (t.p.length > 2 && Math.abs(t.p[0] - t.p[2]) + Math.abs(t.p[1] - t.p[3]) > 4))) poner(t)   // (a click with the arrow left a loose tip)
    }
    // keys shared by both tools; true if it was one of them
    function tecla(k) {
        if (k.modifiers & Qt.ControlModifier) {
            if (k.key === Qt.Key_Y || (k.key === Qt.Key_Z && (k.modifiers & Qt.ShiftModifier))) { rehacer(); return true }
            return false
        }
        const h = ({ [Qt.Key_P]: "lapiz", [Qt.Key_M]: "resaltar", [Qt.Key_F]: "flecha", [Qt.Key_R]: "rect", [Qt.Key_C]: "circulo", [Qt.Key_T]: "texto", [Qt.Key_N]: "numero", [Qt.Key_B]: "tapar" })[k.key]
        if (h) { if (h !== "tapar" || fuente) herramienta = h; return true }
        if (k.key >= Qt.Key_1 && k.key <= Qt.Key_6) { tinta = colores[k.key - Qt.Key_1]; return true }
        if (k.key === Qt.Key_Plus || k.key === Qt.Key_Minus) { cambiarGrosor(k.key === Qt.Key_Plus ? 1 : -1); return true }
        return false
    }

    // covered parts: the picture itself in big blocks (one sample every 14 px, so nothing legible is left)
    Repeater {
        model: raiz.fuente ? raiz.trazos.concat(raiz.actual ? [raiz.actual] : []).filter(t => t.h === "tapar" && t.p.length > 2) : []
        ShaderEffectSource {
            required property var modelData
            readonly property var c: T.caja(modelData)
            x: c.x; y: c.y; width: c.width; height: c.height; visible: width > 1 && height > 1
            sourceItem: raiz.fuente; sourceRect: Qt.rect(c.x, c.y, c.width, c.height); live: false; smooth: false
            textureSize: Qt.size(Math.max(1, Math.round(c.width / 14)), Math.max(1, Math.round(c.height / 14)))
        }
    }
    // finished strokes apart from the one being drawn: with many of them, each mouse move repainted them all
    Canvas { id: hecho; anchors.fill: parent; renderStrategy: Canvas.Cooperative
        onPaint: { const x = getContext("2d"); x.reset(); for (const t of raiz.trazos) if (t.h !== "tapar") T.pintar(x, t) } }
    Canvas { id: vivo; anchors.fill: parent; renderStrategy: Canvas.Cooperative
        onPaint: { const x = getContext("2d"); x.reset(); if (raiz.actual && raiz.actual.h !== "tapar") T.pintar(x, raiz.actual) } }

    Item {
        id: escritura; visible: false
        width: campo.width; height: campo.contentHeight
        Rectangle { anchors.fill: parent; anchors.margins: -5; radius: Math.round(6 * Estilo.radioPeq / 12); color: Qt.rgba(0, 0, 0, 0.25); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5) }
        TextEdit {
            id: campo; width: Math.max(160, contentWidth + 4)
            color: raiz.tinta; font.pixelSize: T.tamTexto(raiz.grosor); font.bold: true; font.family: "sans-serif"
            Keys.onPressed: (k) => {
                if ((k.key === Qt.Key_Return || k.key === Qt.Key_Enter) && !(k.modifiers & Qt.ShiftModifier)) raiz.fijarTexto()
                else if (k.key === Qt.Key_Escape) { campo.text = ""; raiz.fijarTexto() }
                else return
                k.accepted = true }
        }
    }
}
