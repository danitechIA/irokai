"""Menú del dock (clic derecho): sus ventanas para ir a una, las acciones de la propia app (sin repetir «Nueva ventana»)
y «Cerrar» que de verdad cierra (S.Hypr)."""
import re, unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

DOCK = leer_qml(Path(__file__).resolve().parents[3] / "shell/modulos/dock/Dock.qml")


class MenuDock(unittest.TestCase):
    def test_ventanas_y_acciones(self):
        self.assertIn("menu.entrada.ventanas.length > 1 ? menu.entrada.ventanas.slice(0, 8)", DOCK)
        self.assertIn("S.Hypr.enfocar(modelData.address)", DOCK)
        self.assertIn("for (const x of d.actions)", DOCK)             # (la lista de Qt: sin slice)
        self.assertIn("!/^(nueva ventana|new window)$/i.test(x.name.trim())", DOCK)
        self.assertIn("S.Apps.lanzar(modelData, menu.ficha)", DOCK)   # (never execute(): test_abrir_apps.py)

    def test_cerrar(self):
        self.assertIn("S.Hypr.cerrar(v.address)", DOCK)
        self.assertIn('"Cerrar todas" : "Cerrar"', DOCK)



class CerrarElMenu(unittest.TestCase):
    """Pulsar el fondo o la barra no lo cerraba: también son de Irokai y el compositor no lo cuenta como «fuera» (2026-12-22)."""
    SH = Path(__file__).resolve().parents[3] / "shell"

    def test_un_solo_menu_y_todos_lo_cierran(self):
        p = (self.SH / "nucleo/Paneles.qml").read_text()
        self.assertIn("if (menu !== m) cerrarMenu()", p)
        self.assertIn('onAbiertoChanged: if (abierto !== "") cerrarMenu()', p)
        for f in ("barra/Barra.qml", "barra/BarraBase.qml", "widgets/Widgets.qml"):
            self.assertIn("PointHandler { onActiveChanged: if (active) Paneles.cerrarMenu() }", (self.SH / "modulos" / f).read_text(), f)
        e = (self.SH / "modulos/fondo/Escritorio.qml").read_text()
        self.assertIn("onPressed: Paneles.cerrarMenu()", e)
        for t in (e, (self.SH / "modulos/dock/Dock.qml").read_text()):
            self.assertIn("Paneles.abrirMenu(menu)", t)
            self.assertIn("grabFocus: true", t)
            self.assertIn("b.implicitWidth : 0", t)      # tan ancho como su texto más largo

    def test_los_textos_empiezan_alineados(self):
        b = (self.SH / "componentes/Boton.qml").read_text()
        self.assertIn("id: glifo; width: raiz.anchoGlifo", b)
        self.assertEqual(b.count("glifo.implicitWidth"), 2)      # solo en anchoGlifo: el ancho del botón cuenta lo mismo que se dibuja


if __name__ == "__main__":
    unittest.main()
