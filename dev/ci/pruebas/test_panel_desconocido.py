"""«panel abrir loquesea» (auditoría de robustez, 05/12/2026): dejaba Paneles.abierto con un panel fantasma; nada en pantalla,
pero los avisos se callaban y el fondo vivo se paraba. Ahora cada Cargador se apunta y abrir rechaza lo que no existe."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import CLI_FILES  # noqa: E402
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
PANELES = (S / "nucleo/Paneles.qml").read_text(encoding="utf-8")


class PanelDesconocido(unittest.TestCase):
    def test_cargador_se_apunta(self):
        self.assertIn("Component.onCompleted: Paneles.conocer(nombre)", (S / "componentes/Cargador.qml").read_text(encoding="utf-8"))

    def test_abrir_comprueba(self):
        self.assertIn('if (!existe(n)) { console.warn("panel desconocido:", n); return false }', PANELES)
        self.assertIn('"error: no existe el panel "', PANELES)

    def test_todo_lo_que_se_abre_existe(self):
        # cada Paneles.abrir/alternar("x") del shell tiene su Cargador { nombre: "x" }
        shell = (S / "shell.qml").read_text(encoding="utf-8")
        nombres = set(re.findall(r'Cargador \{ nombre: "([a-z]+)"', shell))
        for f in S.rglob("*.qml"):
            for n in re.findall(r'Paneles\.(?:abrir|alternar)\("([a-z]+)"', f.read_text(encoding="utf-8")):
                self.assertIn(n, nombres, f"{f.name}: {n}")

    def test_atajos_y_cli_abren_paneles_que_existen(self):
        shell = (S / "shell.qml").read_text(encoding="utf-8")
        nombres = set(re.findall(r'Cargador \{ nombre: "([a-z]+)"', shell))
        R = S.parent
        for f in [R / "config/hypr/irokai-atajos.lua", *CLI_FILES]:
            for n in re.findall(r"(?:panel (?:abrir|alternar)|shell_panel_(?:open|toggle)) ([a-z]+)", f.read_text(encoding="utf-8")):
                self.assertIn(n, nombres, f"{f.name}: {n}")


if __name__ == "__main__":
    unittest.main()
