"""Traer los widgets de Irokai 2 (Noctalia) a Irokai 3: share/widgets_noctalia.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import json, math, subprocess, sys, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "share"))
import widgets_noctalia as W  # noqa: E402

TOML = """
[desktop_widgets]
enabled = true
widget_order = [ "irk-barras@HDMI-A-1", "desktop-widget-0000000000000001" ]

    [desktop_widgets.widget.desktop-widget-0000000000000001]
    box_height = 0.0
    box_width = 0.0
    cx = 304.0
    cy = 332.0
    output = "HDMI-A-1"
    placement_height = 1080.0
    placement_width = 1920.0
    rotation = 0.0
    type = "irokai/escritorio:reloj"

        [desktop_widgets.widget.desktop-widget-0000000000000001.settings]
        acento = "primary"
        background = false
        diseno = "dia"
        letra_dia = "Michroma"
        tamano = 40
        texto = "acento"
        texto2 = "acento"

    [desktop_widgets.widget."irk-barras@HDMI-A-1"]
    box_height = 512.0
    box_width = 1888.0
    cx = 960.0
    cy = 0.0
    output = "HDMI-A-1"
    placement_height = 1080.0
    placement_width = 1920.0
    rotation = 3.1415929794311523
    type = "audio_visualizer"

        [desktop_widgets.widget."irk-barras@HDMI-A-1".settings]
        background = false
        bands = 20
        mirrored = true
"""


def w(tipo, **kw):
    d = {"type": tipo, "cx": 960.0, "cy": 540.0, "placement_width": 1920.0, "placement_height": 1080.0, "rotation": 0.0, "settings": {}}
    d.update(kw)
    return d


class WidgetsNoctalia(unittest.TestCase):
    def test_config_real_de_irokai_2(self):
        import tomllib
        l = W.importar(tomllib.loads(TOML))
        self.assertEqual(len(l), 2)
        barras, dia = l
        self.assertEqual(barras["tipo"], "barras")
        self.assertEqual(barras["variante"], "espejo")
        self.assertEqual(barras["borde"], "arriba")
        self.assertEqual(barras["bandas"], 20)
        self.assertEqual(barras["alto"], 500)      # 512 → máximo de Irokai 3
        self.assertEqual(dia["tipo"], "dia")
        self.assertEqual(dia["letra"], "Michroma")
        self.assertEqual(dia["tamano"], 40)
        self.assertEqual(dia["colorTexto"], "acento")
        self.assertEqual(dia["colorTexto2"], "acento")
        self.assertEqual(dia["pantalla"], "HDMI-A-1")
        self.assertAlmostEqual(dia["x"], 304 / 1920, places=3)

    def test_bordes_por_giro(self):
        self.assertEqual(W.borde_de(w("audio_visualizer", rotation=math.pi / 2)), "derecha")
        self.assertEqual(W.borde_de(w("audio_visualizer", rotation=-math.pi / 2)), "izquierda")
        self.assertEqual(W.borde_de(w("audio_visualizer", box_width=1900.0, cy=1000.0)), "abajo")
        self.assertEqual(W.borde_de(w("audio_visualizer", box_width=600.0)), "libre")

    def test_otros_tipos(self):
        self.assertEqual(W.convertir(w("fancy_audio_visualizer", settings={"mode": "bars_rings"}))["variante"], "anillo")
        r = W.convertir(w("irokai/escritorio:reloj", settings={"diseno": "clasico", "acento": "tertiary", "segundos": False}))
        self.assertEqual((r["tipo"], r["variante"], r["tono"], r["segundos"]), ("reloj", "clasico", "terciario", False))
        r = W.convertir(w("irokai/escritorio:reloj", settings={"diseno": "moderno", "ciudad_extra": " Tokio ", "zona_extra": 40}))
        self.assertEqual((r["ciudadExtra"], r["zonaExtra"]), ("Tokio", 14))
        self.assertEqual(W.convertir(w("irokai/escritorio:tiempo"))["tipo"], "tiempo")
        self.assertEqual(W.convertir(w("weather"))["tipo"], "tiempo")
        self.assertEqual(W.convertir(w("irokai/escritorio:sistema", rotation=math.radians(10)))["rotacion"], 10)
        self.assertEqual(W.convertir(w("media_player"))["tipo"], "musica")
        self.assertIsNone(W.convertir(w("algo_que_no_existe")))

    def test_opciones_de_tiempo_y_sistema(self):
        t = W.convertir(w("irokai/escritorio:tiempo", settings={"dias": 9, "detalles": False}))
        self.assertEqual((t["dias"], t["detalles"]), (6, False))
        s = W.convertir(w("irokai/escritorio:sistema", settings={"mostrar_gpu": True, "mostrar_red": False}))
        self.assertEqual((s["variante"], s["gpu"], s["red"]), ("grafica", True, False))
        self.assertNotIn("variante", W.convertir(w("irokai/escritorio:sistema", settings={"graficas": False})))
        self.assertNotIn("dias", W.convertir(w("irokai/escritorio:tiempo", settings={"dias": True})))

    def test_valores_raros_no_rompen(self):
        r = W.convertir(w("irokai/escritorio:reloj", cx="basura", cy=float("nan"), output=7,
                          settings={"diseno": "dia", "letra_dia": "Comic Sans", "tamano": 9999, "texto": "rosa"}))
        self.assertEqual(r["tipo"], "dia")
        self.assertNotIn("letra", r)          # letra que Irokai 3 no trae
        self.assertNotIn("colorTexto", r)
        self.assertEqual(r["tamano"], 200)
        self.assertNotIn("pantalla", r)
        self.assertTrue(0 <= r["x"] <= 1 and 0 <= r["y"] <= 1)
        self.assertEqual(W.importar({}), [])
        self.assertEqual(W.importar({"desktop_widgets": {"widget": {"a": "no es tabla"}}}), [])

    def test_orden_de_linea(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "settings.toml"
            p.write_text(TOML, encoding="utf-8")
            out = subprocess.run([sys.executable, str(RAIZ / "share/widgets_noctalia.py"), str(p)], capture_output=True, text=True, check=True).stdout
            self.assertEqual(len(json.loads(out)), 2)
            out = subprocess.run([sys.executable, str(RAIZ / "share/widgets_noctalia.py"), str(Path(d) / "no-existe.toml")], capture_output=True, text=True, check=True).stdout
            self.assertEqual(json.loads(out), [])


class TraerSuma(unittest.TestCase):
    """Auditoría 07/12/2026 (clic real en «Traer»): traer los de Irokai 2 sustituía los widgets que ya tenías."""
    def test_junta_sin_repetir(self):
        ya = [{"tipo": "dia", "x": 0.1, "y": 0.8}, {"tipo": "sistema", "x": 0.9, "y": 0.9}]
        n, todos = W.juntar(ya, [{"tipo": "dia", "x": 0.11, "y": 0.81}, {"tipo": "barras", "x": 0.5, "y": 0.5}])
        self.assertEqual(n, 1)
        self.assertEqual([w["tipo"] for w in todos], ["dia", "sistema", "barras"])

    def test_cli_suma(self):
        s = cli()
        self.assertIn('widgets_noctalia.py" --juntar "$ya" "$r"', s)
        i = s.index('if [ "${1:-}" = importar ]; then'); trozo = s[i:i + 1500]
        self.assertLess(trozo.index("--juntar"), trozo.index("cmd_ajuste_shell poner widgets"))


if __name__ == "__main__":
    unittest.main()
