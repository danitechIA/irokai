"""Lo escrito o cambiado justo antes de cerrar el escritorio se perdía: cada cosa espera un momento antes de guardarse (22/12/2026)."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class AlCerrar(unittest.TestCase):
    def test_quien_espera_escucha(self):
        """Todo temporizador que guarda en un archivo atiende a Ajustes.aSalvo (y ve Ajustes)."""
        n = 0
        for f in (R / "shell").rglob("*.qml"):
            t = f.read_text()
            if not re.search(r"Timer \{ id: guardar\b", t): continue
            n += 1
            self.assertIn("onASalvo", t, f.name); self.assertIn("/nucleo\"", t, f.name); self.assertIn("blockWrites = true", t, f.name)
        self.assertGreaterEqual(n, 5)

    def test_quien_cierra_avisa(self):
        for f, cierre in (("lib/irokai/91-updates.sh", 'pkill -f "^qs -c irokai"'), ("dev/cambiar-version.sh", "pkill -f '^qs -c irokai'")):
            t = (R / f).read_text(); self.assertLess(t.index("ajuste guardarTodo"), t.index(cierre), f)
        s = (R / "shell/servicios/Sesion.qml").read_text()
        for orden in ("apagar", "reiniciar", "salir"): self.assertIn(f"function {orden}() {{ Ajustes.guardarTodo()", s)

    def test_toda_la_nota_se_pulsa(self):
        """Pulsar por debajo de la primera línea de una nota vacía no hacía nada."""
        self.assertIn("height: Math.max(implicitHeight, hoja.height)", (R / "shell/modulos/widgets/NotasW.qml").read_text())


if __name__ == "__main__":
    unittest.main()
