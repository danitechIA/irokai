"""Menú del dock (clic derecho): sus ventanas para ir a una, las acciones de la propia app (sin repetir «Nueva ventana»)
y «Cerrar» que de verdad cierra (S.Hypr)."""
import re, unittest
from pathlib import Path

DOCK = (Path(__file__).resolve().parents[3] / "shell/modulos/dock/Dock.qml").read_text(encoding="utf-8")


class MenuDock(unittest.TestCase):
    def test_ventanas_y_acciones(self):
        self.assertIn("menu.entrada.ventanas.length > 1 ? menu.entrada.ventanas.slice(0, 8)", DOCK)
        self.assertIn("S.Hypr.enfocar(modelData.address)", DOCK)
        self.assertIn("for (const x of d.actions)", DOCK)             # (la lista de Qt: sin slice)
        self.assertIn("!/^(nueva ventana|new window)$/i.test(x.name.trim())", DOCK)
        self.assertIn("modelData.execute()", DOCK)

    def test_cerrar(self):
        self.assertIn("S.Hypr.cerrar(v.address)", DOCK)
        self.assertIn('"Cerrar todas" : "Cerrar"', DOCK)


if __name__ == "__main__":
    unittest.main()
