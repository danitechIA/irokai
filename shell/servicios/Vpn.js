.pragma library
// NetworkManager VPNs (WireGuard, OpenVPN…): from "nmcli -t -f NAME,TYPE,ACTIVE con show" to [{nombre, tipo, activa}].
// (nmcli -t escapes ":" in names as "\:")
function campos(texto) {
    return String(texto || "").split("\n").map(l => l.replace(/\\\\/g, "\u0002").replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":").replace(/\u0002/g, "\\")))
        .filter(c => c.length >= 3 && c[0])
}
// the Wi-Fi networks already saved, by name (NetworkManager names them after the network)
function wifis(texto) { return campos(texto).filter(c => c[1] === "802-11-wireless").map(c => c[0]) }
function leer(texto) {
    const r = []
    for (const c of campos(texto)) {
        if (c[1] !== "vpn" && c[1] !== "wireguard") continue
        r.push({ nombre: c[0], tipo: c[1] === "wireguard" ? "WireGuard" : "VPN", activa: c[2] === "yes" })
    }
    return r.sort((a, b) => a.nombre.localeCompare(b.nombre))     // (not "active first": the rows swapped places under the mouse)
}
