"""Energía: con gráfica NVIDIA cada cambio de perfil la despierta (la BIOS avisa al controlador) y el escritorio da
un tirón de ~1 s. El modo juego no cambia el perfil si hay NVIDIA, nunca se pone dos veces el mismo, y el perfil
se elige a mano con «irokai energia» (Centro → Rendimiento)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
B = cli()
F = (R / "shell/modulos/centro/Filas.js").read_text(encoding="utf-8")


class EnergiaNvidia(unittest.TestCase):
    def test_no_repite_perfil(self):
        self.assertIn('[ "$(powerprofilesctl get 2>/dev/null)" = "$1" ] && return 0', B)

    def test_juego_sin_cambio_con_nvidia(self):
        self.assertIn('[ "$m" = juego ] && ! hay_nvidia && perfil_energia performance', B)
        self.assertNotIn("power-set performance", B)

    def test_hay_nvidia_no_despierta(self):
        linea = next(l for l in B.splitlines() if l.startswith("hay_nvidia()")).split("#")[0]
        self.assertNotIn("lspci", linea); self.assertNotIn("nvidia-smi", linea)

    def test_comando_y_centro(self):
        self.assertIn("energia)       cmd_energia", B)
        self.assertIn('energia)          cmd_energia "$2"', B)   # Centro row → irokai ajuste energia X
        self.assertIn('cambiar: aj("energia")', F)
        self.assertIn('"energia":"%s"', B)                        # the row shows the active profile

    def test_grafica_siempre_explica(self):
        # with the screen on the integrated GPU the switch does nothing on purpose: the row has to say so
        self.assertIn('d.gpu === "dedicada"', F)


if __name__ == "__main__":
    unittest.main()
