.pragma library
// VPN de NetworkManager (WireGuard, OpenVPN…): de «nmcli -t -f NAME,TYPE,ACTIVE con show» a [{nombre, tipo, activa}].
// (nmcli -t escapa los «:» del nombre como «\:»)
function leer(texto) {
    const r = []
    for (const l of String(texto || "").split("\n")) {
        const c = l.replace(/\\\\/g, "\u0002").replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":").replace(/\u0002/g, "\\"))
        if (c.length < 3 || !c[0]) continue
        if (c[1] !== "vpn" && c[1] !== "wireguard") continue
        r.push({ nombre: c[0], tipo: c[1] === "wireguard" ? "WireGuard" : "VPN", activa: c[2] === "yes" })
    }
    return r.sort((a, b) => (b.activa - a.activa) || a.nombre.localeCompare(b.nombre))
}
