pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "Hex.js" as Hex

// Clipboard history (text and images), with pinning. Uses wl-paste --watch (wl-clipboard), no cliphist.
// Stored in ~/.cache/irokai/portapapeles/ (historial.json + images). 60 unpinned entries max.
Singleton {
    id: raiz
    readonly property string dir: Quickshell.env("HOME") + "/.cache/irokai/portapapeles"
    property var lista: []      // {id, tipo: "texto"|"imagen", valor, fijado, hora}

    function anadir(tipo, valor) {
        if (!valor) return
        const resto = lista.filter(x => !(x.tipo === tipo && x.valor === valor))
        const viejo = lista.find(x => x.tipo === tipo && x.valor === valor)
        const e = { id: Date.now() + "" + Math.floor(Math.random() * 1000), tipo: tipo, valor: valor, fijado: viejo ? viejo.fijado : false, hora: Date.now() }
        let nueva = [e].concat(resto)
        const fijados = nueva.filter(x => x.fijado), sueltos = nueva.filter(x => !x.fijado)
        for (const x of sueltos.slice(60)) if (x.tipo === "imagen") Quickshell.execDetached(["rm", "-f", x.valor])
        lista = nueva.filter(x => x.fijado || sueltos.indexOf(x) < 60)
        guardar.restart()
    }
    function copiar(e) {
        if (e.tipo === "imagen") Quickshell.execDetached(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", e.valor])
        else Quickshell.execDetached(["wl-copy", "--", e.valor])
    }
    function fijar(e) { lista = lista.map(x => x.id === e.id ? Object.assign({}, x, { fijado: !x.fijado }) : x); guardar.restart() }
    function borrar(e) { if (e.tipo === "imagen") Quickshell.execDetached(["rm", "-f", e.valor]); lista = lista.filter(x => x.id !== e.id); guardar.restart() }
    function limpiar() { for (const x of lista) if (!x.fijado && x.tipo === "imagen") Quickshell.execDetached(["rm", "-f", x.valor]); lista = lista.filter(x => x.fijado); guardar.restart() }

    Timer { id: guardar; interval: 500; onTriggered: archivo.setText(JSON.stringify(raiz.lista)) }
    Connections { target: Ajustes; function onASalvo() { if (guardar.running) { guardar.stop(); archivo.blockWrites = true; archivo.setText(JSON.stringify(raiz.lista)); archivo.blockWrites = false } } }
    FileView { id: archivo; path: raiz.dir + "/historial.json"; atomicWrites: true; printErrors: false
        onLoaded: {
            let l; try { l = JSON.parse(text()) } catch (e) { return }     // (broken: nothing gets deleted)
            if (!Array.isArray(l)) return
            raiz.lista = l
            // images no longer in the history (from other sessions, or half-saved): removed, so ~/.cache doesn't fill up
            const usadas = l.filter(x => x && x.tipo === "imagen").map(x => x.valor)
            Quickshell.execDetached(["sh", "-c", 'd=$1; shift; for f in "$d"/*.png "$d"/.nueva-*; do [ -e "$f" ] || continue; u=0; for g; do [ "$g" = "$f" ] && u=1 && break; done; [ $u = 1 ] || rm -f -- "$f"; done', "sh", raiz.dir].concat(usadas))
        } }

    // Images: the file is named after its content (md5), so the same image copied twice, or recopied from
    // the history, is a single entry and a single file; anything over 30 MB isn't stored.
    // Text: each copy arrives as one line (so newlines fit). Password manager entries
    // are flagged with x-kde-passwordManagerHint and aren't stored.
    // if wl-paste dies (e.g. the compositor restarts), watch again after 3 s; otherwise the history stopped saving.
    // setpriv --pdeathsig: it dies with the desktop. Without it every desktop restart left both watchers orphaned
    // (16 live wl-paste processes, each copy handled 8 times); the pkill in front cleans up earlier ones.
    Process {
        id: vigiaTexto
        running: true
        onExited: reinicio.start()
        // each copy on one line, in hex (UTF-8 → %xx → decodeURIComponent), instead of base64 with Qt.atob, which Qt deprecates
        command: ["sh", "-c", "mkdir -p \"$1\"; pkill -u \"$(id -u)\" -f \"^wl-paste --type text --watch sh -c wl-paste --list-types\"; exec setpriv --pdeathsig TERM wl-paste --type text --watch sh -c 'wl-paste --list-types | grep -q x-kde-passwordManagerHint && exit 0; head -c 200000 | od -An -v -tx1 | tr -d \" \\n\"; echo'", "sh", raiz.dir]
        stdout: SplitParser { onRead: (l) => { const t = Hex.texto(l); if (t.trim()) raiz.anadir("texto", t) } }
    }
    Process {
        id: vigiaImagen
        running: true
        onExited: reinicio.start()
        command: ["sh", "-c", "mkdir -p \"$1\"; pkill -u \"$(id -u)\" -f \"^wl-paste --type image/png --watch sh -c t=\"; exec setpriv --pdeathsig TERM wl-paste --type image/png --watch sh -c 't=\"$0/.nueva-$$\"; cat > \"$t\"; n=$(stat -c%s \"$t\" 2>/dev/null || echo 0); if [ \"$n\" -gt 0 ] && [ \"$n\" -le 31457280 ]; then f=\"$0/$(md5sum < \"$t\" | cut -c1-20).png\"; mv -f \"$t\" \"$f\"; echo \"$f\"; else rm -f \"$t\"; fi' \"$1\"", "sh", raiz.dir]
        stdout: SplitParser { onRead: (l) => raiz.anadir("imagen", l.trim()) }
    }
    property int caidas: 0      // waits longer each time (up to 1 min) if it won't start, e.g. without wl-clipboard
    Timer { id: reinicio; interval: Math.min(60000, 3000 * (1 + raiz.caidas)); onTriggered: { raiz.caidas++; if (!vigiaTexto.running) vigiaTexto.running = true; if (!vigiaImagen.running) vigiaImagen.running = true } }
}
