pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Letras de la canción que suena (LRCLIB: gratis, sin cuenta). Sincronizadas con la posición del reproductor.
// Copia en ~/.cache/irokai/letras/ para no volver a pedirlas. Solo se piden mientras alguien las mira.
Singleton {
    id: raiz
    property int usuarios: 0
    property var lineas: []          // [{t: segundos, texto}]
    property string sinSincronizar: ""
    property string estado: ""       // buscando | sin-letra | ok
    property real posicion: 0
    readonly property var p: Musica.actual
    readonly property string clave: p ? (p.trackArtist || "") + " - " + (p.trackTitle || "") : ""
    readonly property int actual: {
        let i = -1
        for (let k = 0; k < lineas.length; k++) { if (lineas[k].t <= posicion + 0.25) i = k; else break }
        return i
    }
    onClaveChanged: if (usuarios > 0) buscar()
    onUsuariosChanged: if (usuarios > 0 && clave && estado === "") buscar()

    function buscar() {
        lineas = []; sinSincronizar = ""
        if (!p || !p.trackTitle) { estado = "sin-letra"; return }
        estado = "buscando"
        pedido.command = ["sh", "-c", `d="$HOME/.cache/irokai/letras"; mkdir -p "$d"; f="$d/$(printf %s "$1|$2" | md5sum | cut -c1-16).json"
            [ -s "$f" ] && { cat "$f"; exit 0; }
            curl -fsS --max-time 10 -G "https://lrclib.net/api/get" --data-urlencode "artist_name=$1" --data-urlencode "track_name=$2" \
                -A "Irokai (escritorio para Linux)" -o "$f.tmp" && mv "$f.tmp" "$f" && cat "$f"`, "sh", p.trackArtist || "", p.trackTitle || ""]
        pedido.running = true
    }
    Process {
        id: pedido
        stdout: StdioCollector { onStreamFinished: {
            try {
                const d = JSON.parse(text), out = []
                for (const l of (d.syncedLyrics || "").split("\n")) {
                    const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/)
                    if (m) out.push({ t: parseInt(m[1]) * 60 + parseFloat(m[2]), texto: m[3] || "♪" })
                }
                raiz.lineas = out; raiz.sinSincronizar = out.length ? "" : (d.plainLyrics || "")
                raiz.estado = out.length || raiz.sinSincronizar ? "ok" : "sin-letra"
            } catch (e) { raiz.estado = "sin-letra" }
        } }
        onExited: (c) => { if (c !== 0) raiz.estado = "sin-letra" }
    }
    // la posición del reproductor, 4 veces por segundo mientras se ven
    Timer { interval: 250; repeat: true; running: raiz.usuarios > 0 && raiz.p !== null
        onTriggered: { raiz.p.positionChanged(); raiz.posicion = raiz.p.position } }
}
