pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Hex.js" as Hex

// Historial del portapapeles (texto e imágenes), con fijados. Usa wl-paste --watch (wl-clipboard), sin cliphist.
// Guardado en ~/.cache/irokai/portapapeles/ (historial.json + imágenes). Máx. 60 entradas sin fijar.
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
    FileView { id: archivo; path: raiz.dir + "/historial.json"; atomicWrites: true; printErrors: false
        onLoaded: {
            let l; try { l = JSON.parse(text()) } catch (e) { return }     // (roto: no se borra nada)
            if (!Array.isArray(l)) return
            raiz.lista = l
            // imágenes que ya no están en el historial (de otras sesiones, o a medio guardar): fuera, para no llenar ~/.cache
            const usadas = l.filter(x => x && x.tipo === "imagen").map(x => x.valor)
            Quickshell.execDetached(["sh", "-c", 'd=$1; shift; for f in "$d"/*.png "$d"/.nueva-*; do [ -e "$f" ] || continue; u=0; for g; do [ "$g" = "$f" ] && u=1 && break; done; [ $u = 1 ] || rm -f -- "$f"; done', "sh", raiz.dir].concat(usadas))
        } }

    // Imágenes: el archivo se llama como su contenido (md5), así la misma imagen copiada dos veces —o recopiada desde
    // el historial— es una sola entrada y un solo archivo (antes se repetían); más de 30 MB no se guardan.
    // Texto: cada copia llega como una línea en base64 (así caben saltos de línea). Las contraseñas de los gestores
    // se marcan con x-kde-passwordManagerHint y no se guardan.
    // si wl-paste se cae (p. ej. se reinicia el compositor), vuelve a vigilar a los 3 s: si no, el historial dejaba de guardar.
    // setpriv --pdeathsig: muere con el escritorio. Antes cada reinicio del escritorio dejaba los dos vigías huérfanos
    // (03/12/2026: 16 wl-paste vivos y cada copia se procesaba 8 veces); el pkill de delante limpia los de antes.
    Process {
        id: vigiaTexto
        running: true
        onExited: reinicio.start()
        // cada copia en una línea, en hexadecimal (UTF-8 → %xx → decodeURIComponent). Antes: base64 con Qt.atob, que Qt da por obsoleto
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
    property int caidas: 0      // espera cada vez más (hasta 1 min) si no arranca, p. ej. sin wl-clipboard
    Timer { id: reinicio; interval: Math.min(60000, 3000 * (1 + raiz.caidas)); onTriggered: { raiz.caidas++; if (!vigiaTexto.running) vigiaTexto.running = true; if (!vigiaImagen.running) vigiaImagen.running = true } }
}
