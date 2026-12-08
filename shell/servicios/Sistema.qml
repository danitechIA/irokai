pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Datos de Irokai que enseña la interfaz: kanji de la estética, actualizaciones pendientes, CPU/RAM
Singleton {
    id: raiz
    readonly property string estado: Quickshell.env("HOME") + "/.local/state/irokai"
    property string kanji: "色界"
    property int actualizaciones: 0
    property real cpu: 0
    property real ram: 0
    property real ramTotalGB: 0
    property real temperatura: 0
    property int usuarios: 0     // cuántas piezas quieren las cifras de CPU/RAM (solo se miden si alguien mira)
    property var _prev: null

    FileView {
        path: raiz.estado + "/kanji"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { const k = text().trim(); if (k) raiz.kanji = k }
    }
    FileView {
        path: raiz.estado + "/actualizaciones"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: raiz.actualizaciones = parseInt(text().trim()) || 0
    }
    property real gpu: -1
    property var procesos: []      // [{pid, pids, n, nombre, cpu, ramMB, propio}] agrupados por nombre (9 «chrome» = una fila)
    property bool verProcesos: false
    property int nucleos: 0         // (para dar el % de procesos sobre el total, como la cifra de arriba: ps lo da por núcleo y la suma pasaba de 100)
    FileView { id: gpuF; path: Quickshell.env("HOME") + "/.cache/irokai/gpu-intel"; printErrors: false }
    // Uso real de la GPU Intel (gpu_intel.py lee intel_gpu_top): SOLO mientras algo enseña el sistema (monitor, Hoy, widget).
    // Antes era un servicio de systemd encendido todo el día (~1 % de un núcleo y la GPU despertada cada segundo).
    readonly property bool hayIntelTop: _intelTop
    property bool _intelTop: false
    Process { running: true; command: ["sh", "-c", "[ -x /usr/bin/intel_gpu_top ] && lspci 2>/dev/null | grep -iE 'vga|3d' | grep -qi intel"]
        onExited: (c) => raiz._intelTop = c === 0 }
    Process { id: gpuMedidor; running: raiz.usuarios > 0 && raiz._intelTop
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Irokai.share + "/gpu_intel.py"] }
    // temperatura de la CPU: coretemp / k10temp / zenpower (el primero que haya)
    Process {
        id: buscaTemp; running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower|cpu_thermal) echo $h/temp1_input; exit;; esac; done; for t in x86_pkg_temp acpitz; do for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type 2>/dev/null)\" = $t ] && { echo $z/temp; exit; }; done; done"]   // (portátiles sin coretemp: la de la zona térmica)
        stdout: StdioCollector { onStreamFinished: if (text.trim()) tempF.path = text.trim() }
    }
    FileView { id: tempF; printErrors: false }
    // GPU de AMD (y algunas Intel nuevas): gpu_busy_percent; si no hay, la de Intel que deja irokai en la caché
    Process {
        id: buscaGpu; running: true
        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && { echo \"$f\"; exit; }; done"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) gpuSys.path = text.trim() }
    }
    FileView { id: gpuSys; printErrors: false }
    // Red: bajada y subida (bytes/s) de todas las interfaces menos lo
    property real bajada: 0
    property real subida: 0
    property var _redPrev: null
    FileView { id: redF; path: "/proc/net/dev"; printErrors: false }
    // Historial (los últimos 60 puntos, uno cada 2 s) para las gráficas
    property var historial: ({ cpu: [], ram: [], gpu: [], bajada: [], subida: [] })
    function _anotar(h, k, v) { const a = h[k].concat([v]); if (a.length > 60) a.shift(); h[k] = a }
    function bonito(bps) { return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : bps >= 1024 ? Math.round(bps / 1024) + " KB/s" : Math.round(bps) + " B/s" }
    Process {
        id: ps
        // el nombre al final (puede llevar espacios: «Web Content» descolocaba las columnas); sin hilos del núcleo (hijos de
        // kthreadd, pid 2); «propio» = tuyo y no vital: solo esos se pueden cerrar desde aquí (antes la calavera en «qs» o
        // «Hyprland» tiraba el escritorio, y en los del sistema no hacía nada)
        command: ["sh", Irokai.share + "/procesos.sh"]      // (ps con los nombres largos completos)
        stdout: StdioCollector { onStreamFinished: {
            const yo = Quickshell.env("USER") || "", vital = /^(Hyprland|qs|quickshell|systemd|dbus-.*|pipewire.*|wireplumber|uwsm.*|Xwayland|xdg-desktop-portal.*|gnome-keyring.*|polkit.*)$/
            raiz.procesos = text.trim().split("\n").map(l => /^\s*(\d+)\s+(\d+)\s+(\S+)\s+([\d.]+)\s+(\d+)\s+(.*)$/.exec(l)).filter(m => m)
                .map(m => ({ pid: +m[1], ppid: +m[2], nombre: m[6].trim(), cpu: +m[4], ramMB: Math.round(+m[5] / 1024), propio: m[3] === yo && !vital.test(m[6].trim()) }))
                .filter(p => p.pid !== 2 && p.ppid !== 2 && p.nombre !== "ps")
            raiz.procesos = raiz.agrupar(raiz.procesos).slice(0, 40)
        } }
    }
    // Como el administrador de tareas de Windows: una fila por app (antes chrome ocupaba 9 de 14 filas). Se cierra el grupo entero
    // y solo si todos son «propios» (tuyos y no vitales).
    function agrupar(lista) {
        const g = {}, orden = []
        for (const p of lista) {
            let x = g[p.nombre]
            if (!x) { x = g[p.nombre] = { pid: p.pid, pids: [], n: 0, nombre: p.nombre, cpu: 0, ramMB: 0, propio: true }; orden.push(x) }
            x.pids.push(p.pid); x.n++; x.cpu += p.cpu / Math.max(1, raiz.nucleos); x.ramMB += p.ramMB; x.propio = x.propio && p.propio
        }
        return orden.sort((a, b) => b.cpu - a.cpu || b.ramMB - a.ramMB)
    }
    function cerrarProceso(pid, forzar) { cerrarProcesos([pid], forzar) }
    function cerrarProcesos(pids, forzar) {
        if (!pids || !pids.length) return
        Quickshell.execDetached(["kill", forzar ? "-9" : "-15"].concat(pids.map(p => "" + p))); Qt.callLater(() => ps.running = true)
    }
    // Disco de / (bytes): solo con el monitor abierto (verProcesos), cada 30 s; lo enseña la cara «medidores»
    property real discoUsado: 0
    property real discoTotal: 0
    Process {
        id: df
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector { onStreamFinished: { const c = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
            if (c.length === 2 && c[1] > 0) { raiz.discoUsado = c[0]; raiz.discoTotal = c[1] } } }
    }
    Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: raiz.verProcesos; onTriggered: df.running = true }
    function medirDisco() { if (!df.running) df.running = true }   // una lectura suelta (el «Hoy» de pestañas al abrirse)
    // Cuánto lleva encendido el equipo, en texto («2 h 15 min», «3 d 4 h»). Lo leen los paneles al abrirse y cada minuto
    FileView { id: uptimeF; path: "/proc/uptime"; printErrors: false; blockLoading: true }
    function encendido(): string {
        uptimeF.reload(); const sg = parseFloat(uptimeF.text()) || 0, h = Math.floor(sg / 3600), m = Math.floor(sg % 3600 / 60)
        return h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + m + " min" : m + " min"
    }
    FileView { id: stat; path: "/proc/stat"; printErrors: false }
    FileView { id: mem; path: "/proc/meminfo"; printErrors: false }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: raiz.usuarios > 0
        onTriggered: raiz.muestrear()
    }
    // la CPU sale de comparar dos lecturas: la primera vez se repite a los 0,4 s (antes «Hoy» enseñaba 0 % durante 2 s)
    Timer { id: segundaLectura; interval: 400; onTriggered: raiz.muestrear() }
    function muestrear() {
        {
            const primera = !raiz._prev
            stat.reload(); mem.reload()
            const lineas = stat.text().split("\n")
            if (!raiz.nucleos) raiz.nucleos = Math.max(1, lineas.filter(l => /^cpu\d/.test(l)).length)
            const c = lineas[0].split(/\s+/).slice(1).map(Number)
            const inactivo = c[3] + c[4], total = c.reduce((a, b) => a + b, 0)
            if (raiz._prev) raiz.cpu = 1 - (inactivo - raiz._prev[0]) / Math.max(1, total - raiz._prev[1])
            raiz._prev = [inactivo, total]
            if (primera) segundaLectura.start()
            const m = {}
            for (const l of mem.text().split("\n")) { const p = l.split(/:\s+/); if (p[1]) m[p[0]] = parseInt(p[1]) }
            raiz.ramTotalGB = m.MemTotal / 1048576
            raiz.ram = 1 - m.MemAvailable / m.MemTotal
            let g = NaN
            if (gpuSys.path) { gpuSys.reload(); g = parseFloat(gpuSys.text()) }
            if (isNaN(g)) { gpuF.reload(); g = parseFloat(gpuF.text()) }
            raiz.gpu = isNaN(g) ? -1 : g / 100
            redF.reload()
            let rx = 0, tx = 0
            for (const l of redF.text().split("\n").slice(2)) {
                const [nom, resto] = l.split(":"); if (!resto || nom.trim() === "lo") continue
                const c = resto.trim().split(/\s+/).map(Number); rx += c[0]; tx += c[8]
            }
            const ahora = Date.now()
            if (raiz._redPrev) { const dt = Math.max(0.5, (ahora - raiz._redPrev[2]) / 1000)
                raiz.bajada = Math.max(0, (rx - raiz._redPrev[0]) / dt); raiz.subida = Math.max(0, (tx - raiz._redPrev[1]) / dt) }
            raiz._redPrev = [rx, tx, ahora]
            const h = Object.assign({}, raiz.historial)
            raiz._anotar(h, "cpu", raiz.cpu); raiz._anotar(h, "ram", raiz.ram); raiz._anotar(h, "gpu", Math.max(0, raiz.gpu))
            raiz._anotar(h, "bajada", raiz.bajada); raiz._anotar(h, "subida", raiz.subida)
            raiz.historial = h
            if (tempF.path) { tempF.reload(); raiz.temperatura = (parseInt(tempF.text()) || 0) / 1000 }
            if (raiz.verProcesos) ps.running = true
        }
    }
}
