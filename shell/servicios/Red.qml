pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Vpn.js" as Vpn

// Red con nmcli (NetworkManager). Se actualiza con «nmcli monitor», sin sondear.
Singleton {
    id: raiz
    property string tipo: "ninguna"   // wifi | cable | ninguna
    property string nombre: ""
    property int senal: 0
    property bool wifiEncendido: true
    property var redes: []            // [{ssid, senal, segura, activa}]
    property bool escaneado: false    // ya terminó una búsqueda (si no, «Buscando redes…» se quedaba para siempre sin redes)
    property bool hayTarjeta: true    // el equipo tiene Wi-Fi (sobremesa con cable: no)
    readonly property string icono: tipo === "cable" ? "󰈀" : tipo === "wifi" ? ["󰤯","󰤟","󰤢","󰤥","󰤨"][Math.min(4, Math.floor(senal / 20))] : "󰤮"

    function refrescar() { estado.running = true }
    function escanear() { escaneado = false; escaneo.running = true }   // («Buscando…» mientras busca)
    function alternarWifi() {
        Quickshell.execDetached(["nmcli", "radio", "wifi", wifiEncendido ? "off" : "on"]); wifiEncendido = !wifiEncendido
        if (wifiEncendido) { escaneado = false; trasEncender.restart() } else redes = []     // (al encender, la tarjeta tarda un poco en ver redes)
    }
    Timer { id: trasEncender; interval: 3000; onTriggered: raiz.escanear() }
    // VPN de NetworkManager (Ajustes rápidos → Wi-Fi → VPN; solo se ve si hay alguna configurada)
    property var vpns: []             // [{nombre, tipo, activa}]
    readonly property bool vpnActiva: vpns.some(v => v.activa)
    function alternarVpn(v) {
        vpnProc.command = ["nmcli", "connection", v.activa ? "down" : "up", "id", v.nombre]; vpnProc.running = true
    }
    Process { id: vpnProc
        stderr: StdioCollector { onStreamFinished: if (text.trim()) Quickshell.execDetached(["notify-send", "-a", "Irokai", "-i", "network-vpn", "No se pudo cambiar la VPN", text.trim().split("\n").pop()]) }
        onExited: raiz.refrescar() }
    function conectar(ssid, clave) {
        Quickshell.execDetached(clave ? ["nmcli", "device", "wifi", "connect", ssid, "password", clave] : ["nmcli", "device", "wifi", "connect", ssid])
    }

    Process {
        id: estado
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION device; echo '#'; nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | grep '^yes' ; echo '#'; nmcli radio wifi; echo '#'; nmcli -t -f NAME,TYPE,ACTIVE con show 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: {
            const partes = text.split("#\n")
            let t = "ninguna", n = ""
            for (const l of (partes[0] || "").split("\n")) {
                const c = l.split(":")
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
            raiz.redes = Object.values(vistas).sort((a, b) => (b.activa - a.activa) || (b.senal - a.senal))
            raiz.escaneado = true
        } }
    }
    // si NetworkManager se reinicia, «nmcli monitor» termina: se vuelve a lanzar (esperando más cada vez, hasta 1 min)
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
