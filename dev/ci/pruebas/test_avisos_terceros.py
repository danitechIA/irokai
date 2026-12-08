"""Auditoría legal 08/12/2026: lo de terceros que va dentro del producto tiene que ir con su aviso de licencia (MIT y
Unicode lo exigen). share/AVISOS-TERCEROS.txt va en el paquete y nombra cada pieza."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
A = (R / "share/AVISOS-TERCEROS.txt").read_text()


class AvisosTerceros(unittest.TestCase):
    def test_contenido(self):
        for t in ("Noctalia Authors", "Permission is hereby granted", "UNICODE LICENSE V3", "MET Norway", "GeoNames", "CC BY 4.0", "iso-codes"):
            self.assertIn(t, A)

    @unittest.skipUnless((R / "empaquetar.sh").exists(), "el empaquetador solo está en el repo del autor")
    def test_va_en_el_paquete(self):
        fuera = re.search(r"grep -vE '([^']*)'", (R / "empaquetar.sh").read_text()).group(1)
        self.assertIsNone(re.match(fuera, "share/AVISOS-TERCEROS.txt"))

    def test_lo_que_dice_basado_en_esta_avisado(self):
        # un archivo del producto que diga que se basa en otro proyecto tiene que apuntar a los avisos
        for p in list((R / "share").rglob("*")) + list((R / "shell").rglob("*")):
            if p.is_file() and p.suffix in (".lua", ".qml", ".js", ".py", ".sh", ".conf"):
                for l in p.read_text(errors="ignore").splitlines()[:5]:
                    if re.search(r"basad[ao] en la? (de|plantilla de) \w+ \((MIT|GPL|Apache)", l):
                        self.assertIn("AVISOS-TERCEROS", l, str(p))


if __name__ == "__main__":
    unittest.main()
