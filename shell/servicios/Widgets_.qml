pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Lista de widgets del escritorio (en Ajustes) y modo edición. IPC: widgets editar|mostrar|ocultar|lista
Singleton {
    id: raiz
    property bool editando: false
    // De serie: el reloj grande arriba a la izquierda, sistema y tiempo a la derecha, música abajo a la izquierda
    readonly property var deSerie: [{ tipo: "dia", x: 0.2, y: 0.24 }, { tipo: "sistema", x: 0.84, y: 0.22 }, { tipo: "tiempo", x: 0.84, y: 0.42 }, { tipo: "musica", x: 0.2, y: 0.8 }]
    readonly property var lista: Ajustes.a.widgets && Ajustes.a.widgets.length ? Ajustes.a.widgets : deSerie
    function guardar(l) { Ajustes.a.widgets = l; Ajustes.guardar() }
    function mover(i, x, y, pantalla) { fijar(); const l = lista.slice(); l[i] = Object.assign({}, l[i], { x: Math.max(0.02, Math.min(0.98, x)), y: Math.max(0.04, Math.min(0.98, y)), pantalla: pantalla }); guardar(l) }
    function quitar(i) { fijar(); elegido = -1; const l = lista.slice(); l.splice(i, 1); guardar(l.length ? l : [{ tipo: "dia", x: 0.2, y: 0.24 }]) }
    // Opciones de un widget puesto (variante, escala, opacidad u otras de su catálogo)
    // Editor en directo (modo edición): el widget elegido y su borrador. «probar» cambia el borrador (el widget lo
    // dibuja al momento, sin rehacer los demás) y «fijar» lo guarda; se fija solo al elegir otro, cerrar o acabar.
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
    // uid: identificador fijo de cada widget (sus datos propios, como las notas o las tareas, van con él y no con su posición en la lista)
    function nuevoUid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36) }
    // Varias posiciones de golpe (colocar en zonas tranquilas): un solo guardado
    function colocarVarios(res) { const l = lista.slice(); for (const r of res) if (l[r.i]) l[r.i] = Object.assign({}, l[r.i], { x: Math.max(0.02, Math.min(0.98, r.x)), y: Math.max(0.04, Math.min(0.98, r.y)) }); guardar(l) }
    // Pide a la capa de widgets de esa pantalla (o la enfocada) que los recoloque donde el fondo está tranquilo
    signal colocarPedido(string pantalla, string modo)
    function anadir(tipo, pantalla) { guardar(lista.concat([{ tipo: tipo, x: 0.5, y: 0.5, pantalla: pantalla, uid: nuevoUid() }])) }
    IpcHandler {
        target: "widgets"
        function editar(): void { raiz.editando = !raiz.editando; if (raiz.editando) Ajustes.a.widgetsOcultos = false }
        function mostrar(): void { Ajustes.a.widgetsOcultos = false; Ajustes.guardar() }
        function ocultar(): void { Ajustes.a.widgetsOcultos = true; Ajustes.guardar() }
        function lista(): string { return JSON.stringify(raiz.lista) }
        function colocar(): void { raiz.colocarPedido("", "tranquilas") }
        function ordenar(): void { raiz.colocarPedido("", "ordenado") }
        // abre el editor en directo del widget n (entra en modo edición)
        function elegir(n: int): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.elegir(n) }
    }
}
