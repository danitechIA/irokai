"""Super+Tab to a window on another workspace bounced right-left-right (2026-12-11): it focused at once, the closing
switcher handed focus back, and a blind retry 150 ms later focused again. Now: wait for the panel, focus once, retry
only if focus didn't land there."""
import re, unittest, pathlib
SH = pathlib.Path(__file__).resolve().parents[3] / "shell"


class SinRebote(unittest.TestCase):
    def test_cambiador_y_vista_esperan_al_panel(self):
        self.assertIn("Hypr.enfocarTrasPanel(e.ventana.address)", (SH / "servicios/Ventanas.qml").read_text())
        self.assertIn("Hypr.enfocarTrasPanel(v.address)", (SH / "modulos/vista/Vista.qml").read_text())

    def test_solo_repite_si_no_llego(self):
        h = (SH / "servicios/Hypr.qml").read_text()
        t = h[h.index("id: trasPanel"):]
        self.assertRegex(t[:700], r"L\.dir\(a\.address\) === L\.dir\(dir\)[^\n]*\n[^\n]*a\.workspace\.id === Hyprland\.focusedWorkspace\.id\) return")


if __name__ == "__main__":
    unittest.main()
