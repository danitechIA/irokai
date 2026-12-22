"""Rueda del ratón (componentes/Rueda.js, ZonaRueda.qml) y Deslizador: con touchpad un paso por cada 120 (no uno por evento);
la rueda no baja un volumen que pasa del 100 %; silenciado se ve en gris."""
import re, shutil, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
QML = (RAIZ / "shell/componentes/Deslizador.qml").read_text(encoding="utf-8")
RAPIDOS = (RAIZ / "shell/modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Deslizador(unittest.TestCase):
    def test_pasos_raton_y_touchpad(self):
        src = (RAIZ / "shell/componentes/Rueda.js").read_text(encoding="utf-8").replace(".pragma library", "")
        js = src + """
        const serie = (ds) => { let a = 0, n = []; for (const d of ds) { const p = pasos(a, d); a = p.acum; n.push(...p.pasos) } return n };
        console.log(JSON.stringify([serie([120]), serie([-120, -120]), serie([240]), serie(Array(16).fill(15)),
                                    serie([60, -60, 60]), serie([40, 40, 40, 40, 40, 40])]))"""
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=30)
        self.assertEqual(r.returncode, 0, r.stderr)
        raton, abajo, doble, touch, vaiven, seis = __import__("json").loads(r.stdout)
        self.assertEqual(raton, [1]); self.assertEqual(abajo, [-1, -1]); self.assertEqual(doble, [1, 1])
        self.assertEqual(touch, [1, 1])                # 16 eventos de 15 = 240: dos pasos (antes 16)
        self.assertEqual(vaiven, [])                   # ir y volver no da pasos
        self.assertEqual(seis, [1, 1])
        for f in ("modulos/barra/Escritorios.qml", "modulos/fondos/Selector.qml", "modulos/barra/Barra.qml", "componentes/Deslizador.qml"):
            self.assertNotIn("onWheel", (RAIZ / "shell" / f).read_text(encoding="utf-8"), f)

    def test_rueda_por_encima_del_100(self):
        cuerpo = re.search(r"onPaso: \(s\) => \{(.*)\}\s*$", QML, re.M).group(1)
        js = ("let fijado = null; const raiz = { valor: 0, paso: 0.05, fijar(v) { fijado = Math.max(0, Math.min(1, v)) } };"
              f"const rueda = (s) => {{{cuerpo}}};"
              "const prueba = (v, y) => { fijado = null; raiz.valor = v; rueda(y > 0 ? 1 : -1); return fijado };"
              "console.log(JSON.stringify([prueba(1.3, 120), prueba(1.3, -120), prueba(0.5, 120), prueba(0.5, -120)]))")
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=30)
        self.assertEqual(r.returncode, 0, r.stderr)
        arriba130, abajo130, arriba50, abajo50 = __import__("json").loads(r.stdout)
        self.assertIsNone(arriba130)                 # antes: 1 (subir lo bajaba de 130 % a 100 %)
        self.assertEqual(abajo130, 1)
        self.assertAlmostEqual(arriba50, 0.55); self.assertAlmostEqual(abajo50, 0.45)

    def test_silenciado_en_gris(self):
        self.assertIn("raiz.apagado ?", QML)
        audio = (RAIZ / "shell/componentes/FilaAudio.qml").read_text(encoding="utf-8")
        self.assertIn("apagado: mudo", audio)              # una sola pieza para volumen, micro y cada app
        self.assertGreaterEqual(RAPIDOS.count("FilaAudio {"), 2)


if __name__ == "__main__":
    unittest.main()
