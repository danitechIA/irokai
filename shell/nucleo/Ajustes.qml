pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Esquema.js" as Esq
import "Looks.js" as Looks

// Irokai Shell settings, stored in ~/.config/irokai/shell.json.
// The properties of Ajustes.a come from the schema (Esquema.js). Read and write them as usual
// (Ajustes.a.dockTam = 52); they save themselves, debounced and atomically.
// Every value is validated on load: a broken or out-of-range one falls back to its default (it never breaks the desktop).
Singleton {
    id: raiz
    readonly property var a: objeto
    property bool cargado: false
    property var objeto: Qt.createQmlObject(Esq.codigoQml(), raiz, "Ajustes-esquema")
    property var extra: ({})          // keys this version doesn't know (written by a newer one): kept as they are
    property bool cargando: false
    property string ultimoEscrito: ""
    readonly property string home: Quickshell.env("HOME")
    signal cambiado(string k)
    // Undo (Ctrl+Z in the Centre): each change stores the previous value; changes made at the same moment go together
    property var historial: []          // [[{k, antes}, …], …] (50 steps at most)
    property bool deshaciendo: false
    property var tanda: []
    readonly property bool puedeDeshacer: historial.length > 0
    function apuntar(k, antes) { if (cargando || deshaciendo) return; tanda.push({ k: k, antes: antes }); tandaFin.restart() }
    Timer { id: tandaFin; interval: 250; onTriggered: { if (!raiz.tanda.length) return; const h = raiz.historial.concat([raiz.tanda]); raiz.historial = h.slice(-50); raiz.tanda = [] } }
    function deshacer() {
        if (tanda.length) { historial = historial.concat([tanda]); tanda = []; tandaFin.stop() }
        if (!historial.length) return false
        const t = historial[historial.length - 1]; historial = historial.slice(0, -1)
        deshaciendo = true; for (let i = t.length - 1; i >= 0; i--) objeto[t[i].k] = t[i].antes; deshaciendo = false
        return true
    }
    property var copiaPrevia: ({})     // last known value of each key (to know what "before" was)
    function ponerLook(id) {
        const l = Looks.buscar(id); if (!l) return false
        const base = {}; for (const e of Esq.lista()) if (Looks.deLook.indexOf(e.k) >= 0) base[e.k] = e.def
        aplicar(Object.assign(base, l[4]), false); objeto.look = l[0]; return true
    }
    function lookSiguiente() { const l = Looks.lista; const i = l.findIndex(x => x[0] === objeto.look); return ponerLook(l[(i + 1) % l.length][0]) }

    function guardar() { temporizador.restart() }       // (kept for compatibility: saving already happens by itself)

    Component.onCompleted: {
        for (const e of Esq.lista()) copiaPrevia[e.k] = JSON.stringify(objeto[e.k])
        objeto.cambio.connect(k => {
            const antes = raiz.copiaPrevia[k]; raiz.copiaPrevia[k] = JSON.stringify(raiz.objeto[k])
            if (antes !== undefined && antes !== raiz.copiaPrevia[k]) raiz.apuntar(k, JSON.parse(antes))
            raiz.cambiado(k); if (!raiz.cargando) temporizador.restart() })
        expandir()
        if (archivo.loaded && !cargado) leer(archivo.text())
    }
    function expandir() {   // "~/…" paths in defaults → the home folder
        for (const e of Esq.lista()) if (typeof objeto[e.k] === "string" && objeto[e.k].indexOf("~/") === 0) {
            const c = cargando; cargando = true; objeto[e.k] = home + objeto[e.k].slice(1); cargando = c }
    }

    function leer(texto) {
        if (!objeto) return
        let d = {}
        try { d = texto ? JSON.parse(texto) : {} } catch (e) {
            // broken (e.g. edited by hand): back it up BEFORE anything else, because the next change would overwrite it
            // with defaults and every setting and widget would be gone without a word
            console.warn("shell.json roto, se usan los de fábrica:", e); d = {}
            Quickshell.execDetached(["sh", "-c", 'c="$1.roto-$(date +%Y%m%d-%H%M%S)"; cp -f "$1" "$c" && notify-send -a Irokai -u critical -i dialog-warning "Tus ajustes del escritorio estaban dañados" "Se usan los de fábrica. Tu archivo está a salvo en ${c#$HOME/}: puedes arreglarlo y volver a ponerlo como shell.json."', "sh", archivo.path])
        }
        if (d === null || typeof d !== "object" || Array.isArray(d)) d = {}
        cargando = true
        const ex = {}
        for (const k in d) if (!Esq.entrada(k)) ex[k] = d[k]
        extra = ex
        for (const e of Esq.lista()) {
            const v = Esq.validar(e.k, d[e.k])
            const nuevo = v === undefined ? Esq.defecto(e.k) : v
            if (JSON.stringify(objeto[e.k]) !== JSON.stringify(nuevo)) objeto[e.k] = nuevo
        }
        expandir()
        cargando = false
        cargado = true
    }
    function datos() {
        const o = Object.assign({}, extra)
        for (const e of Esq.lista()) o[e.k] = objeto[e.k]
        return o
    }
    function escribir() {
        const t = JSON.stringify(datos(), null, 2) + "\n"
        ultimoEscrito = t
        archivo.setText(t)
    }

    // ── For the Centre, the CLI, profiles and the store ──
    function fijar(k, v) {
        const x = Esq.validar(k, v)
        if (x === undefined) return false
        objeto[k] = x
        return true
    }
    function restablecer(k) { if (Esq.entrada(k)) objeto[k] = Esq.defecto(k); expandir() }
    function restablecerPestana(p) { for (const e of Esq.lista()) if (e.p === p) objeto[e.k] = Esq.defecto(e.k) }
    function esDeFabrica(k) { return JSON.stringify(objeto[k]) === JSON.stringify(Esq.defecto(k)) }
    // What can be shared (nothing personal): for profiles and presets
    function exportar() { const o = {}; for (const k of Esq.compartibles()) o[k] = objeto[k]; return o }
    // todo = true: anything NOT included goes back to its default (a profile is a whole look). Anything included with a bad
    // value stays as it is, and with no valid setting at all nothing changes: a damaged or empty profile used to reset
    // the whole look and still report "ok"
    function validos(o) { return o && typeof o === "object" ? Esq.compartibles().filter(k => k in o && Esq.validar(k, o[k]) !== undefined).length : 0 }
    function aplicar(o, todo) {
        if (!validos(o)) return false
        for (const k of Esq.compartibles()) {
            const v = Esq.validar(k, o[k])
            if (v !== undefined) objeto[k] = v
            else if (todo && !(k in o)) objeto[k] = Esq.defecto(k)
        }
        expandir()
        return true
    }

    Timer { id: temporizador; interval: 400; onTriggered: raiz.escribir() }

    FileView {
        id: archivo
        path: raiz.home + "/.config/irokai/shell.json"
        watchChanges: true
        atomicWrites: true
        printErrors: false
        blockLoading: true
        onLoaded: { const t = text(); if (t !== raiz.ultimoEscrito) raiz.leer(t); else raiz.cargado = true }
        onFileChanged: reload()
        onLoadFailed: (e) => { if (e === FileViewError.FileNotFound) { raiz.leer(""); raiz.escribir() } }
    }

    // irokai ajuste obtener|poner|lista|restablecer|esquema
    IpcHandler {
        target: "ajuste"
        function obtener(k: string): string { return Esq.entrada(k) ? JSON.stringify(raiz.objeto[k]) : "" }
        function poner(k: string, v: string): string {
            if (!Esq.entrada(k)) return "error: no existe el ajuste " + k
            let x = v; try { x = JSON.parse(v) } catch (e) {}
            return raiz.fijar(k, x) ? "ok " + Esq.etiqueta(k, raiz.objeto[k]) : "error: valor no válido para " + k
        }
        function lista(): string { return Esq.lista().map(e => e.k + "=" + JSON.stringify(raiz.objeto[e.k])).join("\n") }
        function restablecer(k: string): string {
            if (k === "todo") { for (const e of Esq.lista()) if (e.comp !== false) raiz.restablecer(e.k); return "ok" }
            if (!Esq.entrada(k)) return "error: no existe el ajuste " + k
            raiz.restablecer(k); return "ok"
        }
        function esquema(): string { return JSON.stringify(Esq.lista()) }
        // Profiles and presets: shareable settings only (never personal ones); every value is validated on apply
        function deshacer(): string { return raiz.deshacer() ? "ok" : "nada que deshacer" }
        function lookSiguiente(): string { raiz.lookSiguiente(); return raiz.objeto.look }
        function look(id: string): string { return raiz.ponerLook(id) ? "ok" : "error: no existe el look " + id }
        function exportar(): string { return JSON.stringify(raiz.exportar()) }
        function aplicar(json: string): string {
            let o; try { o = JSON.parse(json) } catch (e) { return "error: no es JSON" }
            if (!o || typeof o !== "object" || Array.isArray(o)) return "error: no es un objeto"
            return raiz.aplicar(o, true) ? "ok" : "error: ningún ajuste válido (no se ha cambiado nada)"
        }
    }
}
