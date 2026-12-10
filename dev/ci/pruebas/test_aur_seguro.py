"""AUR is only used through share/aur_seguro.sh (fixed list + known maintainer)."""
import re, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


class AurSeguro(unittest.TestCase):
    def test_todo_paru_S_pasa_por_la_lista(self):
        for f in ("install.sh", "bin/irokai"):
            for n, linea in enumerate((RAIZ / f).read_text().splitlines(), 1):
                if re.search(r"paru -S\b", linea) and not re.search(r"(aviso|die) \"", linea) and "aur_seguro" not in linea and '"${aur[@]}"' not in linea:
                    self.fail(f"{f}:{n} instala de AUR sin comprobar: {linea.strip()}")

    def test_desconocido_no_se_aprueba(self):
        r = subprocess.run([RAIZ / "share/aur_seguro.sh", "paquete-que-no-existe-xyz"], capture_output=True, text=True)
        self.assertEqual(r.stdout.strip(), "")


if __name__ == "__main__":
    unittest.main()
