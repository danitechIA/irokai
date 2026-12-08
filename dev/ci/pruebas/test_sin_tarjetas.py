"""Irokai 3 no usa las «tarjetas» del selector de Noctalia (~160 MB en ~/.cache/irokai/tarjetas): ya no se generan en cada
sincronización y la migración las borra. Los colores del filtro (colores_fondos.py) sí se siguen calculando."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class SinTarjetas(unittest.TestCase):
    def test(self):
        b = (R / "bin/irokai").read_text(encoding="utf-8")
        self.assertNotIn("for x in tarjetas colores_fondos", b)
        self.assertIn('python3 "$SHARE/colores_fondos.py" "$l"', b)
        self.assertIn('rm -rf "${CACHE:?}/tarjetas"', b)
        import subprocess
        usos = subprocess.run(["grep", "-rln", "irokai/tarjetas", str(R / "shell"), "--exclude=emoji.json"], capture_output=True, text=True).stdout
        self.assertEqual(usos.strip(), "", "el escritorio volvió a leer las tarjetas: entonces no se pueden borrar")


if __name__ == "__main__":
    unittest.main()
