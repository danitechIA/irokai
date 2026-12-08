pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// El reproductor que importa: el que suena; si no, el último que sonó
Singleton {
    id: raiz
    property var ultimo: null
    readonly property var lista: Mpris.players.values
    readonly property var actual: {
        const sonando = lista.find(p => p.isPlaying)
        if (sonando) return sonando
        if (ultimo && lista.indexOf(ultimo) >= 0) return ultimo
        // sin nada sonando ni nada que sonara antes: solo uno en pausa que parezca música (con artista). Antes salía
        // cualquiera: p. ej. un vídeo de anuncio de una pestaña del navegador («What's new - Google Chrome»)
        return lista.find(p => p.trackArtist && p.trackTitle) || null
    }
    onActualChanged: { if (actual && actual.isPlaying) ultimo = actual; anotar() }
    // Lo que ha sonado hace poco (las 10 últimas, sin repetir; solo en memoria): la «órbita» del panel de música
    property var historial: []          // [{titulo, artista, arte}] la más reciente primero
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
