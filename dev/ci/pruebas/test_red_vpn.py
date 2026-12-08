"""Ajustes rápidos → Wi-Fi → VPN: las VPN de NetworkManager (WireGuard, OpenVPN…) se ven y se encienden con un clic."""
import shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent
S = AQUI.parents[2] / "shell"


class RedVpn(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_leer(self):
        subprocess.run(["node", str(AQUI / "red_vpn.js")], check=True, capture_output=True)

    def test_piezas(self):
        r = (S / "servicios/Red.qml").read_text(encoding="utf-8")
        self.assertIn('import "Vpn.js" as Vpn', r)
        self.assertIn("nmcli -t -f NAME,TYPE,ACTIVE con show", r)
        self.assertIn('["nmcli", "connection", v.activa ? "down" : "up", "id", v.nombre]', r)
        self.assertIn('Icono { visible: Red.vpnActiva; text: "󰦝"', (S / "modulos/barra/Barra.qml").read_text(encoding="utf-8"))
        self.assertIn("Red.alternarVpn(modelData)", (S / "modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
