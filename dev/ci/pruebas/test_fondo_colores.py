"""Los colores cambian con la misma animación que el fondo (modulos/fondo/Telon.qml): nada puede cambiar de color antes de que
el escritorio haya hecho la foto de la pantalla, y la ventana de la foto no puede tener animación ni destruirse."""
import re, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class FondoColores(unittest.TestCase):
    def esperar(self, respuestas):
        """Ejecuta foto_hecha con un escritorio de mentira que contesta esas respuestas; devuelve cuántas veces preguntó."""
        s = (R / "lib/irokai/50-wallpaper.sh").read_text(encoding="utf-8")
        f = re.search(r"^foto_hecha\(\) \{.*?done; \}$", s, re.S | re.M).group(0)
        g = f"""n=$(mktemp); echo 0 > $n; r=({respuestas})
qs_ipc() {{ local i; i=$(cat $n); echo $((i + 1)) > $n; echo "${{r[i]-no}}"; }}
sleep() {{ :; }}
{f}
foto_hecha; cat $n; rm -f "$n" """
        return int(subprocess.run(["bash", "-c", g], capture_output=True, text=True, timeout=20).stdout)

    def test_espera_a_la_foto(self):
        self.assertEqual(self.esperar("no no si"), 3)
        self.assertEqual(self.esperar("si"), 1)
        self.assertEqual(self.esperar("''"), 1)        # an older desktop, or none: it doesn't wait
        self.assertLessEqual(self.esperar("no"), 30)   # and never for ever

    def test_primero_el_fondo_y_luego_los_colores(self):
        for a, f in (("50-wallpaper.sh", "poner_fondo"), ("52-animated.sh", "poner_animado")):
            s = (R / "lib/irokai" / a).read_text(encoding="utf-8")
            c = re.search(rf"^{f}\(\) \{{.*?^\}}", s, re.S | re.M).group(0)
            self.assertRegex(c, r"(?s)wallpaper_set .*?colores_tras_foto", a)
        s = (R / "lib/irokai/50-wallpaper.sh").read_text(encoding="utf-8")
        # the picture, then the colours, then the notice that starts the effect
        self.assertRegex(s, r'foto_hecha; colores_rapidos "\$1"; qs_ipc fondo coloreado')

    def test_claro_y_oscuro_tambien(self):
        s = (R / "lib/irokai/40-looks.sh").read_text(encoding="utf-8")
        c = re.search(r"^cmd_tema\(\) \{.*?^\}", s, re.S | re.M).group(0)
        self.assertRegex(c, r"(?s)fondo tapar.*?foto_hecha.*?recolorear.*?fondo coloreado")
        q = (R / "shell/servicios/Fondo.qml").read_text(encoding="utf-8")
        for f in ("tapar", "coloreado"): self.assertIn(f"function {f}(): void", q)

    def test_variado_recorre_la_pantalla(self):
        q = (R / "shell/modulos/fondo/Fundido.qml").read_text(encoding="utf-8")
        lista = lambda n: re.findall(r'"(\w+)"', re.search(rf"property var {n}: (\[.*?\])", q, re.S).group(1))
        self.assertLessEqual(set(lista("recorren")), set(lista("mascaras")) | {"deslizar"})
        self.assertFalse({"fundido", "zoom", "pixeles", "disolver", "glitch"} & set(lista("recorren")))

    def test_ventana_de_la_foto(self):
        q = (R / "shell/modulos/fondo/Telon.qml").read_text(encoding="utf-8")
        self.assertIn('namespace: "irokai-transicion"', q)
        self.assertIn("mask: Region {}", q)            # clicks go through it
        self.assertIn("active: raiz.usado", q)         # destroying a window that holds a capture crashes Quickshell 0.3
        self.assertNotRegex(q, r"usado\s*=\s*false")
        # when the effect ends the old picture can't come back (30/12/2026: it did, whole, for a second)
        self.assertIn("visible: raiz.activo && (raiz.fija || raiz.capa !== null)", q)
        self.assertRegex(q, r"onEntrandoChanged\(\) \{ if \(!raiz\.fundido\.entrando")
        self.assertIn("transicion|", (R / "config/hypr/irokai.lua").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
