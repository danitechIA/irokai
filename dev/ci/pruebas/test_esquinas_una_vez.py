"""Auditoría 07/12/2026 (ratón de verdad): en las esquinas activas de arriba el panel se abría y se cerraba solo; al
abrirse, la esquina recibía otro «entrar» y lo volvía a alternar. Una llegada a la esquina dispara una sola vez."""
import re, unittest
from pathlib import Path

S = (Path(__file__).resolve().parents[3] / "shell/modulos/esquinas/Esquinas.qml").read_text()


class EsquinasUnaVez(unittest.TestCase):
    def test(self):
        self.assertRegex(S, r"onTriggered: \{ if \(Date\.now\(\) - parent\.ultima < \d+\) return; parent\.ultima = Date\.now\(\); raiz\.hacer\(esquina\.accion\) \}")


if __name__ == "__main__":
    unittest.main()
