"""Barras y tarjetas se leen sobre cualquier fondo, y las fotos y carátulas no se oscurecen con el texto."""
import json, pathlib, re, subprocess, unittest
R = pathlib.Path(__file__).resolve().parents[3]
W = R / "shell/modulos/widgets"


class Velo(unittest.TestCase):
    def velo(self, casos):
        """Runs the real function from Fondo.qml: casos = [opacidad, claridad, gris del fondo de la paleta, paleta clara]."""
        q = (R / "shell/servicios/Fondo.qml").read_text()
        f = re.search(r"    function velo\(op, borde\) \{.*?\n    \}", q, re.S).group(0)
        c = "const cuartos = (() => {" + re.search(r"readonly property var cuartos: \{(.*?\n    \})", q, re.S).group(1) + ")();"
        js = ("const r = []; for (const [op, claridad, g, claro] of %s) { const lado = 2, grises = [claridad, claridad, claridad, claridad], Paleta = { claro, fondo: { r: g, g: g, b: g } };"
              " %s %s; r.push(velo(op, 'arriba')) } console.log(JSON.stringify(r))") % (json.dumps(casos), c, f)
        return json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)

    def test_mezcla_legible(self):
        casos = [[o, c / 10, g, claro] for o in (0, .2, .5, 1) for c in range(11) for g, claro in ((.08, False), (.94, True))]
        for (o, c, g, claro), a in zip(casos, self.velo(casos)):
            mezcla = a * g + (1 - a) * c
            self.assertTrue(o <= a <= 1, (o, c, a))
            self.assertTrue(mezcla >= .755 if claro else mezcla <= .305, (o, c, claro, mezcla))

    def test_respeta_lo_que_ya_se_lee(self):
        self.assertEqual(self.velo([[.2, .3, .08, False], [.2, .9, .94, True]]), [.2, .2])


class Fluido(unittest.TestCase):
    def test_el_cambio_de_colores_no_hace_trabajo_de_mas(self):
        """Los colores cambian en cada fotograma de la transición del fondo: velo() no puede ordenar los 256 grises cada vez, ni el
        inspector de widgets (escondido) rehacer sus muestras (22/12/2026: 970.000 operaciones en tres cambios de fondo, ahora 60.000)."""
        f = re.search(r"    function velo\(op, borde\) \{.*?\n    \}", (R / "shell/servicios/Fondo.qml").read_text(), re.S).group(0)
        self.assertNotRegex(f, r"\.(sort|filter|reduce|map)\(")
        self.assertRegex((W / "Widgets.qml").read_text(), r"active: ventana\.inspeccionado !== null && ventana\.editando[^\n]*\n\s*sourceComponent: Inspector")
        for q in (R / "shell").rglob("*.qml"):
            if q.name != "HoyPestanas.qml": self.assertNotRegex(q.read_text(), r"model: \[[^\n]*Paleta\.", q.name)


class Trozo(unittest.TestCase):
    def test_cada_widget_su_trozo(self):
        """Cielo claro arriba y monte oscuro abajo: arriba tinta negra, abajo blanca; sin sitio, la media."""
        f = re.search(r"    function claridadEn\(d\) \{.*?\n    \}", (R / "shell/servicios/Fondo.qml").read_text(), re.S).group(0)
        js = "const lado = 16, claridad = .5, grises = Array.from({ length: 256 }, (_, i) => i < 128 ? .9 : .1); " + f + \
             "; console.log(JSON.stringify([{ x: .5, y: .1 }, { x: 1, y: 1 }, { x: 0, y: .9 }, null, {}].map(claridadEn).map(v => +v.toFixed(3))))"
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), [.9, .1, .1, .5, .5])


class Partido(unittest.TestCase):
    def test_medio_sol_medio_cielo(self):
        """Sol claro en un cielo oscuro: el texto que lo pisa pide velo; el que cae entero en un lado, no (22/12/2026: la fecha de «Zen»)."""
        q = (R / "shell/servicios/Fondo.qml").read_text()
        f = "".join(re.search(r"    function %s\(.*?\n    \}\n" % n, q, re.S).group(0) for n in ("claridadEn", "partido")) + re.search(r"    function claroEn\(d\).*", q).group(0)
        # el sol: columnas 6 a 9, filas 5 a 8
        js = ("const lado = 16, claridad = .2, ruidos = [], grises = Array.from({ length: 256 }, (_, i) => { const x = i % 16, y = i >> 4; return x > 5 && x < 10 && y > 4 && y < 9 ? .85 : .1 }); " + f +
              "; const m = (x, y, w, h) => partido({ x: x + w / 2, y: y + h / 2 }, x, y, w, h); console.log(JSON.stringify("
              "[m(.3, .1, .4, .15), m(.3, .2, .4, .3), m(.3, .15, .4, .2), m(.4, .35, .15, .15), m(.05, .35, .2, .2), m(.5, .5, 0, 0)]))")
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), [False, True, True, False, False, False])

    def test_fondo_de_trazos(self):
        """Página de manga: la media es clara y ninguna casilla es oscura, pero la letra fina se pierde entre las líneas."""
        q = (R / "shell/servicios/Fondo.qml").read_text()
        f = "".join(re.search(r"    function %s\(.*?\n    \}\n" % n, q, re.S).group(0) for n in ("claridadEn", "partido", "medidas")) + re.search(r"    function claroEn\(d\).*", q).group(0)
        def casilla(a, b): return [(a + b) / 2, (a * a + b * b) / 2]      # mitad a, mitad b: media y media de cuadrados
        for par, sale in ((casilla(.95, .5), True), (casilla(.95, .85), False)):
            t = "P2 16 32 65535 " + " ".join([str(round(par[0] * 65535))] * 256 + [str(round(par[1] * 65535))] * 256)
            js = "const lado = 16, claridad = .7; let grises = [], ruidos = []; " + f + "; [grises, ruidos] = medidas(%s); console.log(JSON.stringify([partido({ x: .5, y: .5 }, .4, .4, .2, .2), medidas('P2 1 1 255 3')]))" % json.dumps(t)
            self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), [sale, None])

    def test_una_linea_entre_ramas(self):
        """La fecha bajo el día grande cae entre flores y ramas: basta esa línea, aunque el resto de la caja sea cielo liso."""
        q = (R / "shell/servicios/Fondo.qml").read_text()
        f = "".join(re.search(r"    function %s\(.*?\n    \}\n" % n, q, re.S).group(0) for n in ("claridadEn", "partido")) + re.search(r"    function claroEn\(d\).*", q).group(0)
        js = ("const lado = 16, claridad = .7, grises = Array(256).fill(.78); let ruidos; " + f + """
            const con = (v) => { ruidos = Array.from({ length: 256 }, (_, i) => Math.floor(i / 16) === 8 ? v : .02); return partido({ x: .5, y: .45 }, .4, .3, .2, .3) }
            console.log(JSON.stringify([con(.18), con(.1)]))""")
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), [True, False])

    def test_sin_velo_vacio(self):
        """Sin nada sonando el widget de música se esconde: su velo también."""
        self.assertIn("visible: !!carga.item && carga.item.visible && (w.apoyo", (W / "Widgets.qml").read_text())

    def test_sin_caratula_no_hay_imagen(self):
        """Los círculos de música sin carátula se oscurecen sobre un fondo claro como los demás (salían amarillo pálido)."""
        self.assertRegex((W / "Barras.qml").read_text(), r"bool conImagen: [^\n]*trackArtUrl")

    def test_sueltos_existen(self):
        c = (W / "Catalogo.js").read_text()
        s, k = (set(re.findall(r'"(\w+)"', re.search(r"const %s = \[(.*?)\]" % n, c).group(1))) for n in ("sueltos", "conFondo"))
        self.assertFalse(s & k)
        for t in s: self.assertRegex(c, r"(?m)^    %s:\s+\{" % t)


class SinCaja(unittest.TestCase):
    def test_tono_medio(self):
        """Sobre blanco o negro basta la tinta; en los grises de en medio hace falta el velo."""
        f = re.search(r"    function tonoMedio\(d\).*", (R / "shell/servicios/Fondo.qml").read_text()).group(0)
        js = "let c; const grises = [1], claridadEn = () => c; " + f + "; console.log(JSON.stringify([0, .3, .5, .55, .65, .8, 1].map(v => { c = v; return tonoMedio() })))"
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), [False, False, True, True, True, False, False])

    def test_nada_negro_sobre_negro(self):
        """Fondo claro sin caja: el oscurecido dejaba el botón, la carátula, el día de hoy y el buscador en negro sobre negro."""
        for q in ("MusicaW", "UsoW"): self.assertIn("property bool pideVelo:", (W / (q + ".qml")).read_text(), q)
        self.assertIn("carga.item.pideVelo", (W / "Widgets.qml").read_text())
        for x in ("conImagen: true", "cajaPropia: true"): self.assertIn(x, (W / "BuscadorW.qml").read_text())
        self.assertIn("anillo: raiz.datos.fondo === false", (W / "CalendarioW.qml").read_text())
        for q in W.glob("*W.qml"):      # quien pinte un botón relleno sin caja tiene que decirlo
            t = q.read_text()
            if "activo: true" in t: self.assertRegex(t, "pideVelo|conImagen", q.name)

    def test_la_luna_no_se_invierte(self):
        """Sin caja sobre un fondo claro, el oscurecido general cambiaba lo iluminado por la sombra: creciente parecía menguante."""
        t = (W / "LunaW.qml").read_text()
        self.assertIn("suelta: datos.fondo === false && !datos.velado", t)
        self.assertEqual(t.count("LunaFase {"), 1)      # todas pasan por «Fase», que sabe si hay caja

    def test_con_velo_la_tinta_es_la_de_la_paleta(self):
        """El reloj de «Mínimo» salía negro sobre su velo oscuro."""
        f = (W.parents[1] / "servicios/Fondo.qml").read_text(); w = (W / "Widgets.qml").read_text()
        self.assertIn("function tinta(a, d) { return d && d.velado ? Paleta.alfa(Paleta.texto, a)", f)
        self.assertIn("velado: w.suelto || (w.sinCaja", w)

    def test_ninguna_barra_se_salta_el_velo(self):
        """El fondo de una barra pasa por Fondo.velo: «Línea» y la fina dejaban texto blanco sobre gris claro."""
        for f in (W.parent / "barra").glob("Barra*.qml"):
            for l in f.read_text(encoding="utf-8").splitlines():
                if "color: Paleta.alfa(Paleta.fondo," in l and "barraOpacidad" in l: self.assertIn("Fondo.velo(", l, f.name)

    def test_el_degradado_de_la_barra_fina_encuentra_su_velo(self):
        """Un GradientStop no ve las propiedades de su Rectangle sin id: la barra fina salía negra."""
        for f in ("Barra.qml", "BarraLateral.qml"):
            t = (W.parent / "barra" / f).read_text(encoding="utf-8")
            self.assertIn("id: velaFina;", t, f)
            for l in t.splitlines():
                if "GradientStop" in l and "veloFino" in l: self.assertIn("velaFina.veloFino", l, f)

    def test_la_tinta_se_decide_en_un_solo_sitio(self):
        """La misma función estaba copiada en cinco widgets; y sus líneas pequeñas, al 60 %, no se leían."""
        for f in W.glob("*.qml"):
            t = f.read_text(encoding="utf-8")
            self.assertNotIn('c === "terciario"', t, f.name)
            for a in re.findall(r"color (?:sub|colVerso): tinta\(.*?, (0\.\d+)\)", t): self.assertGreaterEqual(float(a), 0.8, f.name)

    def test_oscurecer_respeta_el_orden(self):
        """Al oscurecer, el texto principal queda oscuro y nunca más pálido que el fondo gris; lo secundario, detrás."""
        b, k = map(float, re.search(r"brightness: oscurecer \? (-[\d.]+) : 0; contrast: oscurecer \? (-?[\d.]+)", (W / "Widgets.qml").read_text()).groups())
        sale = lambda v: max(0, (v - .5) * (1 + k) + .5 + b)
        self.assertLess(sale(1), .22); self.assertLess(sale(.93) - sale(.65), .15)

    def test_un_escritorio_nuevo_no_se_recoloca(self):
        self.assertIn("Widgets_.muebladoPuesto()", (R / "shell/servicios/Perfiles.qml").read_text())
        w = (W / "Widgets.qml").read_text()
        self.assertIn("function onMuebladoPuesto() { recolocar.stop(); recienPuesto.restart() }", w)
        self.assertIn("if (recienPuesto.running) recienPuesto.stop()", w, "su fondo llega después: no debe recolocarlos")

    def test_al_colocar_se_deja_sitio_al_dock(self):
        w = (W / "Widgets.qml").read_text(); f = w[w.index("function colocarCon"):w.index("readonly property bool soyLaEnfocada")]
        self.assertIn("borde[dk] = Math.max", f); self.assertIn("fijos.push(dk ===", f)

    def test_las_fotos_son_de_la_carpeta_actual(self):
        """Al cambiar de carpeta, la lista sigue siendo un momento la de antes: no se puede coger de ahí."""
        i = (W / "ImagenW.qml").read_text()
        self.assertIn("!raiz.esDeAqui(raiz.puesta)) raiz.cargar()", i); self.assertIn("esDeAqui(f) ? f", i)

    def test_el_marco_no_tapa_la_barra(self):
        m = (R / "shell/modulos/marco/Marco.qml").read_text()
        self.assertIn("raiz.detras ? WlrLayer.Bottom : WlrLayer.Top", m)
        self.assertIn("pintaBarra || (!pegada && !muesca && !Ajustes.a.barraAutoOcultar)", m)


class Imagenes(unittest.TestCase):
    def test_no_se_oscurecen(self):
        self.assertIn("!(carga.item && carga.item.conImagen)", (W / "Widgets.qml").read_text())
        for w in ("ImagenW", "AppsW", "MusicaW", "Barras"):
            self.assertIn("property bool conImagen:", (W / f"{w}.qml").read_text())


class Repartir(unittest.TestCase):
    def test_fotos_distintas_y_columnas_iguales(self):
        """Tres fotos juntas empiezan en tres fotos distintas, y los días del tiempo se reparten a lo ancho."""
        t = (W / "ImagenW.qml").read_text(); self.assertIn("(datos.i || 0) * Math.max(1, Math.floor(fotos.count / 3))", t)
        for n in range(3, 60): self.assertEqual(len({i * max(1, n // 3) % n for i in range(3)}), 3)
        self.assertIn("width: semana.width / Math.max(1, proximos.count)", (W / "TiempoW.qml").read_text())


class RelojVertical(unittest.TestCase):
    def test_cada_mitad_mira_su_trozo_de_fondo(self):
        """En el escritorio Faro la hora salía azul oscuro sobre una montaña oscura."""
        from pathlib import Path
        t = (Path(__file__).resolve().parents[3] / "shell/modulos/widgets/RelojW.qml").read_text(encoding="utf-8")
        self.assertIn("Fondo.legible(raiz.ac, vertical.arriba)", t)
        self.assertIn("Fondo.tinta(0.92, vertical.abajo)", t)


if __name__ == "__main__":
    unittest.main()
