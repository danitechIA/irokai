pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Desktop widget list (in Settings) and edit mode. IPC: widgets editar|mostrar|ocultar|lista
Singleton {
    id: raiz
    property bool editando: false
    property int pedirMenu: 0          // bumped to open the "Add widget" menu (IPC widgets anadir)
    // Defaults: the big clock top left, system and weather on the right, music bottom left
    readonly property var deSerie: [{ tipo: "dia", x: 0.2, y: 0.24 }, { tipo: "sistema", x: 0.84, y: 0.22 }, { tipo: "tiempo", x: 0.84, y: 0.42 }, { tipo: "musica", x: 0.2, y: 0.8 }]
    readonly property var lista: Ajustes.a.widgets && Ajustes.a.widgets.length ? Ajustes.a.widgets : deSerie
    function guardar(l) { Ajustes.a.widgets = l; Ajustes.guardar() }
    function mover(i, x, y, pantalla) { fijar(); const l = lista.slice(); l[i] = Object.assign({}, l[i], { x: Math.max(0.02, Math.min(0.98, x)), y: Math.max(0.04, Math.min(0.98, y)), pantalla: pantalla, fijo: true }); guardar(l) }   // (moved by hand: "fijo", automatic placing on a wallpaper change leaves it where it is)
    function quitar(i) { fijar(); elegido = -1; const l = lista.slice(); l.splice(i, 1); guardar(l.length ? l : [{ tipo: "dia", x: 0.2, y: 0.24 }]) }
    // Options of a placed widget (variant, scale, opacity or others from its catalogue)
    // Live editor (edit mode): the selected widget and its draft. "probar" changes the draft (the widget redraws it
    // immediately, without rebuilding the others) and "fijar" saves it; it also commits on picking another, closing or finishing.
    property int elegido: -1
    property var borrador: null          // {i, datos}
    function probar(i, k, v) {
        const base = borrador && borrador.i === i ? borrador.datos : Object.assign({ i: i }, lista[i] || {})
        const d = Object.assign({}, base); d[k] = v; borrador = { i: i, datos: d }
    }
    function fijar() {
        if (!borrador) return
        const b = borrador, l = lista.slice(); borrador = null
        if (!l[b.i]) return
        const d = Object.assign({}, b.datos); delete d.i; l[b.i] = d; guardar(l)
    }
    function elegir(i) { if (i !== elegido) { fijar(); elegido = i } }
    onEditandoChanged: if (!editando) { fijar(); elegido = -1 }
    function cambiar(i, k, v) { fijar(); const l = lista.slice(); if (!l[i]) return; const o = Object.assign({}, l[i]); o[k] = v; l[i] = o; guardar(l) }
    // uid: a fixed id per widget (its own data, like notes or tasks, goes with it rather than its position in the list)
    function nuevoUid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36) }
    // Several positions at once (placing in quiet areas): a single save
    // (an explicit "place" frees them all again: "suelta" removes the "moved by hand" mark)
    function colocarVarios(res, suelta) { const l = lista.slice(); for (const r of res) if (l[r.i]) { l[r.i] = Object.assign({}, l[r.i], { x: Math.max(0.02, Math.min(0.98, r.x)), y: Math.max(0.04, Math.min(0.98, r.y)) }); if (suelta) delete l[r.i].fijo } guardar(l) }
    // Asks the widget layer on that display (or the focused one) to move them where the wallpaper is quiet
    signal colocarPedido(string pantalla, string modo)
    function anadir(tipo, pantalla) { guardar(lista.concat([{ tipo: tipo, x: 0.5, y: 0.5, pantalla: pantalla, uid: nuevoUid() }])) }
    IpcHandler {
        target: "widgets"
        function editar(): void { raiz.editando = !raiz.editando; if (raiz.editando) Ajustes.a.widgetsOcultos = false }
        function mostrar(): void { Ajustes.a.widgetsOcultos = false; Ajustes.guardar() }
        function ocultar(): void { Ajustes.a.widgetsOcultos = true; Ajustes.guardar() }
        // edit mode with the "Add widget" menu open
        function anadir(): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.pedirMenu++ }
        function lista(): string { return JSON.stringify(raiz.lista) }
        function colocar(): void { raiz.colocarPedido("", "tranquilas") }
        function ordenar(): void { raiz.colocarPedido("", "ordenado") }
        // opens the live editor for widget n (enters edit mode)
        function elegir(n: int): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.elegir(n) }
    }
}
