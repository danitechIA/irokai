"""Regresión (auditoría de menús 07/12/2026): los ajustes de «Barra y dock» solo los leía la barra de piezas. En las 11
formas con diseño propio y en las laterales, «Formato de la hora», «Segundos», «Fecha», «Tamaño del texto» y «Ocultar la
barra» no hacían nada, y las filas de PIEZAS (sello, app activa, %…) salían en el Centro sin efecto.
Ahora: hora y fecha salen de Reloj (hora/horas/minutos/fechaBarra), el texto escala con barraTexto, todas llevan
Ocultar.qml, y el Centro solo enseña las piezas con la barra de piezas (Esquema.barraConPiezas)."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
BARRAS = sorted(p for p in (R / "modulos/barra").glob("Barra?*.qml"))


class BarraAjustesTodas(unittest.TestCase):
    def test_hora_y_fecha_comunes(self):
        rel = (R / "servicios/Reloj.qml").read_text()
        for f in ("function hora(): string", "function horas(): string", "function fechaBarra(propio: string, mayus: bool): string",
                  "Ajustes.a.reloj24", "Ajustes.a.barraSegundos", 'Ajustes.a.barraFecha'):
            self.assertIn(f, rel)
        for b in BARRAS:
            t = b.read_text()
            self.assertNotRegex(t, r'toString\(Reloj\.fecha|formatDateTime\(Reloj\.fecha', b.name)
            self.assertNotIn('"HH:mm"', t, b.name)

    def test_formas_sin_fecha_propia(self):
        # Colores y Mono no traen fecha: sale si eliges un formato (fechaBarra("") devuelve "" con la de fábrica)
        self.assertIn('if (!fmt) return ""', (R / "servicios/Reloj.qml").read_text())
        for b in ("BarraColores.qml", "BarraMono.qml"):
            self.assertIn('Reloj.fechaBarra("")', (R / "modulos/barra" / b).read_text())

    def test_muelle_solo_donde_hay(self):
        # el muelle de los escritorios es de Escritorios.qml (barra de piezas) y de la lateral; con otras formas no hacía nada
        e = (R / "nucleo/Esquema.js").read_text()
        self.assertIn('{ k: "escritoriosMuelle", mostrarSi: (a) => barraConPiezas(a) || barraLateral(a)', e)

    def test_opacidad_con_recorrido(self):
        # Colores iba encerrada entre 30 y 40 % y Cápsula no bajaba del 80 %: el deslizador casi no hacía nada
        c = (R / "modulos/barra/BarraColores.qml").read_text()
        self.assertNotIn("Math.max(0.3, Math.min(0.6", c)
        self.assertIn("Qt.rgba(0, 0, 0, ventana.opacidadTira)", c)
        self.assertNotIn("Math.max(0.8, ventana.aj.barraOpacidad)", (R / "modulos/barra/BarraCapsula.qml").read_text())

    def test_ocultar_vuelve(self):
        # el detector de «pasar por encima» va encima de todo (si no, la barra escondida no volvía)
        t = (R / "modulos/barra/Ocultar.qml").read_text()
        self.assertIn("z: 999", t); self.assertIn("blocking: false", t)

    def test_sin_fecha_oculta(self):
        for b in BARRAS:
            t = b.read_text()
            if "Reloj.fechaBarra(" in t and ".filter(x => x)" not in t and "Reloj.hora() + " not in t:
                self.assertIn('visible: Ajustes.a.barraFecha !== ""', t, b.name)

    def test_tamano_texto(self):
        for b in BARRAS:
            if b.name == "BarraLateral.qml": continue      # (va por el alto de la barra)
            self.assertNotRegex(b.read_text(), r"font\.pixelSize: \d+[;\s}]", b.name)

    def test_ocultar(self):
        self.assertIn("readonly property bool escondida: Ajustes.a.barraAutoOcultar", (R / "modulos/barra/Ocultar.qml").read_text())
        base = (R / "modulos/barra/BarraBase.qml").read_text()
        # the window, auto-hide and margins live once in BarraBase.qml; every shape builds on it
        self.assertIn("Ocultar { id: oculto; ventana: base }", base)
        self.assertIn("margins { top: oculto.mArriba; bottom: oculto.mAbajo; left: oculto.mIzq; right: oculto.mDer }", base)
        for b in BARRAS:
            if b.name in ("BarraBase.qml",): continue
            t = b.read_text()
            if b.name != "Barra.qml":
                self.assertRegex(t, r"(?m)^BarraBase \{", b.name)
                t += base.replace("oculto", "ocultar").replace("ventana: base", "ventana: ventana")
            else:
                self.assertIn("Ocultar { id: ocultar; ventana: ventana }", t, b.name)
            self.assertIn("Ajustes.a.barraAutoOcultar ? 0 :", t, b.name)
            self.assertIn("margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }", t, b.name)
            m = re.search(r"^    mask: (.*)$", t, re.M)
            if m: self.assertIn("ocultar.escondida ? ocultar.franja", m.group(1), b.name)

    def test_piezas_solo_donde_valen(self):
        esq = (R / "nucleo/Esquema.js").read_text()
        propias = re.search(r"const CARAS_PROPIAS = \[(.*?)\]", esq).group(1)
        shell = (R / "shell.qml").read_text()
        en_shell = re.findall(r'barraCara === "(\w+)"', shell)
        self.assertEqual(sorted(re.findall(r'"(\w+)"', propias)), sorted(en_shell))
        for k in ("barraLogo", "barraApp", "barraEscritorios", "barraVolumenPct", "barraBateriaPct", "barraOrden", "barra2Activa"):
            self.assertRegex(esq, r'k: "' + k + r'", mostrarSi: \(a\) => barraConPiezas\(a\)', k)
        self.assertRegex(esq, r'k: "barraFlotante", mostrarSi: \(a\) => a.barraCara === "auto"')
        filas = (R / "modulos/centro/Filas.js").read_text()
        self.assertIn("if (Esq.barraConPiezas(A.a)) {", filas)
        self.assertIn('"Usar la barra de piezas"', filas)


if __name__ == "__main__":
    unittest.main()
