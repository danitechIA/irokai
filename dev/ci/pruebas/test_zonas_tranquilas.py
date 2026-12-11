"""Widgets en las zonas tranquilas del fondo (06/12/2026): share/zonas_fondo.py mide el detalle de cada celda y Zonas.js
coloca los widgets donde hay menos, sin solaparlos ni meterlos bajo la barra. Imagen de prueba: ruido a la izquierda,
color liso a la derecha → los widgets tienen que ir a la derecha."""
import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
JS = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.colocar = colocar", c)
const z = JSON.parse(fs.readFileSync(process.argv[2], "utf8"))
const cajas = [{ i: 0, w: 300, h: 200 }, { i: 1, w: 260, h: 260 }, { i: 2, w: 200, h: 120 }]
console.log(JSON.stringify({ r: c.colocar(z, cajas, 1920, 1080, 0, 60), vacio: c.colocar(null, cajas, 1920, 1080, 0, 0) }))
"""


class ZonasTranquilas(unittest.TestCase):
    def test(self):
        if not shutil.which("ffmpeg") or not shutil.which("node"): self.skipTest("sin ffmpeg o node")
        with tempfile.TemporaryDirectory() as d:
            img = os.path.join(d, "fondo.png")
            # izquierda: ruido; derecha: gris liso
            subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "nullsrc=s=1920x1080,geq=random(1)*255:128:128",
                            "-f", "lavfi", "-i", "color=c=gray:s=1920x1080", "-filter_complex",
                            "[0][1]overlay=x=960:y=0,format=gray", "-frames:v", "1", img], check=True, timeout=30)
            env = dict(os.environ, HOME=d)
            out = subprocess.run(["python3", str(R / "share/zonas_fondo.py"), img], capture_output=True, text=True, timeout=60, env=env)
            self.assertEqual(out.returncode, 0, out.stderr)
            z = json.loads(out.stdout)
            self.assertEqual(len(z["ruido"]), z["ancho"] * z["alto"])
            izq = sum(z["ruido"][y * 32 + x] for y in range(18) for x in range(2, 14)) / (18 * 12)
            der = sum(z["ruido"][y * 32 + x] for y in range(18) for x in range(18, 30)) / (18 * 12)
            self.assertGreater(izq, der + 30)
            # la segunda vez sale de la caché
            self.assertTrue(any(Path(d, ".cache/irokai/zonas").iterdir()))
            zj = os.path.join(d, "z.json"); Path(zj).write_text(out.stdout)
            r = subprocess.run(["node", "-e", JS, str(R / "shell/modulos/widgets/Zonas.js"), zj], capture_output=True, text=True, timeout=10)
            self.assertEqual(r.stderr, "")
            res = json.loads(r.stdout)
        self.assertEqual(res["vacio"], [])
        pos = res["r"]
        self.assertEqual(sorted(p["i"] for p in pos), [0, 1, 2])
        tam = {0: (300, 200), 1: (260, 260), 2: (200, 120)}
        cajas = []
        for p in pos:
            self.assertGreater(p["x"], 0.5, f"widget {p['i']} en la zona con ruido")
            w, h = tam[p["i"]]; cx, cy = p["x"] * 1920, p["y"] * 1080
            self.assertLessEqual(cy + h / 2, 1080 - 60 + 1, "debajo de la barra")
            cajas.append((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2))
        for a in range(len(cajas)):
            for b in range(a + 1, len(cajas)):
                A, B = cajas[a], cajas[b]
                self.assertFalse(A[0] < B[2] and B[0] < A[2] and A[1] < B[3] and B[1] < A[3], "se solapan")



JS_ORDEN = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.ordenar = ordenar", c)
const m = { arriba: 40, abajo: 0, izq: 0, der: 0, margen: 50 }
const cuatro = [{ i: 0, w: 300, h: 200 }, { i: 1, w: 260, h: 260 }, { i: 2, w: 200, h: 120 }, { i: 3, w: 320, h: 150 }]
const ruidoSuave = { ancho: 32, alto: 18, ruido: Array.from({ length: 576 }, (_, k) => k % 32 >= 24 && Math.floor(k / 32) < 6 ? 50 : k % 32 < 8 ? 8 : 15) }
const ruidoIzq = { ancho: 32, alto: 18, ruido: Array.from({ length: 576 }, (_, k) => k % 32 < 16 ? 90 : 5) }
console.log(JSON.stringify({
  cuatro: c.ordenar(null, cuatro, 1920, 1080, m),
  dos: c.ordenar(null, cuatro.slice(0, 2), 1920, 1080, m),
  dosRuido: c.ordenar(ruidoIzq, cuatro.slice(0, 2), 1920, 1080, m),
  esquinasConDetalle: c.ordenar(ruidoSuave, cuatro, 1920, 1080, m),
  nada: c.ordenar(null, [], 1920, 1080, m),
  uno: c.ordenar(ruidoIzq, cuatro.slice(0, 1), 1920, 1080, m),
  tres: c.ordenar(null, cuatro.slice(0, 3), 1920, 1080, m),
  seis: c.ordenar(null, cuatro.concat([{ i: 4, w: 200, h: 120 }, { i: 5, w: 200, h: 120 }]), 1920, 1080, m),
  ocho: c.ordenar(null, Array.from({ length: 8 }, (_, k) => ({ i: k, w: 220, h: 150 })), 1920, 1080, m) }))
"""


class Ordenados(unittest.TestCase):
    def test_simetria(self):
        if not shutil.which("node"): self.skipTest("sin node")
        r = subprocess.run(["node", "-e", JS_ORDEN, str(R / "shell/modulos/widgets/Zonas.js")], capture_output=True, text=True, timeout=10)
        self.assertEqual(r.stderr, "")
        d = json.loads(r.stdout)
        tam = {0: (300, 200), 1: (260, 260), 2: (200, 120), 3: (320, 150)}
        def caja(p): w, h = tam[p["i"]]; cx, cy = p["x"] * 1920, p["y"] * 1080; return cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2
        self.assertEqual(d["nada"], [])
        c4 = [caja(p) for p in d["cuatro"]]
        izq = sorted([b for b in c4 if b[0] < 960], key=lambda b: b[1]); der = sorted([b for b in c4 if b[0] >= 960], key=lambda b: b[1])
        self.assertEqual((len(izq), len(der)), (2, 2), "cuatro esquinas")
        for b in izq: self.assertAlmostEqual(b[0], 50, delta=1)                 # mismo margen a la izquierda…
        for b in der: self.assertAlmostEqual(b[2], 1920 - 50, delta=1)          # …y a la derecha
        self.assertAlmostEqual(izq[0][1], der[0][1], delta=1)                   # arriba: misma altura (borde de arriba)
        self.assertAlmostEqual(izq[0][1], 40 + 50, delta=1)
        self.assertAlmostEqual(izq[1][3], der[1][3], delta=1)                   # abajo: mismo borde de abajo
        self.assertAlmostEqual(izq[1][3], 1080 - 50, delta=1)
        d2 = [caja(p) for p in d["dos"]]
        self.assertAlmostEqual(d2[0][1] + d2[0][3], d2[1][1] + d2[1][3], delta=1)   # dos: centrados a la misma altura,
        self.assertNotEqual(d2[0][0] < 960, d2[1][0] < 960)                            # uno a cada lado
        # el fondo no decide nada (06/12/2026: simetría en las posiciones)
        self.assertEqual(d["dosRuido"], d["dos"])
        self.assertEqual(d["esquinasConDetalle"], d["cuatro"])
        self.assertAlmostEqual(d["uno"][0]["x"], 0.5, delta=0.001)                     # uno solo: en el centro
        # simetría en espejo: con 3, 6 y 8, tantos a la izquierda como a la derecha (el del centro, centrado)
        for k, n in (("tres", 3), ("seis", 6), ("ocho", 8)):
            xs = [p["x"] for p in d[k]]
            self.assertEqual(len(xs), n, k)
            izqs = sum(1 for x in xs if x < 0.49); ders = sum(1 for x in xs if x > 0.51)
            self.assertEqual(izqs, ders, k)

    def test_sin_columnas_a_un_lado(self):
        z = (R / "shell/modulos/widgets/Zonas.js").read_text(encoding="utf-8")
        cuerpo = z[z.index("function plantillas"):z.index("function ordenar")]
        self.assertNotIn('c("izq", 4)', cuerpo); self.assertNotIn('c("der", 2)]', cuerpo)

    def test_ordenado_no_mide_el_fondo_y_respeta_barras_en_borde(self):
        w = (R / "shell/modulos/widgets/Widgets.qml").read_text(encoding="utf-8")
        self.assertIn('if (!fondoMio || modoColocar === "ordenado") { colocarCon(null); return }', w)
        self.assertIn("arriba: Math.max(margenArriba, borde.arriba)", w)
        self.assertNotIn('texto: "Zonas tranquilas"', w)

if __name__ == "__main__":
    unittest.main()


JS_FIJOS = r"""
const vm = require("vm"), fs = require("fs"); const c = {}
vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(".pragma library", "") + ";this.colocar = colocar", c)
const A = 16, L = 9, z = { ancho: A, alto: L, ruido: new Array(A * L).fill(0) }
// the whole right half is plain (noise 0) but taken by a widget placed by hand
const fijos = [{ x: 960, y: 0, w: 960, h: 1080 }]
console.log(JSON.stringify(c.colocar(z, [{ i: 0, w: 200, h: 120 }], 1920, 1080, 0, 0, fijos)))
"""


class FijosAMano(unittest.TestCase):
    """Widgets moved by hand ("fijo") stay put on a wallpaper change and the others don't land on them (11/12/2026:
    two music bars placed side by side at the bottom moved on Super+N)."""
    def test_no_ocupa_los_fijos(self):
        if not shutil.which("node"): self.skipTest("sin node")
        r = subprocess.run(["node", "-e", JS_FIJOS, str(R / "shell/modulos/widgets/Zonas.js")], capture_output=True, text=True, timeout=10)
        self.assertEqual(r.stderr, "")
        p = json.loads(r.stdout)[0]
        self.assertLess(p["x"] * 1920 + 100, 960)

    def test_mover_a_mano_marca_fijo_y_el_automatico_lo_respeta(self):
        s = (R / "shell/servicios/Widgets_.qml").read_text()
        self.assertIn("fijo: true", s[s.index("function mover("):s.index("function quitar(")])
        w = (R / "shell/modulos/widgets/Widgets.qml").read_text()
        self.assertIn("pedirZonas(Ajustes.a.widgetsOrden, true)", w)
        self.assertIn("colocarSolo && it.modelData.fijo", w)
