pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "Procesos.js" as P

// Irokai data shown in the UI: the look's kanji, pending updates, CPU/RAM
Singleton {
    id: raiz
    readonly property string kanji: "色界"
    property int actualizaciones: 0
    property real cpu: 0
    property real ram: 0
    property real ramTotalGB: 0
    property real temperatura: 0
    property int usuarios: 0     // how many pieces want the CPU/RAM figures (only measured while someone is looking)
    property var _prev: null

    ArchivoEstado { nombre: "actualizaciones"; inicial: "0"; onLoaded: raiz.actualizaciones = parseInt(text().trim()) || 0 }
    property real gpu: -1
    property var procesos: []      // [{pids, n, nombre, cpu, ramMB, propio}] grouped by name (9 "chrome" = one row), see Procesos.js
    property bool verProcesos: false
    property int nucleos: 0         // (to give process % of the total, like the figure above: ps reports per core and the sum went over 100)
    FileView { id: gpuF; path: Quickshell.env("HOME") + "/.cache/irokai/gpu-intel"; printErrors: false }
    // Real Intel GPU usage (gpu_intel.py reads intel_gpu_top): ONLY while something shows the system (monitor, Hoy, widget).
    // A permanent systemd service cost ~1 % of a core and woke the GPU every second.
    property bool _intelTop: false
    Process { running: true; command: ["sh", "-c", "[ -x /usr/bin/intel_gpu_top ] && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel"]
        onExited: (c) => raiz._intelTop = c === 0 }
    Process { id: gpuMedidor; running: raiz.usuarios > 0 && raiz._intelTop
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Irokai.share + "/gpu_intel.py"] }
    // CPU temperature: coretemp / k10temp / zenpower (whichever exists first)
    Process {
        id: buscaTemp; running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower|cpu_thermal) echo $h/temp1_input; exit;; esac; done; for t in x86_pkg_temp acpitz; do for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type 2>/dev/null)\" = $t ] && { echo $z/temp; exit; }; done; done"]   // (laptops without coretemp: the thermal zone's)
        stdout: StdioCollector { onStreamFinished: if (text.trim()) tempF.path = text.trim() }
    }
    FileView { id: tempF; printErrors: false }
    // AMD GPUs (and some newer Intel): gpu_busy_percent; otherwise the Intel figure irokai leaves in the cache
    Process {
        id: buscaGpu; running: true
        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && { echo \"$f\"; exit; }; done"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) gpuSys.path = text.trim() }
    }
    FileView { id: gpuSys; printErrors: false }
    // Network: down and up (bytes/s) of the network cards
    property real bajada: 0
    property real subida: 0
    property var _redPrev: null
    FileView { id: redF; path: "/proc/net/dev"; printErrors: false }
    // History (last 60 points, one every 2 s) for the graphs
    property var historial: ({ cpu: [], ram: [], gpu: [], bajada: [], subida: [] })
    function _anotar(h, k, v) { const a = h[k].concat([v]); if (a.length > 60) a.shift(); h[k] = a }
    function bonito(bps) { return bps >= 1048576 ? Idioma.decimal(bps / 1048576) + " MB/s" : bps >= 1024 ? Math.round(bps / 1024) + " KB/s" : Math.round(bps) + " B/s" }
    Process {
        id: ps
        command: ["sh", Irokai.share + "/procesos.sh"]      // (ps with full long names)
        stdout: StdioCollector { onStreamFinished: {
            const l = P.leer(text, "yo"), t = Date.now()
            const primera = !raiz._antes || t - raiz._antesT > 10000
            raiz.procesos = P.agrupar(P.ahora(l, primera ? null : raiz._antes, (t - raiz._antesT) / 1000), raiz.nucleos)
            raiz._antes = P.tics(l); raiz._antesT = t
            if (primera) otraVez.start()       // (what each one uses NOW takes two readings: the second one right away)
        } }
    }
    property var _antes: null
    property real _antesT: 0
    Timer { id: otraVez; interval: 700; onTriggered: if (raiz.verProcesos) ps.running = true }
    function cerrarProcesos(pids, forzar) {
        if (!pids || !pids.length) return
        Quickshell.execDetached(["kill", forzar ? "-9" : "-15"].concat(pids.map(p => "" + p))); Qt.callLater(() => ps.running = true)
    }
    // Disk usage of / (bytes): only with the monitor open (verProcesos), every 30 s; shown by the "gauges" face
    property real discoUsado: 0
    property real discoTotal: 0
    property real discoLibre: 0      // what you can really use: total − used also counts the 5 % ext4 keeps for the system
    Process {
        id: df
        command: ["df", "-B1", "--output=used,size,avail", "/"]
        stdout: StdioCollector { onStreamFinished: { const c = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
            if (c.length === 3 && c[1] > 0) { raiz.discoLibre = c[2]; raiz.discoUsado = c[0]; raiz.discoTotal = c[1] } } }
    }
    Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: raiz.verProcesos; onTriggered: df.running = true }
    function medirDisco() { if (!df.running) df.running = true }
    property int usuariosDisco: 0   // bar "Disco" pieces: a reading a minute while one is on screen
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: raiz.usuariosDisco > 0; onTriggered: raiz.medirDisco() }   // a one-off reading (the tabbed "Hoy" when it opens)
    // Uptime as text ("2 h 15 min", "3 d 4 h"). Panels read it when opening and every minute
    FileView { id: uptimeF; path: "/proc/uptime"; printErrors: false; blockLoading: true }
    function encendido(): string {
        uptimeF.reload(); const sg = parseFloat(uptimeF.text()) || 0, h = Math.floor(sg / 3600), m = Math.floor(sg % 3600 / 60)
        return h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : Idioma.duracion(h * 60 + m)
    }
    FileView { id: stat; path: "/proc/stat"; printErrors: false }
    FileView { id: mem; path: "/proc/meminfo"; printErrors: false }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: raiz.usuarios > 0
        onTriggered: raiz.muestrear()
    }
    // CPU usage comes from comparing two readings: the first time it repeats after 0.4 s (otherwise "Hoy" showed 0 % for 2 s)
    Timer { id: segundaLectura; interval: 400; onTriggered: raiz.muestrear() }
    function muestrear() {
        {
            const primera = !raiz._prev
            stat.reload(); mem.reload()
            const lineas = stat.text().split("\n")
            if (!raiz.nucleos) raiz.nucleos = Math.max(1, lineas.filter(l => /^cpu\d/.test(l)).length)
            const c = lineas[0].split(/\s+/).slice(1).map(Number)
            const inactivo = c[3] + c[4], total = c.reduce((a, b) => a + b, 0)
            if (raiz._prev) raiz.cpu = Math.round((1 - (inactivo - raiz._prev[0]) / Math.max(1, total - raiz._prev[1])) * 100) / 100   // (no finer than what is shown, so an idle desktop repaints nothing)
            raiz._prev = [inactivo, total]
            if (primera) segundaLectura.start()
            const m = {}
            for (const l of mem.text().split("\n")) { const p = l.split(/:\s+/); if (p[1]) m[p[0]] = parseInt(p[1]) }
            raiz.ramTotalGB = m.MemTotal / 1048576
            raiz.ram = Math.round((1 - m.MemAvailable / m.MemTotal) * 200) / 200
            let g = NaN
            if (gpuSys.path) { gpuSys.reload(); g = parseFloat(gpuSys.text()) }
            if (isNaN(g)) { gpuF.reload(); g = parseFloat(gpuF.text()) }
            raiz.gpu = isNaN(g) ? -1 : g / 100
            redF.reload()
            const [rx, tx] = P.red(redF.text())
            const ahora = Date.now()
            if (raiz._redPrev) { const dt = Math.max(0.5, (ahora - raiz._redPrev[2]) / 1000)
                raiz.bajada = Math.max(0, (rx - raiz._redPrev[0]) / dt); raiz.subida = Math.max(0, (tx - raiz._redPrev[1]) / dt) }
            raiz._redPrev = [rx, tx, ahora]
            const h = Object.assign({}, raiz.historial)
            raiz._anotar(h, "cpu", raiz.cpu); raiz._anotar(h, "ram", raiz.ram); raiz._anotar(h, "gpu", Math.max(0, raiz.gpu))
            raiz._anotar(h, "bajada", raiz.bajada); raiz._anotar(h, "subida", raiz.subida)
            raiz.historial = h
            if (tempF.path) { tempF.reload(); raiz.temperatura = Math.round((parseInt(tempF.text()) || 0) / 1000) }
            if (raiz.verProcesos) ps.running = true
        }
    }
}
