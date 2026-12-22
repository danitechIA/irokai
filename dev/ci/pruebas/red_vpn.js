// Vpn.js: lee las VPN de nmcli -t. Lo usa test_red_vpn.py.
const fs = require("fs"), path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../../../shell/servicios/Vpn.js"), "utf8").replace(/^\.pragma.*$/m, "")
const leer = new Function(src + "; return leer")()
const wifis = new Function(src + "; return wifis")()
const r = leer("Conexión cableada 1:802-3-ethernet:yes\nlo:loopback:yes\nTrabajo\\: oficina:vpn:no\nwg-casa:wireguard:yes\ntun0:tun:yes\n\n")
const ok = JSON.stringify(r) === JSON.stringify([{ nombre: "Trabajo: oficina", tipo: "VPN", activa: false }, { nombre: "wg-casa", tipo: "WireGuard", activa: true }])
if (!ok || leer("").length !== 0) { console.error("✘", JSON.stringify(r)); process.exit(1) }
if (JSON.stringify(wifis("Casa\\:5G:802-11-wireless:yes\nwg:wireguard:no\nBar:802-11-wireless:no")) !== '["Casa:5G","Bar"]') { console.error("✘ wifis"); process.exit(1) }
console.log("✔ VPN")
