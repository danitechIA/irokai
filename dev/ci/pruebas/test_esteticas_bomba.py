"""Estética importada con 20.000 archivos vacíos (auditoría de robustez, 05/12/2026): getmembers() los recorría todos (segundos
y memoria) antes de mirar nada. Ahora se corta al pasar del máximo de fondos, y cada fondo se copia por trozos."""
import io, subprocess, sys, tarfile, tempfile, time, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class EsteticasBomba(unittest.TestCase):
    def test_muchos_archivos(self):
        with tempfile.TemporaryDirectory() as d:
            f = d + "/muchos.irokai"
            with tarfile.open(f, "w:gz") as t:
                c = b"NOMBRE=Prueba\n"; i = tarfile.TarInfo("estetica.conf"); i.size = len(c); t.addfile(i, io.BytesIO(c))
                for k in range(20000):
                    i = tarfile.TarInfo(f"fondos/a{k}.png"); i.size = 0; t.addfile(i, io.BytesIO(b""))
            t0 = time.time()
            r = subprocess.run([sys.executable, str(R / "share/esteticas_compartir.py"), "importar", f, d + "/estilos", d + "/walls"],
                               capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r.returncode, 0)
            self.assertIn("demasiados archivos", r.stderr)
            self.assertLess(time.time() - t0, 3)

    def test_copia_por_trozos(self):
        self.assertIn("shutil.copyfileobj(src, out, 1 << 20)", (R / "share/esteticas_compartir.py").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
