"""Centro: si al acabar un cambio ya había una lectura del estado en marcha (empezada antes del cambio), se vuelve a leer
al terminar (antes se saltaba y la fila enseñaba el valor anterior: «Qué pantallas usar» iba un paso por detrás); y el
estado lleva el canal de actualizaciones (la fila «Canal» decía siempre «Estable»)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class CentroRelee(unittest.TestCase):
    def test(self):
        c = (R / "shell/servicios/Centro.qml").read_text(encoding="utf-8")
        self.assertIn("if (lector.running) { releerOtraVez = true; return }", c)
        self.assertIn("onExited: if (raiz.releerOtraVez) { raiz.releerOtraVez = false;", c)
        self.assertIn('printf \'"canal":"%s",\' "$(canal_efectivo', cli())


if __name__ == "__main__":
    unittest.main()
