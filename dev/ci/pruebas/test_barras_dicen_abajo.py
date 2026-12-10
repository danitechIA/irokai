import unittest, pathlib, re
B = pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/barra"

class BarrasDicenAbajo(unittest.TestCase):
    # Panel.qml mira «b.abajo» de cada barra para dejar su hueco: una barra sin ella hacía que los paneles la tapasen
    # (pasó con la barra de tareas del perfil «Tareas», 06/12/2026)
    def test_todas(self):
        for f in sorted(B.glob("Barra*.qml")):
            t = f.read_text()
            if ("PanelWindow {" not in t and "BarraBase {" not in t) or f.name == "BarraBase.qml":
                continue
            with self.subTest(barra=f.name):
                self.assertRegex(t, r"readonly property bool abajo:")

if __name__ == "__main__":
    unittest.main()
