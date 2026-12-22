import QtQuick
import "../nucleo"

// Panels without a mouse: Tab and Shift+Tab walk through whatever can be clicked, the arrows go to the nearest one in that
// direction (or move a slider and change an option) and Enter or Space presses it. It finds the controls by itself when a
// key arrives, so panels don't have to declare anything; at rest it does nothing.
Item {
    id: raiz
    required property Item caja
    property bool menu: false                   // a right-click menu: the arrows start it too, without Tab
    property Item actual: null
    property point centro: Qt.point(-1, -1)     // where it was: lists that get rebuilt destroy the item under the ring
    readonly property bool puesto: actual !== null && marco.parent === actual && marco.visible

    function soltar() { if (actual) Paneles.conTeclado = false; actual = null; marco.parent = raiz; marco.visible = false; centro = Qt.point(-1, -1) }

    // what a control understands, by what it has: slider, options, switch, button, text field or a bare click zone
    function tipo(o) {
        if (typeof o.fijar === "function" && o.valor !== undefined) return "deslizador"
        if (typeof o.elegido === "function" && o.valores !== undefined && o.opciones !== undefined) return "opciones"
        if (typeof o.cambiado === "function" && o.marcado !== undefined) return "interruptor"
        if (typeof o.pulsado === "function") return "boton"
        if (o.cursorPosition !== undefined && o.readOnly === false) return "texto"
        if (o.pressedButtons !== undefined && o.cursorShape === Qt.PointingHandCursor && (o.acceptedButtons & Qt.LeftButton)) return "zona"
        return ""
    }
    function recoger(o, lista, dueno) {
        if (!o.visible || !o.enabled || o.opacity < 0.05 || o === marco) return
        const t = o === caja ? "" : tipo(o)
        if (t && !(t === "zona" && dueno === o.parent) && o.width > 3 && o.height > 3) lista.push(o)
        if (t === "deslizador" || t === "opciones" || t === "interruptor" || t === "texto") return
        let hijos = Array.from(o.children)
        const vista = desliza(o.parent)      // a ListView or GridView keeps its rows in any order
        if (vista && vista.contentItem === o) hijos.sort((a, b) => Math.abs(a.y - b.y) > 4 ? a.y - b.y : a.x - b.x)
        for (const h of hijos) recoger(h, lista, t === "boton" ? o : null)
    }
    function desliza(o) { return o && o.contentY !== undefined && o.contentItem !== undefined ? o : null }
    function vistaDe(o) { for (let p = o.parent; p && p !== caja; p = p.parent) if (desliza(p)) return p; return null }
    function lugar(o) { const p = o.mapToItem(caja, 0, 0), q = o.mapToItem(caja, o.width, o.height); return { x: p.x, y: p.y, x2: q.x, y2: q.y } }
    function todos() { const l = []; recoger(caja, l, null); return l }

    function poner(o) {
        for (let v = vistaDe(o); v; v = vistaDe(v)) {
            const y = o.mapToItem(v.contentItem, 0, 0).y, fondo = Math.max(0, v.contentHeight - v.height)
            if (y - v.contentY < 30) v.contentY = Math.max(0, Math.min(fondo, y - 60))
            else if (y + o.height - v.contentY > v.height - 30) v.contentY = Math.max(0, Math.min(fondo, y + o.height - v.height + 60))
        }
        const l = lugar(o)
        Paneles.conTeclado = true
        actual = o; centro = Qt.point((l.x + l.x2) / 2, (l.y + l.y2) / 2)
        if (tipo(o) === "texto") { marco.visible = false; o.forceActiveFocus() }       // (its own border already lights up)
        else { caja.forceActiveFocus(); marco.parent = o; marco.visible = true }
    }
    function cercano(lista, tope) {
        let mejor = null, d = tope
        for (const o of lista) { const l = lugar(o), n = Math.abs((l.x + l.x2) / 2 - centro.x) + Math.abs((l.y + l.y2) / 2 - centro.y); if (n < d) { d = n; mejor = o } }
        return mejor
    }
    function pasar(dir) {
        const l = todos()
        if (!l.length) return false
        const aqui = l.find(o => o.activeFocus) || actual
        let i = aqui ? l.indexOf(aqui) : -1
        if (i < 0 && centro.x >= 0) { const c = cercano(l, 200); if (c) { poner(c); return true } }
        poner(l[i < 0 ? (dir > 0 ? 0 : l.length - 1) : (i + dir + l.length) % l.length])
        return true
    }
    function ir(dx, dy) {
        const a = lugar(actual), va = vistaDe(actual)
        let mejor = null, menos = 1e9
        for (const o of todos()) {
            if (o === actual || tipo(o) === "texto") continue      // (a text field keeps the arrows for itself: only Tab goes in)
            const b = lugar(o)
            const lejos = dy > 0 ? b.y - a.y2 : dy < 0 ? a.y - b.y2 : dx > 0 ? b.x - a.x2 : a.x - b.x2
            if (lejos < -4) continue
            const lado = dy ? Math.max(0, b.x - a.x2, a.x - b.x2) : Math.max(0, b.y - a.y2, a.y - b.y2)
            const coste = Math.max(0, lejos) + lado * 3 + (vistaDe(o) === va ? 0 : 150)
            if (coste < menos) { menos = coste; mejor = o }
        }
        if (mejor) poner(mejor)
        return true
    }
    function pulsar() {
        const t = tipo(actual)
        if (t === "interruptor") actual.cambiado(!actual.marcado)
        else if (t === "opciones") cambiar(1, true)
        else if (t === "boton") actual.pulsado()
        else if (t === "zona") actual.clicked(null)
        else return false
        volver.restart()
        return true
    }
    function cambiar(dir, vuelta) {
        const v = actual.valores, i = v.indexOf(actual.actual) + dir
        if (v.length) actual.elegido(v[vuelta ? (i + v.length) % v.length : Math.max(0, Math.min(v.length - 1, i))])
        volver.restart()
    }

    // true = the key was for here
    function tecla(k) {
        if (k.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return false
        if (k.key === Qt.Key_Tab) return pasar(1)
        if (k.key === Qt.Key_Backtab) return pasar(-1)
        if (menu && !puesto && (k.key === Qt.Key_Down || k.key === Qt.Key_Up)) return pasar(k.key === Qt.Key_Down ? 1 : -1)
        // (its row went away by itself, a process that ended: an arrow picks up at the nearest one)
        if (!puesto && centro.x >= 0 && caja.activeFocus && [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].indexOf(k.key) >= 0) return pasar(1)
        if (!puesto || !caja.activeFocus || [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].indexOf(k.key) < 0) return false
        if (menu && (k.key === Qt.Key_Down || k.key === Qt.Key_Up)) return pasar(k.key === Qt.Key_Down ? 1 : -1)      // (goes round at the ends)
        const t = tipo(actual), dx = k.key === Qt.Key_Right ? 1 : k.key === Qt.Key_Left ? -1 : 0
        if (dx && t === "deslizador") { actual.fijar(actual.valor + dx * (actual.paso || 0.05)); volver.restart(); return true }
        if (dx && t === "opciones") { cambiar(dx, false); return true }
        if (dx) return ir(dx, 0)
        if (k.key === Qt.Key_Down || k.key === Qt.Key_Up) return ir(0, k.key === Qt.Key_Down ? 1 : -1)
        return pulsar()
    }

    // the press rebuilt the list and took the control away: the ring goes back to the one now in its place
    // (more than one try: the new rows may still be coming in)
    Timer { id: volver; interval: 250; repeat: true; property int veces: 0
        onRunningChanged: if (running) veces = 0
        onTriggered: {
            if (++veces >= 5) stop()
            if (raiz.centro.x < 0 || !raiz.caja.focus) { stop(); return }      // (focus, not activeFocus: the window may lose the keyboard for a moment)
            const l = raiz.todos()
            if (raiz.actual && l.indexOf(raiz.actual) >= 0) return
            const o = raiz.cercano(l, 60); if (o) raiz.poner(o)
        } }

    Rectangle {
        id: marco
        visible: false; z: 99
        anchors.fill: parent; anchors.margins: -aire
        // (buttons and rows get it on their own edge: outside, the list they are in cut it)
        readonly property int aire: raiz.actual && ["interruptor", "deslizador", "opciones"].indexOf(raiz.tipo(raiz.actual)) >= 0 ? 3 : 0
        color: "transparent"; border.width: 2; border.color: Paleta.acento
        readonly property var forma: raiz.actual ? (raiz.actual.radius !== undefined ? raiz.actual : raiz.actual.parent) : null
        radius: Math.min(height / 2, aire + (raiz.actual && ["interruptor", "deslizador"].indexOf(raiz.tipo(raiz.actual)) >= 0 ? height : forma && forma.radius !== undefined ? forma.radius : Estilo.radioPeq))
    }
}
