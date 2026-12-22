"""Paneles sin ratón (22/12/2026): Tab no hacía nada en el Centro ni en los ajustes rápidos y no se podía tocar ningún ajuste."""
import re, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
leer = lambda f: (S / f).read_text(encoding="utf-8")


class FocoTeclado(unittest.TestCase):
    def test_la_base_reparte_las_teclas(self):
        p = leer("componentes/Panel.qml")
        for t in "Tab Backtab Up Down Left Right Return Enter Space".split():
            self.assertRegex(p, rf"Keys\.on{t}Pressed: \(k\) => k\.accepted = .*foco\.tecla\(k\)")
        self.assertIn("Foco { id: foco; caja: parent }", p)       # caja: caja se enlazaría a sí misma
        self.assertIn("Foco 1.0 Foco.qml", leer("componentes/qmldir"))

    def test_los_que_usan_tab_no_lo_pierden(self):
        """Un panel que ya hace algo con Tab tiene que apagar el de la base, que va antes."""
        for f in (S / "modulos").rglob("*.qml"):
            t = f.read_text(encoding="utf-8")
            if re.search(r"(?m)^Panel \{", t) and re.search(r"Key_Tab|onTabPressed", t) and f.name != "CentroPanel.qml":
                with self.subTest(f.name): self.assertIn("conFoco: false", t)

    def test_pulsar_sin_raton(self):
        """Foco pulsa las zonas con clicked(null): en un panel, quien mire m.button debe contar con que no haya ratón."""
        for f in (S / "modulos").rglob("*.qml"):
            t = f.read_text(encoding="utf-8")
            if re.search(r"(?m)^Panel \{", t) and "conFoco: false" not in t:
                with self.subTest(f.name): self.assertNotRegex(t, r"onClicked: \((\w)\) => \1\.button")

    def test_botones_que_solo_salen_con_el_raton(self):
        """Con el teclado también tienen que verse: si no, «Olvidar» o cerrar un proceso eran imposibles sin ratón."""
        f = leer("componentes/Foco.qml")
        self.assertIn("Paneles.conTeclado = true", f); self.assertIn("if (actual) Paneles.conTeclado = false", f)
        for a in ("componentes/FilaLista.qml", "componentes/ListaTareas.qml", "modulos/sistema/Monitor.qml", "modulos/notificaciones/Aviso.qml"):
            self.assertIn("|| Paneles.conTeclado", leer(a), a)

    def test_menus_de_clic_derecho(self):
        for f in ("modulos/dock/Dock.qml", "modulos/fondo/Escritorio.qml"):
            t = leer(f)
            self.assertIn("Foco { id: focoMenu; caja: lista; menu: true }", t); self.assertIn("Keys.onEscapePressed: Paneles.cerrarMenu()", t)
            self.assertIn("brote.brotar(); lista.forceActiveFocus()", t)      # crece desde donde se pulsó, y con el teclado puesto

    def test_deslizador_avanza_al_menos_un_paso(self):
        self.assertIn("raiz.valor + s * raiz.paso", leer("componentes/Deslizador.qml"))
        self.assertIn("Math.max(0.05, (raiz.f.paso || 1) / (raiz.f.max - raiz.f.min))", leer("modulos/centro/Fila.qml"))


if __name__ == "__main__":
    unittest.main()
