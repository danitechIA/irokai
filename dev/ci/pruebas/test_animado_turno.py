"""Fondo animado: varias pulsaciones seguidas (Super+Alt+W) dejaban varios mpvpaper a la vez (cada una arrancaba el suyo
tras la espera de la transición). Ahora solo arranca el último pedido y antes para el que hubiera."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import unittest
from pathlib import Path

B = cli()


class AnimadoTurno(unittest.TestCase):
    def test(self):
        self.assertIn('local turno="$$.$RANDOM"; echo "$turno" > "$STATE/.animado-turno"', B)
        i = B.index('echo "$turno" > "$STATE/.animado-turno"')
        tras = B[i:i + 600]
        self.assertIn('[ "$(cat "$STATE/.animado-turno" 2>/dev/null)" = "$turno" ]', tras)
        self.assertLess(tras.index("parar_mpvpaper"), tras.index("setsid -f"))

    def test_modo_normal_revisa_si_esta_tapado(self):
        # al volver del modo juego/ahorro el vídeo se reanudaba aunque hubiera ventanas encima (gráfica para nada)
        self.assertIn("pkill -CONT -x mpvpaper 2>/dev/null; hyprctl eval 'IROKAI_REVISAR_WIDGETS()'", B)


if __name__ == "__main__":
    unittest.main()
