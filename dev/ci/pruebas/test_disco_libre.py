"""El panel y el monitor decían «9 GB libres» y el widget «7 GB»: total − usado cuenta también lo que ext4 reserva para el sistema (5 %).
Todos enseñan lo que se puede usar de verdad (la columna «avail» de df)."""
import subprocess, unittest
from pathlib import Path
R = Path(__file__).resolve().parents[3] / "shell"

class DiscoLibre(unittest.TestCase):
    def test_nadie_resta(self):
        for f in R.rglob("*.qml"):
            self.assertNotIn("discoTotal - Sistema.discoUsado", f.read_text(encoding="utf-8"), f.name)

    def test_el_servicio_lee_lo_disponible(self):
        s = (R / "servicios/Sistema.qml").read_text(encoding="utf-8")
        self.assertIn('"--output=used,size,avail"', s); self.assertIn("raiz.discoLibre = c[2]", s)
        n = subprocess.run(["df", "-B1", "--output=used,size,avail", "/"], capture_output=True, text=True).stdout.strip().split("\n")[-1].split()
        self.assertEqual(3, len(n))

if __name__ == "__main__": unittest.main()
