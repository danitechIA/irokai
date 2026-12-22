pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "../nucleo/Ejemplos.js" as Ejemplos
import "../nucleo/Looks.js" as Looks

// Example desktops (nucleo/Ejemplos.js) applied whole: look, own touches, widgets and colour scheme. Used by the Centre, the
// quick settings button, the launcher and "irokai escritorio". Each one saves a point in the history first, so going
// back also brings the wallpaper and the colours (Ctrl+Z only covers what lives in shell.json).
Singleton {
    id: raiz
    readonly property string puesto: Ajustes.a.escritorio
    // the one on its way while the current one fades out: "next" pressed twice in a row moves two, not one
    property string enCamino: ""
    readonly property string vigente: enCamino || puesto
    Connections { target: Mudanza; function onPendienteChanged() { if (!Mudanza.pendiente) raiz.enCamino = "" } }
    function mudar(id, fn) { enCamino = id; Mudanza.hacer(() => { raiz.enCamino = ""; fn() }) }
    function punto(nombre) {   // the desktop as it is NOW: exported here, because by the time the command runs it has already changed
        Centro.encolar(["env", "IROKAI_AJUSTES_ANTES=" + JSON.stringify(Ajustes.exportar()), Irokai.bin, "historial", "guardar", Idioma.t("Antes de «{}»").replace("{}", nombre)])
        Centro.orden(["perfil", "soltar"])
    }
    // each widget needs its own id (notes, tasks and habits keep the one they had); "~" becomes the home folder
    function conUid(id, l) {
        const t = Date.now().toString(36)
        return Widgets_.conservar(l).map((w, i) => Object.assign({ uid: id + "-" + i + "-" + t }, w, w.imagenCarpeta ? { imagenCarpeta: w.imagenCarpeta.replace(/^~/, Ajustes.home) } : {}))
    }
    // (an empty list alone means "the default widgets": "none at all" has to be said)
    function widgets(id, l) { Ajustes.a.widgets = conUid(id, l); Ajustes.a.widgetsNinguno = !l.length; Widgets_.muebladoPuesto() }
    // a look without a desktop of its own: clean, with no widgets
    function lookSolo(id) {
        if (!Looks.lista.some(l => l[0] === id)) return false
        mudar("", () => { Ajustes.ponerLook(id); widgets(id, []) }); return true
    }
    function poner(id) {
        const e = Ejemplos.buscar(id); if (!e) return false
        punto(Idioma.t(e[1]))
        mudar(id, () => { Ajustes.ponerLook(e[4], e[8], id); widgets(id, e[6]) })
        Centro.orden(["estilo", e[5], Ejemplos.fondo(id)])
        return true
    }
    function siguiente(paso) {
        const l = Ejemplos.lista, i = l.findIndex(e => e[0] === vigente)
        const e = l[((i < 0 && paso < 0 ? 0 : i) + (paso || 1) + l.length) % l.length]
        poner(e[0]); return e
    }
    function azar() {
        const m = Ejemplos.mezcla(Looks.lista.map(l => l[0]), Math.random, { look: Ajustes.a.look, escritorio: vigente, estetica: Centro.d.estilo || "" })
        punto(Idioma.t("Sorpréndeme"))
        mudar("", () => { Ajustes.ponerLook(m.look); widgets("azar", m.widgets) })
        Centro.orden(["estilo", m.estetica])
        return m
    }
    IpcHandler {
        target: "escritorio"
        function lista(): string { return Ejemplos.lista.map(e => [e[0], Idioma.t(e[1]), Idioma.t(e[2]), e[0] === raiz.vigente ? "*" : ""].join("\t")).join("\n") }
        function actual(): string { return raiz.vigente }
        function poner(id: string): string { return raiz.poner(id) ? "ok" : "error: no existe el escritorio " + id }
        function siguiente(): string { return raiz.siguiente(1)[0] }
        function anterior(): string { return raiz.siguiente(-1)[0] }
        function azar(): string { const m = raiz.azar(); return m.look + " " + m.estetica }
    }
}
