pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Vpn.js" as Vpn
import "../nucleo"

// Network via nmcli (NetworkManager). Updated with "nmcli monitor", no polling.
Singleton {
    id: raiz
    property string tipo: "ninguna"   // wifi | cable | ninguna
    property string nombre: ""
    property int senal: 0
    property bool wifiEncendido: true
    property var redes: []            // [{ssid, senal, segura, activa}]
    property bool escaneado: false    // a scan has finished (otherwise "Buscando redes…" stayed forever with no networks)
    property bool hayTarjeta: true    // the machine has Wi-Fi (wired desktop: no)
    readonly property string icono: tipo === "cable" ? "󰈀" : tipo === "wifi" ? ["󰤯","󰤟","󰤢","󰤥","󰤨"][Math.min(4, Math.floor(senal / 20))] : "󰤮"

    function refrescar() { estado.running = true }
    function escanear() { escaneado = false; escaneo.running = true }   // ("Buscando…" while scanning)
    function alternarWifi() {
        Quickshell.execDetached(["nmcli", "radio", "wifi", wifiEncendido ? "off" : "on"]); wifiEncendido = !wifiEncendido
        if (wifiEncendido) { escaneado = false; trasEncender.restart() } else redes = []     // (after turning on, the card takes a moment to see networks)
    }
    Timer { id: trasEncender; interval: 3000; onTriggered: raiz.escanear() }
    // NetworkManager VPNs (quick settings → Wi-Fi → VPN; only shown if one is configured)
    property var vpns: []             // [{nombre, tipo, activa}]
    readonly property bool vpnActiva: vpns.some(v => v.activa)
    property string vpnEnCurso: ""    // the one coming up or going down: it takes a few seconds and the row said nothing
    function alternarVpn(v) {
        if (vpnProc.running) return
        vpnEnCurso = v.nombre
        vpnProc.command = ["nmcli", "connection", v.activa ? "down" : "up", "id", v.nombre]; vpnProc.running = true
    }
    Process { id: vpnProc
        stderr: StdioCollector { onStreamFinished: if (text.trim()) Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "network-vpn", Idioma.t("No se pudo cambiar la VPN"), text.trim().split("\n").pop().replace(/^Error: */, "")]) }
        onExited: { raiz.vpnEnCurso = ""; raiz.refrescar() } }
    // Joining a network. It used to be launched and forgotten: with a wrong password nothing happened and nothing was said
    property var conocidas: []        // names of the Wi-Fi networks already saved
    property string conectando: ""
    property string fallo: ""         // the last network that couldn't be joined
    property bool estrena: false      // it wasn't saved before this attempt
    function conectar(ssid, clave) {
        if (conexion.running) return
        fallo = ""; conectando = ssid; estrena = conocidas.indexOf(ssid) < 0
        conexion.command = clave ? ["nmcli", "-w", "40", "device", "wifi", "connect", ssid, "password", clave]
            : conocidas.indexOf(ssid) >= 0 ? ["nmcli", "-w", "40", "connection", "up", "id", ssid] : ["nmcli", "-w", "40", "device", "wifi", "connect", ssid]
        conexion.running = true
    }
    function olvidar(ssid) { if (borrado.running) return; if (fallo === ssid) fallo = ""; borrado.command = ["nmcli", "connection", "delete", "id", ssid]; borrado.running = true }
    Process { id: borrado
        stderr: StdioCollector { onStreamFinished: if (text.trim()) Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "network-wireless", Idioma.t("No se pudo olvidar la red"), text.trim().split("\n").pop()]) }
        onExited: { raiz.refrescar(); raiz.escanear() } }
    // (launched and forgotten too: if NetworkManager refused, the network stayed connected without a word)
    function desconectar() {
        if (tipo !== "wifi" || !nombre || corte.running) return
        corte.command = ["nmcli", "connection", "down", "id", nombre]; corte.running = true
    }
    Process { id: corte
        stderr: StdioCollector { onStreamFinished: if (text.trim()) Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "network-wireless", Idioma.t("No se pudo desconectar"), text.trim().split("\n").pop()]) }
        onExited: raiz.refrescar() }
    Process { id: conexion
        onExited: (c) => { const s = raiz.conectando; raiz.conectando = ""
            if (c !== 0) {
                raiz.fallo = s
                // NetworkManager saves the network even with a wrong password; it then looked like one of yours and the
                // next click tried that bad password again instead of asking. Only what this attempt created
                if (raiz.estrena) { sobra.command = ["nmcli", "connection", "delete", "id", s]; sobra.running = true; return }
            }
            raiz.refrescar(); raiz.escanear() } }
    Process { id: sobra; onExited: { raiz.refrescar(); raiz.escanear() } }
    // What a click on the network button does: on cable it used to switch the Wi-Fi card off and on without a word
    function pulsar() { if (tipo === "cable" || !hayTarjeta) Paneles.abrir("rapidos", "wifi"); else alternarWifi() }

    Process {
        id: estado
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION device; echo '#'; nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | grep '^yes' ; echo '#'; nmcli radio wifi; echo '#'; nmcli -t -f NAME,TYPE,ACTIVE con show 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: {
            const partes = text.split(/^#\n/m)
            let t = "ninguna", n = ""
            for (const c of Vpn.campos(partes[0])) {      // (a "(?<!" regex here: Qt ignores it silently and you were always offline)
                if (c[1] !== "connected") continue
                if (c[0] === "ethernet") { t = "cable"; n = c[2]; break }
                if (c[0] === "wifi" && t !== "cable") { t = "wifi"; n = c[2] }
            }
            raiz.hayTarjeta = (partes[0] || "").split("\n").some(l => l.split(":")[0] === "wifi")
            raiz.tipo = t; raiz.nombre = n
            const s = (partes[1] || "").trim().split(":")[1]
            raiz.senal = s ? parseInt(s) : 0
            raiz.wifiEncendido = (partes[2] || "").trim() === "enabled"
            raiz.vpns = Vpn.leer(partes[3] || "")
            raiz.conocidas = Vpn.wifis(partes[3] || "")
        } }
    }
    Process {
        id: escaneo
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector { onStreamFinished: {
            const vistas = {}
            for (const l of text.split("\n")) {
                const c = l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":"))
                if (c.length < 4 || !c[1]) continue
                const r = { ssid: c[1], senal: parseInt(c[2]) || 0, segura: c[3] !== "" && c[3] !== "--", activa: c[0] === "*" }
                if (!vistas[r.ssid] || vistas[r.ssid].senal < r.senal || r.activa) vistas[r.ssid] = r
            }
            // yours first: in a block of flats the neighbours' stronger ones pushed it out of the list
            const mia = r => raiz.conocidas.indexOf(r.ssid) >= 0
            raiz.redes = Object.values(vistas).sort((a, b) => (b.activa - a.activa) || (mia(b) - mia(a)) || (b.senal - a.senal))
            raiz.escaneado = true
        } }
    }
    // if NetworkManager restarts, "nmcli monitor" ends: it's launched again (waiting longer each time, up to 1 min)
    property int caidasMonitor: 0
    Process {
        id: monitorRed
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]   // (muere con el escritorio: sin huérfanos)
        stdout: SplitParser { onRead: ret.restart() }
        onExited: rearrancar.start()
    }
    Timer { id: rearrancar; interval: Math.min(60000, 3000 * (1 + raiz.caidasMonitor))
        onTriggered: { raiz.caidasMonitor++; ret.restart(); monitorRed.running = true } }
    Timer { id: ret; interval: 300; onTriggered: raiz.refrescar() }
    Timer { interval: 30000; running: raiz.tipo === "wifi"; repeat: true; onTriggered: raiz.refrescar() }
    Component.onCompleted: refrescar()
}
