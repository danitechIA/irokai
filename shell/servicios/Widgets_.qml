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
    readonly property var deSerie: [{ tipo: "dia", x: 0.2, y: 0.24 }, { tipo: "sistema", x: 0.84, y: 0.22 }, { tipo: "tiempo", x: 0.84, y: 0.48 }, { tipo: "musica", x: 0.2, y: 0.8 }]
    // "widgetsNinguno": you removed them all on purpose (an empty list alone means "never set": the defaults)
    readonly property var lista: Ajustes.a.widgets && Ajustes.a.widgets.length ? Ajustes.a.widgets : Ajustes.a.widgetsNinguno ? [] : deSerie
    // Ctrl+Z in edit mode: what there was before each change (removing one by mistake lost it and its settings)
    property var pasos: []
    function deshacer() {
        fijar(); if (!pasos.length) return
        const p = pasos[pasos.length - 1]; pasos = pasos.slice(0, -1); elegido = -1
        Ajustes.a.widgets = p; Ajustes.a.widgetsNinguno = !p.length; Ajustes.guardar()
    }
    function guardar(l) { if (editando) pasos = pasos.concat([lista.slice()]).slice(-30)
        Ajustes.a.widgets = l; Ajustes.a.widgetsNinguno = !l.length; Ajustes.guardar() }
    function mover(i, x, y, pantalla) { fijar(); const l = lista.slice(); l[i] = Object.assign({}, l[i], { x: Math.max(0.02, Math.min(0.98, x)), y: Math.max(0.04, Math.min(0.98, y)), pantalla: pantalla, fijo: true }); guardar(l) }   // (moved by hand: "fijo", automatic placing on a wallpaper change leaves it where it is)
    function quitar(i) { fijar(); elegido = -1; const l = lista.slice(); olvidar(l[i]); l.splice(i, 1); guardar(l) }   // (removing the last one used to put the big clock back: it could never be removed)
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
    // several keys at once (arrow keys move the draft; saved as one step when you pick another or finish)
    function probarVarios(i, o) { for (const k in o) probar(i, k, o[k]) }
    function duplicar(i) {
        fijar(); if (!lista[i]) return
        const d = Object.assign({}, lista[i], { uid: nuevoUid() })
        if (!d.borde || d.borde === "libre") { d.x = Math.min(0.95, d.x + 0.03); d.y = Math.min(0.95, d.y + 0.05) }
        guardar(lista.concat([d])); elegir(lista.length - 1)
    }
    function elegir(i) { if (i !== elegido) { fijar(); elegido = i } }
    // (editing with the widgets hidden showed nothing at all: some buttons forgot to show them)
    onEditandoChanged: { if (!editando) { fijar(); elegido = -1 } else if (Ajustes.a.widgetsOcultos) { Ajustes.a.widgetsOcultos = false; Ajustes.guardar() } pasos = [] }
    function cambiar(i, k, v) { fijar(); const l = lista.slice(); if (!l[i]) return; const o = Object.assign({}, l[i]); o[k] = v; l[i] = o; guardar(l) }
    // uid: a fixed id per widget (its own data, like notes or tasks, goes with it rather than its position in the list)
    function nuevoUid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36) }
    // Notes, tasks and habits without an id (imported, from an old version or written by hand) couldn't save anything: they get a
    // fixed one here, once for all displays. Old notes (notas/<position>.txt) are copied first to the file with the new name.
    readonly property bool faltanUids: lista.some(w => Cat.faltaUid(w))
    onFaltanUidsChanged: if (faltanUids) Qt.callLater(ponerUids)
    function ponerUids() {
        if (!faltanUids || copiaNotas.running) return
        fijar(); const l = Cat.conservar(lista, [], Ajustes.a.widgetsDatos).lista   // (a shared desktop comes without: yours first)
        copiaNotas.uids = Cat.uidsQueFaltan(l); copiaNotas.lista = l
        copiaNotas.command = ["sh", "-c", 'mkdir -p "$1" && cd "$1" || exit; shift; while [ $# -gt 1 ]; do [ -f "$1.txt" ] && cp -n "$1.txt" "$2.txt"; shift 2; done; true', "sh", Ajustes.home + "/.config/irokai/notas"]
            .concat(...l.map((w, i) => w.tipo === "notas" && copiaNotas.uids[i] ? [String(i), copiaNotas.uids[i]] : []))
        copiaNotas.running = true
    }
    Process {
        id: copiaNotas; property var uids: ({}); property var lista: []
        // (each one where it was, if nothing moved meanwhile)
        onExited: { const u = uids, l = lista; raiz.guardar(raiz.lista.map((w, i) => Cat.faltaUid(w) && l[i] && l[i].tipo === w.tipo ? Object.assign({}, l[i], w, { uid: l[i].uid || u[i] }) : w)); if (raiz.faltanUids) Qt.callLater(raiz.ponerUids) }
    }
    // Several positions at once (placing in quiet areas): a single save
    // (an explicit "place" frees them all again: "suelta" removes the "moved by hand" mark)
    function colocarVarios(res, suelta) { const l = lista.slice(); for (const r of res) if (l[r.i]) { l[r.i] = Object.assign({}, l[r.i], { x: Math.max(0.02, Math.min(0.98, r.x)), y: Math.max(0.04, Math.min(0.98, r.y)) }); if (suelta) delete l[r.i].fijo } guardar(l) }
    // Asks the widget layer on that display (or the focused one) to move them where the wallpaper is quiet
    signal colocarPedido(string pantalla, string modo)
    signal muebladoPuesto()      // a whole layout was just put on (Perfiles.widgets)
    // Widget packs (Catalogo.js "packs"): one tap puts a whole set; "deshacerPack" brings back what you had
    // (trying one pack after another keeps YOUR widgets, not the previous pack: with each one saved, two in a row lost yours for good)
    property var antesPack: null
    property string delPack: ""
    // your notes, tasks and habits follow you to the new layout (Catalogo.conservar)
    function conservar(nuevos) { const r = Cat.conservar(nuevos, lista, Ajustes.a.widgetsDatos); Ajustes.a.widgetsDatos = r.guardados; return r.lista }
    // always up to date: a profile or a shared desktop replaces the list without coming through here
    onListaChanged: Qt.callLater(recordar)
    function recordar() {
        const g = Cat.conservar([], lista, Ajustes.a.widgetsDatos).guardados
        if (JSON.stringify(g) !== JSON.stringify(Object.assign({ notas: [], tareas: [], habitos: [], tuyo: {} }, Ajustes.a.widgetsDatos))) Ajustes.a.widgetsDatos = g
    }
    function olvidar(w) { const g = Ajustes.a.widgetsDatos || {}; if (w && w.uid && (g[w.tipo] || []).indexOf(w.uid) >= 0) Ajustes.a.widgetsDatos = Object.assign({}, g, { [w.tipo]: g[w.tipo].filter(u => u !== w.uid) }) }
    function uids(l) { return l.map(w => w.uid || w.tipo).join() }
    function ponerPack(widgets) {
        fijar(); if (!antesPack || uids(lista) !== delPack) antesPack = lista.slice()
        const quedan = lista.filter(w => !!w.borde && w.borde !== "libre" && !widgets.some(n => n.borde))   // edge widgets stay unless the pack brings its own
        const nuevos = conservar(quedan.concat(widgets)).map(w => w.uid ? w : Object.assign({ uid: nuevoUid() }, w))
        delPack = uids(nuevos); guardar(nuevos)
        colocarPedido("", "tranquilas")
    }
    function deshacerPack() { if (antesPack) { guardar(antesPack); antesPack = null } }
    function anadir(tipo, pantalla) {
        fijar()
        // in the middle, or a bit further down if there's already one there (they piled up exactly on top of each other)
        let p = 0.5; while (p < 0.8 && lista.some(w => Math.abs(w.x - p) < 0.02 && Math.abs(w.y - p) < 0.02)) p += 0.05
        guardar(lista.concat([{ tipo: tipo, x: p, y: p, pantalla: pantalla, uid: nuevoUid() }]))
        if (editando) elegir(lista.length - 1)
    }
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
        function deshacer(): void { raiz.deshacer() }
        function colocar(): void { raiz.colocarPedido("", "tranquilas") }
        function ordenar(): void { raiz.colocarPedido("", "ordenado") }
        // opens the live editor for widget n (enters edit mode)
        function elegir(n: int): void { raiz.editando = true; Ajustes.a.widgetsOcultos = false; raiz.elegir(n) }
    }
}
