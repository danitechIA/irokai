pragma Singleton
import QtQuick
import Quickshell

// Changing the whole desktop without seeing the seams. Settings are written one by one, so for a moment the old bar showed
// up on the new edge, and the widgets and the dock vanished all at once. Now what was there fades out, everything changes
// while nothing can be seen, and the new desktop fades in. Bars, dock and widgets multiply their opacity by "asomo".
Singleton {
    id: raiz
    property real asomo: 1
    property var pendiente: null         // what to do once nothing can be seen (only the last request counts)
    readonly property bool enMarcha: ida.running || hueco.running || vuelta.running
    function hacer(fn) {
        if (Estilo.factor <= 0.01) { fn(); return }
        const saliendo = ida.running
        pendiente = fn
        if (saliendo) return
        hueco.stop(); vuelta.stop(); ida.restart()
    }
    // For whoever needs the change done right now (one of your saved desktops, put on by the CLI): no fade out, but the seams still
    // don't show, and the new one fades in
    function llegar(fn) {
        if (Estilo.factor <= 0.01) return fn()
        ida.stop(); vuelta.stop(); pendiente = null; asomo = 0
        try { return fn() } finally { hueco.restart() }
    }
    function _cambiar() { const f = pendiente; pendiente = null; try { if (f) f() } finally { hueco.restart() } }
    NumberAnimation { id: ida; target: raiz; property: "asomo"; to: 0; duration: Math.min(300, Math.round(140 * Estilo.factor)); easing.type: Easing.InQuad; onFinished: raiz._cambiar() }
    // (the new windows need a moment to be created and drawn before they show)
    Timer { id: hueco; interval: 60; onTriggered: vuelta.restart() }
    NumberAnimation { id: vuelta; target: raiz; property: "asomo"; to: 1; duration: Math.min(600, Estilo.normal); easing.type: Easing.OutCubic }
}
