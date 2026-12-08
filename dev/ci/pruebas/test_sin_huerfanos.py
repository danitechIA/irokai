"""Procesos que el escritorio deja vivos mucho rato (vigías del portapapeles, nmcli monitor): mueren con él
(setpriv --pdeathsig). Antes cada reinicio del escritorio dejaba los wl-paste huérfanos (16 vivos el 03/12/2026 y cada
copia se procesaba 8 veces); al arrancar se limpian los de versiones anteriores."""
import os, re, shutil, subprocess, time, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell/servicios"


class SinHuerfanos(unittest.TestCase):
    def test_vigias(self):
        p = (S / "Portapapeles.qml").read_text(encoding="utf-8")
        self.assertEqual(p.count("exec setpriv --pdeathsig TERM wl-paste"), 2)
        self.assertNotRegex(p, r"exec wl-paste --type")
        self.assertIn('pkill -u \\"$(id -u)\\" -f \\"^wl-paste --type text --watch sh -c wl-paste --list-types\\"', p)
        self.assertIn('["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]', (S / "Red.qml").read_text(encoding="utf-8"))
        self.assertIn('["setpriv", "--pdeathsig", "TERM", "dbus-monitor", "--system"', (S / "Sesion.qml").read_text(encoding="utf-8"))

    @unittest.skipUnless(shutil.which("setpriv"), "sin setpriv")
    def test_muere_con_el_padre(self):
        padre = subprocess.Popen(["bash", "-c", 'sh -c "exec setpriv --pdeathsig TERM sleep 4242" & sleep 0.3; echo listo'], stdout=subprocess.PIPE, text=True)
        padre.communicate(timeout=5)
        time.sleep(0.5)
        vivos = subprocess.run(["pgrep", "-f", "^sleep 4242"], capture_output=True, text=True).stdout.split()
        for v in vivos: os.kill(int(v), 9)
        self.assertEqual(vivos, [])


if __name__ == "__main__":
    unittest.main()
