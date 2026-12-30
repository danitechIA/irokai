"""Centro (CentroPanel.qml) con letra grande: menú lateral más ancho y con «…»; mosaicos de una fila igual de altos y con el título arriba."""
import re, unittest
from pathlib import Path

QML = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
SELECTOR = (Path(__file__).resolve().parents[3] / "shell/modulos/fondos/Selector.qml").read_text(encoding="utf-8")
FILA = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/Fila.qml").read_text(encoding="utf-8")


class CentroEnIngles(unittest.TestCase):
    def test_nada_se_compara_con_un_titulo_traducido(self):
        # en inglés no salían «Reparar», «Comprobar otra vez» ni «Pedir ayuda»: se comparaba el título con "Diagnóstico"
        self.assertNotRegex(QML, r'salidaTitulo\s*[!=]==?')
        self.assertIn('["diagnostico", "reparar"].indexOf(S.Centro.salidaDe)', QML)

    def test_packs_de_la_bienvenida_traducidos(self):
        b = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/Bienvenida.qml").read_text(encoding="utf-8")
        self.assertIn('Idioma.t(modelData[1]) + " · " + Idioma.t(modelData[2])', b)

    def test_pedir_otra_salida_espera_a_la_primera(self):
        c = (Path(__file__).resolve().parents[3] / "shell/servicios/Centro.qml").read_text(encoding="utf-8")
        self.assertIn("if (mirar.running) { verLuego = args; return }", c)
        self.assertIn("if (lectorTienda.running) { tiendaOtraVez = true; return }", c)

    def test_se_ve_cada_cambio_de_fondo(self):
        """Centro → Movimiento: la animación elegida se ve en pequeño, con la misma pieza que dibuja el escritorio."""
        r = Path(__file__).resolve().parents[3] / "shell/modulos"
        m = (r / "centro/MuestraFondo.qml").read_text(encoding="utf-8")
        self.assertIn("Fundido {", m); self.assertIn("onFondoTransicionChanged", m); self.assertIn("raiz.efecto = ef", (r / "fondo/Fundido.qml").read_text(encoding="utf-8"))
        self.assertIn('tipo: "muestraFondo"', (r / "centro/Filas.js").read_text(encoding="utf-8")); self.assertIn('=== "muestraFondo" ? muestraFondo', (r / "centro/CentroPanel.qml").read_text(encoding="utf-8"))

    def test_javascript_que_qt_entiende(self):
        """El motor de Qt no tiene trimEnd/replaceAll…: el Diagnóstico se quedaba vacío con un TypeError (22/12/2026)."""
        for f in (Path(__file__).resolve().parents[3] / "shell").rglob("*"):
            if f.suffix in (".qml", ".js"):
                self.assertNotRegex(f.read_text(encoding="utf-8"), r"\.(trimEnd|trimStart|flatMap|flat|at|replaceAll|matchAll|fromEntries|findLast|toSorted)\(|structuredClone\(", f.name)
                # las regex con (?<! o (?<= no fallan: no encuentran nada (la red salía siempre desconectada)
                self.assertNotRegex(f.read_text(encoding="utf-8"), r"/[^/\n]*\(\?<[!=a-z][^/\n]*/|localeCompare\([^()]*,|toLocale(Date|Time)String\([\"']", f.name)

    def test_respuestas_del_shell_sin_avisos_de_idioma(self):
        d = (Path(__file__).resolve().parents[3] / "lib/irokai/10-desktop.sh").read_text(encoding="utf-8")
        self.assertEqual(re.search(r"(?m)^qs_ipc\(\).*$", d).group(0).count("LC_ALL=C.UTF-8 qs "), 2)

    def test_se_recorre_con_el_teclado(self):
        for t in ("Key_Backtab", "Key_PageUp", "Key_Home", "Key_End"):
            self.assertIn("Qt." + t, QML)


class CentroLetraGrande(unittest.TestCase):
    def test_lateral(self):
        self.assertIn("Layout.preferredWidth: Math.round(220 * Math.max(1, Math.min(1.3, Estilo.escala)))", QML)
        self.assertRegex(QML, r"Texto \{ width: Math\.min\(implicitWidth, tab\.width[^}]*elide: Text\.ElideRight; text: tab\.modelData\[2\]")

    def test_todas_las_pestanas_en_pantalla_pequena(self):
        """A 1280×720 «Tienda» quedaba tapada: el menú medía de más y nada decía que seguía."""
        import pathlib
        t = (pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/centro/CentroPanel.qml").read_text()
        minimo = int(re.search(r"altoTab: Math\.max\((\d+),", t).group(1))
        # 720 px: panel de 600, menos márgenes y «Diagnóstico» (76), sello (60+2) y 3 rótulos de 26
        self.assertLessEqual(13 * (minimo + 2), 600 - 76 - 62 - 3 * 26)
        self.assertRegex(t, r"visible: flickLateral\.contentHeight - flickLateral\.height - flickLateral\.contentY > 12")

    def test_hoy_y_tiempo_crecen_con_la_letra(self):
        """A 1,3× las tarjetas de «Hoy» se salían por la derecha y en el tiempo las horas pisaban los grados."""
        import pathlib
        h = pathlib.Path(__file__).resolve().parents[3] / "shell/modulos/hoy"
        self.assertRegex((h / "Hoy.qml").read_text(), r"\n    ancho: Math\.round\(.*\* Math\.max\(1, Estilo\.escala\)\)")
        self.assertRegex((h / "Clima.qml").read_text(), r"\n    ancho: Math\.round\(.*\* amplio\); alto: Math\.round\(.*\* amplio\)")

    def test_mosaicos_igual_de_altos(self):
        self.assertIn('Layout.fillHeight: datos.tipo === "mosaico"; Layout.alignment: Qt.AlignTop', QML)
        col = re.search(r"id: colMo[\s\S]*?\n                        \}", QML).group(0)
        # el hueco que sobra, al final (si va antes del título, los títulos de una fila quedan a distinta altura)
        self.assertRegex(col, r"Item \{ Layout\.fillHeight: true \}\s*\}$")


    def test_opciones_debajo_si_no_caben(self):
        # «Qué pantallas usar» con 4 pastillas y letra grande se quedaba en «Qué pant…»
        # (04/12/2026: cada control en un Loader que solo se activa para su tipo de fila)
        self.assertIn("opsFila.item.implicitWidth > width - 24 - 36 - hueco * (f.clave ? 3 : 2) - (f.clave ? 30 : 0) - Math.min(titulo.implicitWidth, 260", FILA)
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
        self.assertIn('Boton { anchors.fill: parent; readonly property bool hace: !Ajustes.esDeFabrica(raiz.f.clave)', FILA)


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


class NombreLibre(unittest.TestCase):
    """Guardar «trabajo» teniendo ya un «trabajo» lo machacaba, y duplicar dos veces el mismo daba error (22/12/2026)."""
    def test_no_pisa(self):
        import json, re, subprocess
        f = (Path(__file__).resolve().parents[3] / "shell/modulos/centro/Filas.js").read_text()
        js = re.search(r"^function nombreLibre.*$", f, re.M).group(0) + \
            ';console.log(JSON.stringify([nombreLibre("Trabajo", ["trabajo", "trabajo 2"]), nombreLibre("a", []), nombreLibre("x".repeat(31), ["x".repeat(31)]).length, nombreLibre("n copia", ["n copia"])]))'
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), ["Trabajo 3", "a", 30, "n copia 2"])


class EscribirParaBuscar(unittest.TestCase):
    def test_ctrl_letra_no_ensucia_la_busqueda(self):
        """Ctrl+F metía un carácter de control invisible en el buscador del Centro y ya no encontraba nada."""
        import pathlib
        m = pathlib.Path(__file__).resolve().parents[3] / "shell/modulos"
        for f in m.rglob("*.qml"):
            self.assertNotIn(r"/\S/.test(k.text)", f.read_text(encoding="utf-8"), f.name)
        self.assertIn("Qt.Key_F && (k.modifiers & Qt.ControlModifier)", (m / "centro/CentroPanel.qml").read_text(encoding="utf-8"))


class PantallaPequena(unittest.TestCase):
    """Visto en una máquina virtual de Debian a escala 2: el atajo se salía de su pastilla en las tarjetas estrechas de Inicio."""
    def test_atajo_que_no_cabe_se_esconde(self):
        self.assertIn("mo.f.atajo.length * tecla.font.pixelSize * 0.6 * 0.8 <= mo.width - 76", QML)

    def test_nivel_de_efectos_traducido(self):
        import json
        en = json.loads((Path(__file__).resolve().parents[3] / "share/idiomas/en.json").read_text(encoding="utf-8"))
        self.assertIn('Idioma.t(S.Centro.d.nivel || "auto")', QML)
        for n in ("alto", "equilibrado", "ligero"): self.assertIn(n, en)


class PruebaDeRaton(unittest.TestCase):
    def test_ve_todas_las_carpetas_del_escritorio(self):
        """A la prueba de ratón le faltaba el enlace a shell/compositor (nuevo en la 3.1) y no arrancaba."""
        r = Path(__file__).resolve().parents[3]
        usadas = {d.name for d in (r / "shell").iterdir() if d.is_dir() and any(d.rglob("*.qml"))}
        self.assertEqual({d for d in usadas if not (r / "dev/ci/raton" / d).exists()}, set())


if __name__ == "__main__":
    unittest.main()
