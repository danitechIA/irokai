"""Vista de ventanas y cambiador de apps: miniaturas lo más grandes posible, borde entero y nombres legibles.

Cuatro escritorios en una fila dejaban vacía casi toda una pantalla de portátil (2026-12-22)."""
import json, pathlib, subprocess, unittest
SH = pathlib.Path(__file__).resolve().parents[3] / "shell"
JS = (SH / "modulos/vista/Encaje.js").read_text().replace(".pragma library", "")


def mejor(n, w, h, otras=False, pie=26):
    datos = [n, w - 120, h - 110 - (190 if otras else 110), w / h, 24, pie, w * 0.36]
    r = subprocess.run(["node", "-e", JS + ";console.log(JSON.stringify(mejor(...%s)))" % json.dumps(datos)], capture_output=True, text=True, check=True)
    return json.loads(r.stdout)


class Encaje(unittest.TestCase):
    def test_cuatro_van_dos_a_dos(self):
        for w, h in ((1366, 768), (1920, 1080), (2560, 1440)):
            self.assertEqual(mejor(4, w, h)["cols"], 2, (w, h))
            self.assertEqual(mejor(4, w, h, otras=True)["cols"], 2, (w, h, "dos pantallas"))

    def test_siempre_cabe(self):
        for w, h in ((1280, 720), (1366, 768), (1920, 1080), (3440, 1440), (1080, 1920)):
            for n in range(4, 11):
                for otras in (False, True):
                    for pie in (26, 36):
                        r = mejor(n, w, h, otras, pie); c, a = r["cols"], r["ancho"]; filas = -(-n // c)
                        self.assertLessEqual(c * a + (c - 1) * 24, w - 120 + 1, (w, h, n))
                        if a > 120:      # 120 es el mínimo legible
                            self.assertLessEqual(filas * (a * h / w + pie) + (filas - 1) * 24, h - (300 if otras else 220) + 1, (w, h, n))

    def test_borde_por_encima_de_las_ventanas(self):
        v = (SH / "modulos/vista/Vista.qml").read_text()
        self.assertIn('z: 6; radius: parent.radius; color: "transparent"', v)

    def test_sin_miniatura_se_ve_el_nombre(self):      # en sway y niri era un bloque liso
        v = (SH / "modulos/vista/Vista.qml").read_text()
        self.assertIn("visible: !copia.hasContent && win.height > 90", v)
        self.assertIn("win.elegida ? Paleta.neon : Paleta.velo(0.18)", v)


class Nombres(unittest.TestCase):
    def test_monitor_sin_nombre(self):      # salía «Unknown Unknown»
        self.assertIn("/^(0x|unknown)/i.test(o.model)", (SH / "modulos/vista/Vista.qml").read_text())

    def test_nadie_ensena_el_identificador(self):      # salía «org.kde.dolphin»
        for f in ("servicios/Ventanas.qml", "modulos/barra/Barra.qml", "modulos/dock/Dock.qml"):
            self.assertIn("Apps.nombre(", (SH / f).read_text(), f)

    def test_el_cambiador_crece_con_la_letra(self):
        self.assertIn("rotulos.implicitHeight", (SH / "modulos/cambiador/CambiadorApps.qml").read_text())


if __name__ == "__main__":
    unittest.main()
