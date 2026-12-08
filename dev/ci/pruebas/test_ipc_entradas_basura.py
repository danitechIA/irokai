"""Entradas basura por IPC (auditoría de robustez, 05/12/2026):
 · «pantalla filtro zzz» y «tiempo ciudad <5.000 letras>» se guardaban sin pasar por el esquema;
 · «pantalla brillo abc» ponía el brillo a NaN;
 · «temporizador poner 1e400» creaba uno que acababa en «Infinity» (hora «Invalid Date»)."""
import unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell/servicios"
leer = lambda f: (S / f).read_text(encoding="utf-8")


class IpcEntradasBasura(unittest.TestCase):
    def test_filtro_por_esquema(self):
        p = leer("Pantalla.qml")
        self.assertIn('if (!Ajustes.fijar("filtro", f)) return "error: filtro no válido"', p)
        self.assertNotIn("Ajustes.a.filtro = f", p)

    def test_brillo_finito(self):
        self.assertIn("if (!isFinite(v)) return", leer("Pantalla.qml"))

    def test_ciudad_con_tope(self):
        t = leer("Tiempo.qml")
        self.assertIn('if (c.length > 80) return "error: nombre de ciudad demasiado largo"', t)
        self.assertIn('Ajustes.fijar("ciudad"', t)
        self.assertNotIn("Ajustes.a.ciudad = c", t)

    def test_temporizador_acotado(self):
        self.assertIn("if (s > 0 && s <= 2592000)", leer("Temporizadores.qml"))


if __name__ == "__main__":
    unittest.main()
