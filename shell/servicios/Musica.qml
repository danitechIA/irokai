pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The player that matters: the one playing; otherwise the last one that played
Singleton {
    id: raiz
    property var ultimo: null
    readonly property var lista: Mpris.players.values
    readonly property var actual: {
        const sonando = lista.find(p => p.isPlaying)
        if (sonando) return sonando
        if (ultimo && lista.indexOf(ultimo) >= 0) return ultimo
        // nothing playing and nothing played before: only a paused one that looks like music (has an artist). Otherwise
        // anything showed up, e.g. an ad video in a browser tab ("What's new - Google Chrome")
        return lista.find(p => p.trackArtist && p.trackTitle) || null
    }
    onActualChanged: { if (actual && actual.isPlaying) ultimo = actual; anotar() }
    // What played recently (last 10, no repeats, in memory only): the music panel's "orbit"
    property var historial: []          // [{titulo, artista, arte}] most recent first
    function anotar() {
        const p = raiz.actual
        if (!p || !p.trackTitle) return
        const e = { titulo: p.trackTitle, artista: p.trackArtist || "", arte: p.trackArtUrl || "" }
        const resto = historial.filter(x => !(x.titulo === e.titulo && x.artista === e.artista))
        historial = [e].concat(resto).slice(0, 10)
    }
    Connections { target: raiz.actual; ignoreUnknownSignals: true
        function onTrackTitleChanged() { raiz.anotar() }
        function onTrackArtUrlChanged() { const p = raiz.actual; if (p && raiz.historial.length && raiz.historial[0].titulo === p.trackTitle) {
            const h = raiz.historial.slice(); h[0] = Object.assign({}, h[0], { arte: p.trackArtUrl || "" }); raiz.historial = h } } }
    function tiempo(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
    IpcHandler {
        target: "musica"
        function alternar(): void { if (raiz.actual) raiz.actual.togglePlaying() }
        function siguiente(): void { if (raiz.actual) raiz.actual.next() }
        function anterior(): void { if (raiz.actual) raiz.actual.previous() }
        function titulo(): string { return raiz.actual ? raiz.actual.trackTitle + " · " + raiz.actual.trackArtist : "" }
    }
}
