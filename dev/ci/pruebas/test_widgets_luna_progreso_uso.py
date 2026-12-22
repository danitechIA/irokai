"""Widgets nuevos (luna, progreso del año, tiempo de pantalla): la próxima luna sale bien y ninguno mide sin verse."""
import json, pathlib, subprocess, unittest
R = pathlib.Path(__file__).resolve().parents[3]
W = R / "shell/modulos/widgets"


class Luna(unittest.TestCase):
    def test_no_se_adelanta(self):
        """El 22/12/2026 (la llena es la noche del 23) ya decía «Luna llena» y «Luna nueva en 16 días»."""
        js = (R / "shell/nucleo/Luna.js").read_text().replace(".pragma library", "") + """
            const r = []; for (let i = 0; i < 800; i++) { const d = new Date(2026, 11, 1 + i, 9), p = proxima(d); r.push([nombre(fase(d)), p.llena ? "Luna llena" : "Luna nueva", p.dias]) }
            console.log(JSON.stringify(r))"""
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r[21], ["Gibosa creciente", "Luna llena", 1]); self.assertEqual(r[22][0], "Luna llena")
        for (hoy, que, dias), (luego, _, _) in zip(r, r[1:]):
            self.assertNotEqual(hoy, que)
            if dias == 1: self.assertEqual(luego, que)

    def test_proxima(self):
        js = (R / "shell/nucleo/Luna.js").read_text().replace(".pragma library", "") + """
        const r = []; for (let i = 0; i < 400; i++) { const d = new Date(2026, 0, 1 + i, 12), p = proxima(d), e = new Date(2026, 0, 1 + i + p.dias, 12)
          r.push([nombre(fase(d)), p.llena, p.dias, nombre(fase(e))]) } console.log(JSON.stringify(r))"""
        for hoy, llena, dias, entonces in json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout):
            self.assertEqual(entonces, "Luna llena" if llena else "Luna nueva", (hoy, dias))
            self.assertTrue(1 <= dias <= 17, (hoy, dias))


class SinVerseNoMiden(unittest.TestCase):
    def test_disco(self):
        self.assertIn("running: raiz.aLaVista; onTriggered: df.running = true", (W / "DiscoW.qml").read_text())
        s = (W / "SistemaW.qml").read_text()
        self.assertNotIn("Process", s)                       # el disco lo mide servicios/Sistema.qml, una vez para todos
        self.assertIn("Sistema.usuariosDisco", s)

    def test_calendario_12_h(self):
        self.assertIn("Reloj.deTexto(modelData.inicio", (W / "CalendarioW.qml").read_text())


if __name__ == "__main__":
    unittest.main()
