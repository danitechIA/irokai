"""Archivos que importan los servicios como «S»: cada servicio se usa con «S.» (el «Cerrar» del dock llamaba a Hypr.cerrar
sin prefijo, que ahí no existe, y no hacía nada)."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class Prefijo(unittest.TestCase):
    def test_sin_servicios_sueltos(self):
        sing = [l.split()[1] for l in (R / "servicios/qmldir").read_text().splitlines() if l.startswith("singleton")]
        malos = []
        for f in R.rglob("*.qml"):
            s = re.sub(r"(?<!:)//[^\n]*", "", f.read_text(encoding="utf-8"))      # sin comentarios: nombran archivos («Uso.qml»)
            if not re.search(r'import "[./]*servicios" as S\b', s) or re.search(r'import "[./]*servicios"\s*$', s, re.M):
                continue
            for n in sing:
                if n in ("Ajustes",): continue
                for m in re.finditer(r"(?<![\w.])%s\.\w" % n, s):
                    malos.append(f"{f.relative_to(R)}:{s[:m.start()].count(chr(10)) + 1} {n}")
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
