"""Texto de widgets sobre el fondo (saludo, reloj vertical, tiempo grande): blanco sobre fondos oscuros, casi negro
sobre fondos claros (su trozo del fondo, medido con ImageMagick). Antes siempre blanco: con un fondo claro no se leía."""
import re, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"


class TextoSobreFondo(unittest.TestCase):
    def test_servicio(self):
        f = (R / "servicios/Fondo.qml").read_text(encoding="utf-8")
        self.assertIn('"-colorspace", "gray", "-depth", "16"', f)
        self.assertIn('"-append", "-compress", "none", "pgm:-"]', f)
        self.assertIn('if (v[0] !== "P2"', f)

    def test_widgets_sin_blanco_fijo(self):
        for n in ("RelojW", "SaludoW", "TiempoW"):
            t = (R / f"modulos/widgets/{n}.qml").read_text(encoding="utf-8")
            self.assertIsNone(re.search(r"color: Qt\.rgba\(1, 1, 1, 0\.[5-9]\d*\)", t), n)
            self.assertIn("Fondo.tinta(", t)

    def test_dia_segun_el_fondo(self):
        cat = (R / "modulos/widgets/Catalogo.js").read_text(encoding="utf-8")
        self.assertIn('["colorTexto", "op", "Color de las letras", "auto", tintas]', cat)
        self.assertIn("return Fondo.tintaDe(c, 1, raiz.datos)", (R / "modulos/widgets/Dia.qml").read_text(encoding="utf-8"))
        self.assertIn(': tinta(a, d)', (R / "servicios/Fondo.qml").read_text(encoding="utf-8"))      # («auto» acaba en la tinta del fondo)
        # en el bloqueo el fondo va oscurecido: «auto» es blanco
        self.assertIn('colorTexto2: w.colorTexto2 && w.colorTexto2 !== "auto" ? w.colorTexto2 : "igual", velado: true',
                      (R / "modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8"))
        self.assertIn('colorTexto: w.colorTexto && w.colorTexto !== "auto" ? w.colorTexto : "blanco"',
                      (R / "modulos/bloqueo/Pantalla_.qml").read_text(encoding="utf-8"))

    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_acento_del_mismo_tono_que_el_fondo(self):
        """Los colores salen del propio fondo: el acento rosa sobre flores rosas no se veía. Se acerca a la tinta hasta 3:1."""
        f = (R / "servicios/Fondo.qml").read_text(encoding="utf-8")
        luz = re.search(r"function luz\(c\) \{.*\}", f).group(0)
        legible = re.search(r"    function legible\(c, d, min\) \{.*?\n    \}", f, re.S).group(0)
        js = luz + legible + """
        const Qt = { rgba: (r, g, b, a) => ({ r, g, b, a }) }
        let nivel = 0, grises = [1]
        const claridadEn = () => nivel, tinta = () => nivel > 0.55 ? Qt.rgba(0.07, 0.07, 0.08, 1) : Qt.rgba(1, 1, 1, 1)
        const con = c => { const l = Math.pow(nivel, 2.2), k = luz(c); return (Math.max(k, l) + 0.05) / (Math.min(k, l) + 0.05) }
        const rosa = Qt.rgba(0.95, 0.6, 0.7, 1), vino = Qt.rgba(0.4, 0.1, 0.2, 1), r = []
        nivel = 0.8; r.push(con(rosa) < 3, con(legible(rosa, {})) >= 3, legible(rosa, { velado: true }) === rosa, con(legible(rosa, {}, 4.5)) >= 4.5)
        nivel = 0.15; r.push(con(legible(rosa, {})) >= 3, legible(rosa, {}).r === rosa.r, con(vino) < 3, con(legible(vino, {})) >= 3)
        grises = []; r.push(legible(rosa, {}) === rosa)
        console.log(r.every(x => x === true), r.join())"""
        sal = subprocess.run(["node", "-e", js], capture_output=True, text=True)
        self.assertTrue(sal.stdout.startswith("true"), sal.stdout + sal.stderr)
        for n, trozo in (("RelojW", "Fondo.legible(raiz.ac, vertical.arriba); font.family"), ("SaludoW", "raiz.ac : Fondo.legible(raiz.ac"),
                         ("TiempoW", "tam: 56; color: Fondo.legible("), ("Dia", 'color: raiz.tinta("acento")')):
            self.assertIn(trozo, (R / f"modulos/widgets/{n}.qml").read_text(encoding="utf-8"), n)

    @unittest.skipUnless(shutil.which("magick"), "sin ImageMagick")
    def test_medida(self):
        d = Path(tempfile.mkdtemp())
        for nombre, color, esperado in (("claro.png", "#f2f2ee", True), ("oscuro.png", "#202124", False)):
            subprocess.run(["magick", "-size", "200x100", f"xc:{color}", str(d / nombre)], check=True)
            v = subprocess.run(["magick", str(d / nombre) + "[0]", "-thumbnail", "16x16!", "-colorspace", "gray", "-depth", "8",
                                "-compress", "none", "pgm:-"], capture_output=True, text=True, check=True).stdout.split()
            self.assertEqual((v[0], len(v)), ("P2", 4 + 256))
            self.assertEqual(all(int(x) / 255 > 0.55 for x in v[4:]), esperado, nombre)
        shutil.rmtree(d)


if __name__ == "__main__":
    unittest.main()
