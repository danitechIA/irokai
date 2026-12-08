"""Portátil: aviso de batería baja al 20, 10 y 5 % (urgente), una vez por umbral; se rearma al enchufar el cargador."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipUnless(shutil.which("node"), "sin node")
class BateriaPc(unittest.TestCase):
    def test_umbrales(self):
        r = json.loads(subprocess.run(["node", str(AQUI / "bateria_pc.js")], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r["pasos"], [[], [20, False], [], [10, False], [], [4, True], [], [], [18, False]])
        self.assertIn("quedan 1 h 15 min aprox.", r["t"])
        # monitor del sistema: carga, tiempo y salud
        self.assertEqual(r["res"], ["100 % · cargada · salud 72 % (dura menos que nueva)", "43 % · quedan 3 h 10 min",
                                    "20 % · llena en 40 min · salud 55 % (muy gastada: piensa en cambiarla)"])

    def test_monitor(self):
        m = (AQUI.parents[2] / "shell/modulos/sistema/Monitor.qml").read_text(encoding="utf-8")
        self.assertIn('import "../../servicios/BateriaPc.js" as BP', m)
        self.assertIn("UPower.devices.values.find(x => x.isLaptopBattery && x.healthSupported)", m)
        self.assertIn("salud: parent.bat ? parent.bat.healthPercentage : -1", m)

    def test_barra_clic_derecho(self):
        b = (AQUI.parents[2] / "shell/modulos/barra/Barra.qml").read_text(encoding="utf-8")
        self.assertIn('MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: Paneles.abrir("sistema") }', b)
        self.assertIn("implicitWidth: filaBat.implicitWidth", b)          # (no dentro del Row: lo colocaría como un icono más)

    def test_servicio(self):
        s = (AQUI.parents[2] / "shell/nucleo/Rendimiento.qml").read_text(encoding="utf-8")
        self.assertIn('import "../servicios/BateriaPc.js" as BP', s)
        self.assertIn("UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent", s)


if __name__ == "__main__":
    unittest.main()
