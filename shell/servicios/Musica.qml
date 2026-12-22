pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "Sonido.js" as J

// The player that matters: the one playing; otherwise the last one that played
Singleton {
    id: raiz
    property var ultimo: null
    readonly property var lista: Mpris.players.values.filter(p => cuenta(p))
    // (without PipeWire there's no telling who makes a sound: all of them count)
    readonly property bool haySonido: Sonido.salidas.length > 0
    readonly property bool webSeOye: Sonido.apps.some(n => J.navegador(J.pistas(n)))
    property var oidos: []              // titles of browser tabs already heard: they stay when paused, which closes their sound
    function deWeb(p) { return J.navegador([p.dbusName || "", p.identity || "", p.desktopEntry || ""]) }
    function cuenta(p) { return J.cuenta(deWeb(p), haySonido, p.isPlaying, webSeOye, oidos.indexOf(p.trackTitle) >= 0, p.trackArtist) }
    // the one you picked in the music panel: it stays, even paused, until it closes or another one starts playing afterwards.
    // (Picking a player used to do nothing while another was playing: "the one playing" always won)
    property var elegido: null
    function elegir(p) { elegido = p; ultimo = p }
    readonly property var actual: {
        if (elegido && lista.indexOf(elegido) >= 0) return elegido
        // two playing at once: the one we were on, not whichever comes first in the list
        if (ultimo && lista.indexOf(ultimo) >= 0 && ultimo.isPlaying) return ultimo
        const sonando = lista.find(p => p.isPlaying)
        if (sonando) return sonando
        if (ultimo && lista.indexOf(ultimo) >= 0) return ultimo
        // nothing playing and nothing played before: only a paused one that looks like music (has an artist). Otherwise
        // anything showed up, e.g. an ad video in a browser tab ("What's new - Google Chrome")
        return lista.find(p => p.trackArtist && p.trackTitle) || null
    }
    Instantiator {
        model: Mpris.players
        QtObject { required property var modelData
            // (here and not when "actual" changes: "actual" depends on "ultimo", and that was a loop)
            readonly property bool vale: modelData.isPlaying && raiz.cuenta(modelData)
            readonly property string oido: vale && raiz.haySonido && raiz.webSeOye && raiz.deWeb(modelData) ? modelData.trackTitle : ""
            onOidoChanged: if (oido && raiz.oidos.indexOf(oido) < 0) raiz.oidos = [oido].concat(raiz.oidos).slice(0, 30)
            function anotarse() { if (!vale) return; raiz.ultimo = modelData; if (modelData !== raiz.elegido) raiz.elegido = null; raiz.anotar() }
            onValeChanged: anotarse()
            Component.onCompleted: anotarse() }
    }
    onActualChanged: anotar()
    // What played recently (last 10, no repeats, in memory only): the music panel's "orbit"
    property var historial: []          // [{titulo, artista, arte}] most recent first
    function anotar() {
        const p = raiz.actual
        if (!p || !p.trackTitle || !p.isPlaying) return      // (what really played, not whatever is open and paused)
        const e = { titulo: p.trackTitle, artista: p.trackArtist || "", arte: p.trackArtUrl || "" }
        const resto = historial.filter(x => !(x.titulo === e.titulo && x.artista === e.artista))
        historial = [e].concat(resto).slice(0, 10)
    }
    Connections { target: raiz.actual; ignoreUnknownSignals: true
        function onTrackTitleChanged() { raiz.anotar() }
        function onTrackArtUrlChanged() { const p = raiz.actual; if (p && raiz.historial.length && raiz.historial[0].titulo === p.trackTitle) {
            const h = raiz.historial.slice(); h[0] = Object.assign({}, h[0], { arte: p.trackArtUrl || "" }); raiz.historial = h } } }
// 3:05 · 1:15:12 (mixes and podcasts used to say "75:12")
    // keys of the music and lyrics panels: Space plays or pauses, ←/→ change song, Shift+←/→ jump 5 seconds
    function tecla(k) {
        const p = actual; if (!p) return false
        const lado = k.key === Qt.Key_Right ? 1 : k.key === Qt.Key_Left ? -1 : 0
        if (k.key === Qt.Key_Space) { if (p.canTogglePlaying) p.togglePlaying() }
        else if (!lado) return false
        else if (k.modifiers & Qt.ShiftModifier) { if (p.canSeek && p.length > 0) p.position = Math.max(0, Math.min(p.length - 1, p.position + 5 * lado)) }
        else if (lado > 0) { if (p.canGoNext) p.next() }
        else if (p.canGoPrevious) p.previous()
        return true
    }
    function tiempo(s) { s = Math.max(0, Math.floor(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, dos = n => ("0" + n).slice(-2)
        return (h ? h + ":" + dos(m) : m) + ":" + dos(s % 60) }
    IpcHandler {
        target: "musica"
        function alternar(): void { if (raiz.actual) raiz.actual.togglePlaying() }
        function siguiente(): void { if (raiz.actual) raiz.actual.next() }
        function anterior(): void { if (raiz.actual) raiz.actual.previous() }
        function titulo(): string { return raiz.actual ? raiz.actual.trackTitle + " · " + raiz.actual.trackArtist : "" }
    }
}
