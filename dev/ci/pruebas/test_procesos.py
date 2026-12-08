"""share/procesos.sh: los nombres de 15 letras (corte del núcleo) se completan con el programa de su línea de órdenes."""
import os, shutil, subprocess, tempfile, time, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
SH = RAIZ / "share" / "procesos.sh"


@unittest.skipUnless(shutil.which("ps") and Path("/proc/self/cmdline").exists(), "sin ps o /proc")
class Procesos(unittest.TestCase):
    def test_nombre_largo_completo(self):
        d = Path(tempfile.mkdtemp())
        largo = d / "irokai-prueba-nombre-largo"
        shutil.copy(shutil.which("sleep"), largo)
        p = subprocess.Popen([str(largo), "30"])
        try:
            time.sleep(0.3)
            r = subprocess.run(["sh", str(SH)], capture_output=True, text=True, timeout=30)
            fila = [l for l in r.stdout.splitlines() if l.split()[0] == str(p.pid)]
            self.assertEqual(len(fila), 1, r.stdout[-500:])
            self.assertTrue(fila[0].endswith(" irokai-prueba-nombre-largo"), fila[0])
            corto = [l for l in r.stdout.splitlines() if l.split()[0] == str(os.getpid())]
            self.assertTrue(corto and corto[0].split()[-1].startswith("python"), corto)
        finally:
            p.kill(); p.wait(); shutil.rmtree(d, ignore_errors=True)

    def test_el_monitor_lo_usa(self):
        self.assertIn('command: ["sh", Irokai.share + "/procesos.sh"]', (RAIZ / "shell/servicios/Sistema.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
