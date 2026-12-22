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

    def test_los_propios_sin_la_variable_USER(self):
        """Se miraban con $USER: si faltaba o era otro, no se podía cerrar ningún proceso desde el monitor."""
        ent = {k: v for k, v in os.environ.items() if k != "USER"}
        r = subprocess.run(["sh", str(SH)], capture_output=True, text=True, timeout=30, env=ent)
        yo = [l.split()[2] for l in r.stdout.splitlines() if l.split()[0] == str(os.getpid())]
        self.assertEqual(yo, ["yo"])
        self.assertIn('P.leer(text, "yo")', (RAIZ / "shell/servicios/Sistema.qml").read_text(encoding="utf-8"))

    def test_el_monitor_lo_usa(self):
        self.assertIn('command: ["sh", Irokai.share + "/procesos.sh"]', (RAIZ / "shell/servicios/Sistema.qml").read_text(encoding="utf-8"))


class FilasDelMonitor(unittest.TestCase):
    def test_cada_fila_lee_sus_datos_en_vivo(self):
        """Con objectProp, un proceso que subía en la lista conservaba el consumo y los números de proceso viejos (y se cerraban esos)."""
        t = (Path(__file__).resolve().parents[3] / "shell/modulos/sistema/Monitor.qml").read_text(encoding="utf-8")
        self.assertNotIn('objectProp:', t)
        self.assertIn("panel.filas.find(f => f.nombre === modelData)", t)
        self.assertNotIn("modelData.pids", t)


if __name__ == "__main__":
    unittest.main()
