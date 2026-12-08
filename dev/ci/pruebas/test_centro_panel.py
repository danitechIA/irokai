"""Centro (CentroPanel.qml) con letra grande: menú lateral más ancho y con «…»; mosaicos de una fila igual de altos y con el título arriba."""
import re, unittest
from pathlib import Path

QML = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
SELECTOR = (Path(__file__).resolve().parents[3] / "shell/modulos/fondos/Selector.qml").read_text(encoding="utf-8")
FILA = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/Fila.qml").read_text(encoding="utf-8")


class CentroLetraGrande(unittest.TestCase):
    def test_lateral(self):
        self.assertIn("Layout.preferredWidth: Math.round(220 * Math.max(1, Math.min(1.3, Estilo.escala)))", QML)
        self.assertRegex(QML, r"Texto \{ width: Math\.min\(implicitWidth, tab\.width[^}]*elide: Text\.ElideRight; text: tab\.modelData\[2\]")

    def test_mosaicos_igual_de_altos(self):
        self.assertIn('Layout.fillHeight: datos.tipo === "mosaico"; Layout.alignment: Qt.AlignTop', QML)
        col = re.search(r"id: colMo[\s\S]*?\n                        \}", QML).group(0)
        # el hueco que sobra, al final (si va antes del título, los títulos de una fila quedan a distinta altura)
        self.assertRegex(col, r"Item \{ Layout\.fillHeight: true \}\s*\}$")


    def test_opciones_debajo_si_no_caben(self):
        # «Qué pantallas usar» con 4 pastillas y letra grande se quedaba en «Qué pant…»
        # (04/12/2026: cada control en un Loader que solo se activa para su tipo de fila)
        self.assertIn("opsFila.item.implicitWidth > width - 24 - 36 - 36 - Math.min(titulo.implicitWidth, 260)", FILA)
        self.assertIn('Loader { id: opsFila; active: raiz.f.tipo === "opciones"; visible: active && !raiz.opsAbajo', FILA)
        self.assertIn("Loader { id: opsDebajo; active: raiz.opsAbajo", FILA)
        self.assertIn("implicitHeight: altoArriba + (opsAbajo && opsDebajo.item ? opsDebajo.item.implicitHeight + 10 : 0)", FILA)

    def test_solo_el_control_de_su_tipo(self):
        for t in ("interruptor", "numero", "boton", "botones", "texto"):
            self.assertIn(f'Loader {{ active: raiz.f.tipo === "{t}"; visible: active', FILA)
        self.assertNotIn('visible: raiz.f.tipo ===', FILA)          # ya no se crean todos y se esconden

    def test_el_control_no_se_mueve_al_volver_a_fabrica(self):
        # el hueco del «↺» se guarda siempre: el interruptor no salta bajo el ratón al volver al valor de fábrica
        self.assertIn("Item { visible: !!raiz.f.clave; implicitWidth: 30; implicitHeight: 30", FILA)
        self.assertIn('Boton { anchors.fill: parent; visible: !Ajustes.esDeFabrica(raiz.f.clave); icono: "󰑐"', FILA)


    def test_categorias_de_fondos_centradas(self):
        # dentro de un Flickable el «parent» mide lo mismo que la fila: «chips.width < parent.width» nunca centraba
        self.assertNotIn("chips.width < parent.width", SELECTOR)
        self.assertIn("x: Math.max(0, (flickChips.width - width) / 2)", SELECTOR)


    def test_seccion_respeta_los_atajos(self):
        import shutil, subprocess
        if not shutil.which("node"): self.skipTest("sin node")
        seccion = (Path(__file__).resolve().parents[3] / "shell/componentes/Seccion.qml").read_text(encoding="utf-8")
        expr = re.search(r"text: (Estilo\.mayus\(raiz\.titulo\.toLowerCase\(\)\)[^;]*);", seccion).group(1)
        js = ("const Estilo = { mayus: s => s ? s.charAt(0).toUpperCase() + s.slice(1) : '' };"
              "const raiz = { titulo: 'CAMBIAR DE APP (SUPER+TAB)' };" f"console.log({expr})")
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=30)
        self.assertEqual(r.stdout.strip(), "Cambiar de app (Super+Tab)", r.stderr)


if __name__ == "__main__":
    unittest.main()
