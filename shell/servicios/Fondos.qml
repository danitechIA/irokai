pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Wallpaper list for the picker (share/fondos_lista.py): categories, dominant colour, favourites, date
Singleton {
    id: raiz
    property var todos: []
    property var categorias: []
    property bool cargando: false
    property string ultimaLista: ""
    readonly property string share: Irokai.share
    readonly property var colores: [["rojo", "#e53935"], ["naranja", "#fb8c00"], ["amarillo", "#fdd835"], ["verde", "#43a047"], ["cian", "#00acc1"],
        ["azul", "#1e88e5"], ["morado", "#8e24aa"], ["rosa", "#ec407a"], ["oscuro", "#212121"], ["claro", "#eeeeee"]]

    function cargar() { if (!proc.running) { cargando = true; proc.running = true } }
    // (a new object, not the same one changed: with that QML saw nothing new and the heart never appeared)
    function marcarFavorito(f) { const si = !f.f; todos = todos.map(x => x.o === f.o ? Object.assign({}, x, { f: si }) : x); ultimaLista = ""; Quickshell.execDetached([Irokai.bin, "fondo", "favorito", f.o, si ? "si" : "no"]) }
    // the hidden ones of this session, last one last: Ctrl+Z brings them back to their place
    property var ocultados: []       // [{ f, i }]
    function ocultar(f) { ocultados = ocultados.concat([{ f: f, i: todos.findIndex(x => x.o === f.o) }]); todos = todos.filter(x => x.o !== f.o); ultimaLista = ""; Quickshell.execDetached(["env", "IROKAI_NO_SALTAR=1", Irokai.bin, "fondo", "ocultar", f.o]) }
    function mostrarUltimo() {
        if (!ocultados.length) return null
        const u = ocultados[ocultados.length - 1], l = todos.filter(x => x.o !== u.f.o); l.splice(Math.max(0, u.i), 0, u.f)
        ocultados = ocultados.slice(0, -1); todos = l; ultimaLista = ""; Quickshell.execDetached([Irokai.bin, "fondo", "mostrar", u.f.o]); return u.f
    }
    function poner(f, pantalla) {
        if (f.v) Irokai.ejecutar(["animado", f.o])
        else if (pantalla) Irokai.ejecutar(["fondo", "en", pantalla, f.o])
        else Irokai.ejecutar(["fondo", f.o])
    }

    // Videos without a thumbnail frame: extracted one at a time, at low priority (like the CLI's "fotograma")
    property var pendientes: []
    property var pedidos: ({})
    signal fotogramaListo(string original, string ruta)
    function pedirFotograma(f) {
        if (!f || !f.v || pedidos[f.o]) return
        pedidos[f.o] = true; pendientes = pendientes.concat([f]); siguienteFotograma()
    }
    function siguienteFotograma() {
        if (fotograma.running || !pendientes.length) return
        const f = pendientes[0]; pendientes = pendientes.slice(1)
        fotograma.fondo = f
        fotograma.salida = Quickshell.env("HOME") + "/.local/state/irokai/fotogramas/" + f.o.split("/").slice(-2).join("/") + ".png"      // (ruta_fotograma in 52-animated.sh)
        fotograma.running = true
    }
    Process {
        id: fotograma
        property var fondo
        property string salida
        command: ["sh", "-c", 'mkdir -p "$(dirname "$2")"; nice -n 15 ffmpeg -loglevel error -y -t 8 -i "$1" -vf thumbnail=60 -frames:v 1 "$2" 2>/dev/null || nice -n 15 ffmpeg -loglevel error -y -i "$1" -frames:v 1 "$2"', "sh", fondo ? fondo.o : "", salida]
        onExited: (c) => {
            // only that card hears about it: reassigning "todos" rebuilt the whole carousel/honeycomb on every frame, and
            // scrolling fast through "animados" made every card blink (white) again and again
            if (c === 0 && fondo) { fondo.m = salida; raiz.fotogramaListo(fondo.o, salida) }
            raiz.siguienteFotograma()
        }
    }

    Process {
        id: proc
        command: ["sh", "-c", `W="$HOME/Imágenes/Wallpapers"; [ -f "$HOME/.config/irokai/irokai.conf" ] && eval "$(grep '^WALLPAPERS=' "$HOME/.config/irokai/irokai.conf")"
                 exec python3 "$1/fondos_lista.py" "\${WALLPAPERS:-$W}" "$HOME/.cache/irokai/miniaturas" "$2"`, "sh", raiz.share, Fondo.actual]
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("fondos_lista:", text.trim().slice(0, 300)) }
        onExited: (c) => { if (c !== 0) console.warn("fondos_lista salió con", c, raiz.share) }
        stdout: StdioCollector { onStreamFinished: {
            // same as last time (the usual case when reopening the picker): leave it alone. Reassigning it rebuilt the whole
            // carousel or honeycomb, and each open cost ~260 ms of CPU with 500 wallpapers (dev/rendimiento.py)
            const fondos = text.slice(text.indexOf('"fondos"'))
            if (fondos === raiz.ultimaLista && raiz.todos.length) { raiz.cargando = false; return }
            try {
                const d = JSON.parse(text)
                raiz.ultimaLista = fondos
                raiz.todos = d.fondos
                const cs = []; for (const f of d.fondos) if (cs.indexOf(f.c) < 0) cs.push(f.c)
                raiz.categorias = cs
            } catch (e) { console.warn("fondos_lista: JSON", e, text.length) }
            raiz.cargando = false
        } }
    }
}
