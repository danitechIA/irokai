"""Colores en modo claro y oscuro, y paletas propias/temas al cambiar de modo (regresión 01/12/2026).

- paleta_viva.py solo sabía hacer modo oscuro: en claro las superficies salían oscuras y los acentos no se leían (1,4:1).
- colores_esquema copiaba IrokaiFija/IrokaiViva (formato Noctalia) y los temas clásicos (solo «dark») tal cual: el
  escritorio no encontraba sus claves Material y toda la interfaz salía con los colores de reserva (rosa).
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import json, os, re, subprocess, sys, tempfile, unittest

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SHARE = os.path.join(REPO, "share")


def lum(h):
    h = h.lstrip("#"); f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contraste(a, b):
    x, y = sorted((lum(a), lum(b)), reverse=True); return (x + 0.05) / (y + 0.05)


def m3(claro, acento):
    """Paleta M3 mínima como la de «noctalia theme»/paleta_m3.py."""
    if claro:
        sup = {"surface": "#fbf6ea", "surface_variant": "#ece3cc", "surface_container": "#f1e4c6", "on_surface": "#1e1b13",
               "on_surface_variant": "#4c4639", "outline": "#7d7767"}
    else:
        sup = {"surface": "#16130b", "surface_variant": "#4c4639", "surface_container": "#231f17", "on_surface": "#e9e2d4",
               "on_surface_variant": "#cfc5b4", "outline": "#979080"}
    return {"primary": acento, "on_primary": "#000000", "on_secondary": "#000000", "on_tertiary": "#000000", "surface_tint": acento, "secondary": "#7a5a9e", "tertiary": "#5e9a3a", "error": "#ba1a1a", "on_error": "#ffffff", **sup}


class PaletaVivaEnLosDosModos(unittest.TestCase):
    def generar(self, claro, acento, k):
        with tempfile.TemporaryDirectory() as t:
            src = os.path.join(t, "m3.json"); json.dump(m3(claro, acento), open(src, "w"))
            r = subprocess.run([sys.executable, os.path.join(SHARE, "paleta_viva.py"), src, os.path.join(t, "n.json"), str(k), "--m3", src],
                               capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)
            return json.load(open(src))

    def test_acentos_legibles(self):
        # dorado y amarillo (los peores en claro), azul marino (el peor en oscuro)
        for claro in (False, True):
            for acento in ("#e4bf67", "#ffe600", "#1a2a6c", "#d0464e"):
                for k in (0, 0.8, 1.4):
                    p = self.generar(claro, acento, k)
                    fondo = p["surface_container"]
                    self.assertGreaterEqual(contraste(p["primary"], fondo), 3.4, (claro, acento, k, p["primary"]))
                    self.assertGreaterEqual(contraste(p["on_primary"], p["primary"]), 4.4, (claro, acento, k))
                    self.assertGreaterEqual(contraste(p["on_surface"], p["surface"]), 4.5, (claro, acento, k))

    def test_en_claro_la_superficie_sigue_clara(self):
        p = self.generar(True, "#e4bf67", 1.4)
        self.assertGreater(lum(p["surface"]), 0.6, p["surface"])
        p = self.generar(False, "#e4bf67", 1.4)
        self.assertLess(lum(p["surface"]), 0.1, p["surface"])


class EsquemaAlEscritorio(unittest.TestCase):
    """El bloque Python de colores_esquema (bin/irokai) siempre deja claves Material en paleta-rapida.json."""
    def setUp(self):
        src = cli()
        self.py = re.search(r"(?ms)^\s*IROKAI_SHARE=\"\$SHARE\" python3 - \"\$origen\".*?<<'PY'.*?\n(.*?)^PY$", src).group(1)

    def convertir(self, datos, lado):
        with tempfile.TemporaryDirectory() as t:
            o, d = os.path.join(t, "o.json"), os.path.join(t, "d.json")
            json.dump(datos, open(o, "w"))
            r = subprocess.run([sys.executable, "-", o, lado, d], input=self.py, capture_output=True, text=True,
                               env={**os.environ, "IROKAI_SHARE": SHARE})
            self.assertEqual(r.returncode, 0, r.stderr)
            return json.load(open(d)) if os.path.exists(d) else None

    def test_formato_noctalia(self):
        p = self.convertir({"mPrimary": "#e4bf67", "mOnPrimary": "#221d11", "mSurface": "#292314", "mOnSurface": "#f3f3f2",
                            "mSurfaceVariant": "#372e1b", "mOnSurfaceVariant": "#b6b4af", "mOutline": "#524f47"}, "dark")
        self.assertEqual((p["primary"], p["surface"], p["on_surface"]), ("#e4bf67", "#292314", "#f3f3f2"))
        self.assertIn("surface_container", p)

    def test_tema_sin_claro_se_hace_claro_con_sus_tonos(self):
        import colorsys
        tema = json.load(open(os.path.join(SHARE, "temas", "dracula.json")))
        p = self.convertir(tema, "light")
        tono = lambda h: colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))
        self.assertGreater(tono(p["surface"])[1], 0.8)                                    # really light
        self.assertAlmostEqual(tono(p["primary"])[0], tono(tema["dark"]["primary"])[0], delta=0.02)   # same purple
        self.assertNotIn("dark", p)

    def test_basura_no_escribe_nada(self):
        self.assertIsNone(self.convertir({"hola": 1}, "dark"))


if __name__ == "__main__":
    unittest.main()


class EleccionDelUsuario(unittest.TestCase):
    """.colores = lo que eligió el usuario. Las paletas internas (custom IrokaiFija/IrokaiViva) no lo pisan: si lo hacían,
    los colores del fondo no volvían nunca al soltar los colores bloqueados."""
    def test_puente_no_pisa_la_eleccion(self):
        src = cli()
        linea = next(l for l in src.splitlines() if l.startswith("color_scheme_set()"))
        self.assertIn('.colores-shell"', linea)
        self.assertIn("custom\\ Irokai*", linea)
        self.assertIn('if [[ "$(cat "$STATE/.colores" 2>/dev/null)" == "custom Irokai"* ]]', src)   # arreglo de estados viejos

    def test_perfil_guarda_el_modo(self):
        src = cli()
        self.assertIn('echo claro > "$d/modo-color"', src)
        self.assertIn('case "$(cat "$d/modo-color" 2>/dev/null)" in claro)', src)


class PaletaBaseLegible(unittest.TestCase):
    """paleta_m3.legible: también sin «intensidad», el dorado de Material en claro (2,9:1 sobre crema) se oscurece."""
    def test_dorado_en_claro(self):
        sys.path.insert(0, SHARE)
        from paleta_m3 import legible
        p = legible({"primary": "#a77e1e", "on_primary": "#ffffff", "secondary": "#6a5f40", "tertiary": "#c9b200",
                     "surface_container": "#f1e4c6", "surface": "#fbf6ea"}, "light")
        for k in ("primary", "tertiary"):
            self.assertGreaterEqual(contraste(p[k], "#f1e4c6"), 3.5, k)
        self.assertGreaterEqual(contraste(p["on_primary"], p["primary"]), 4.5)
        q = legible({"primary": "#1a2a6c", "surface_container": "#231f17"}, "dark")
        self.assertGreaterEqual(contraste(q["primary"], "#231f17"), 3.5)
