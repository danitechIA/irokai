pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "../modulos/widgets/Catalogo.js" as Cat

// Desktop widget list (in Settings) and edit mode. IPC: widgets editar|mostrar|ocultar|lista
Singleton {
    id: raiz
    property bool editando: false
    property int pedirMenu: 0          // bumped to open the "Add widget" menu (IPC widgets anadir)
    // Defaults: the big clock top left, system and weather on the right, music bottom left
    readonly property var deSerie: [{ tipo: "dia", x: 0.2, y: 0.24 }, { tipo: "sistema", x: 0.84, y: 0.22 }, { tipo: "tiempo", x: 0.84, y: 0.42 }, { tipo: "musica", x: 0.2, y: 0.8 }]
    // "widgetsNinguno": you removed them all on purpose (an empty list alone means "never set": the defaults)
    readonly property var lista: Ajustes.a.widgets && Ajustes.a.widgets.length ? Ajustes.a.widgets : Ajustes.a.widgetsNinguno ? [] : deSerie
    function guardar(l) { Ajustes.a.widgets = l; Ajustes.a.widgetsNinguno = !l.length; Ajustes.guardar() }
    function mover(i, x, y, pantalla) { fijar(); const l = lista.slice(); l[i] = Object.assign({}, l[i], { x: Math.max(0.02, Math.min(0.98, x)), y: Math.max(0.04, Math.min(0.98, y)), pantalla: pantalla, fijo: true }); guardar(l) }   // (moved by hand: "fijo", automatic placing on a wallpaper change leaves it where it is)
    function quitar(i) { fijar(); elegido = -1; const l = lista.slice(); l.splice(i, 1); guardar(l) }   // (removing the last one used to put the big clock back: it could never be removed)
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
    // Copy / paste the look of one widget onto another (size, opacity, colour, box, tone; the variant only if the
    // other widget has it). Kept in memory until the shell restarts.
    readonly property var clavesEstilo: ["escala", "opacidad", "tinte", "fondo", "tono", "variante"]
    property var estiloCopiado: null
    function copiarEstilo(d) { const o = {}; for (const k of clavesEstilo) if (d[k] !== undefined) o[k] = d[k]; estiloCopiado = o }
    function pegarEstilo(i, variantes) {
        if (!estiloCopiado || !lista[i]) return
        for (const k in estiloCopiado)
            if (k !== "variante" || variantes.some(v => v[0] === estiloCopiado.variante)) probar(i, k, estiloCopiado[k])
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
    // Widget packs (Catalogo.js "packs"): one tap puts a whole set; "deshacerPack" brings back what you had
    property var antesPack: null
    function ponerPack(widgets) {
        fijar(); antesPack = lista.slice()
        const quedan = lista.filter(w => !!w.borde && !widgets.some(n => n.borde))   // edge widgets stay unless the pack brings its own
        guardar(quedan.concat(widgets.map(w => Object.assign({ uid: nuevoUid() }, w))))
        colocarPedido("", "tranquilas")
    }
    function deshacerPack() { if (antesPack) { guardar(antesPack); antesPack = null } }
    function anadir(tipo, pantalla) { guardar(lista.concat([{ tipo: tipo, x: 0.5, y: 0.5, pantalla: pantalla, uid: nuevoUid() }])) }
    IpcHandler {
        target: "widgets"
        function editar(): void { raiz.editando = !raiz.editando; if (raiz.editando) Ajustes.a.widgetsOcultos = false }
        function mostrar(): void { Ajustes.a.widgetsOcultos = false; Ajustes.guardar() }
        function ocultar(): void { Ajustes.a.widgetsOcultos = true; Ajustes.guardar() }
        // edit mode with the "Add widget" menu open
        function anadir(): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.pedirMenu++ }
        function lista(): string { return JSON.stringify(raiz.lista) }
        // pack <id> (minimal, productivo, musica, sistema, japones) · pack deshacer
        function pack(id: string): string {
            if (id === "deshacer") { raiz.deshacerPack(); return "ok" }
            const p = Cat.packs.find(x => x[0] === id); if (!p) return "no existe: " + Cat.packs.map(x => x[0]).join(" ")
            raiz.ponerPack(p[4]); return "ok"
        }
        function colocar(): void { raiz.colocarPedido("", "tranquilas") }
        function ordenar(): void { raiz.colocarPedido("", "ordenado") }
        // opens the live editor for widget n (enters edit mode)
        function elegir(n: int): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.elegir(n) }
    }
}
