"""Selector de fondos: orden «Recientes» (los últimos que se quedaron puestos) y miniaturas de los vídeos al añadirlos."""
import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

R = Path(__file__).resolve().parents[3]


def funcion(archivo, nombre):
    t = (R / "lib/irokai" / archivo).read_text(encoding="utf-8")
    i = t.index("\n" + nombre + "() {") + 1
    return t[i:t.index("\n}\n", i) + 3]


class Recientes(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-recientes-"); self.addCleanup(shutil.rmtree, self.t, True)

    def bash(self, guion):
        r = subprocess.run(["bash", "-c", f'STATE="{self.t}"\n' + guion], capture_output=True, text=True, timeout=40)
        self.assertEqual(r.returncode, 0, r.stderr); return r.stdout

    def lineas(self):
        return Path(self.t, "fondos-recientes").read_text(encoding="utf-8").splitlines()

    def test_orden_sin_repetir_y_con_limite(self):
        f = funcion("50-wallpaper.sh", "fondo_reciente")
        self.bash(f + 'for i in $(seq 50); do fondo_reciente "/w/a $i.png"; done; fondo_reciente "/w/a 30.png"; fondo_reciente "-raro[1].png"')
        l = self.lineas()
        self.assertEqual(l[:3], ["-raro[1].png", "/w/a 30.png", "/w/a 50.png"])
        self.assertEqual(len(l), 40); self.assertEqual(len(set(l)), 40)
        self.assertEqual(os.listdir(self.t), ["fondos-recientes"])      # no temporary files left behind

    def test_un_animado_cuenta_como_su_video(self):
        f = funcion("50-wallpaper.sh", "fondo_reciente")
        self.bash(f + 'echo /w/animados/lluvia.mp4 > "$STATE/animado"; fondo_reciente "$STATE/fotogramas/lluvia.png"')
        self.assertEqual(self.lineas(), ["/w/animados/lluvia.mp4"])

    def test_selector(self):
        s = leer_qml(R / "shell/modulos/fondos/Selector.qml")
        self.assertIn('["recientes", "Recientes"', s)
        self.assertIn("recientesF.reload()", s)
        # not in the list itself: it would change with every wallpaper and rebuild the carousel on each opening
        self.assertNotIn("recientes", (R / "share/fondos_lista.py").read_text(encoding="utf-8"))

    def test_misma_ruta_en_los_tres_sitios(self):
        """La CLI, la lista y el selector han de buscar la misma miniatura."""
        w = Path(self.t, "Fondos"); (w / "anime").mkdir(parents=True)
        v = w / "anime" / "lluvia.v2.mp4"; v.write_bytes(b"x")
        casa = Path(self.t, "casa"); m = casa / ".local/state/irokai/fotogramas/anime/lluvia.v2.mp4.png"; m.parent.mkdir(parents=True); m.write_bytes(b"x")
        r = subprocess.run([sys.executable, str(R / "share/fondos_lista.py"), str(w) + "/", str(casa / "mini"), ""], env={**os.environ, "HOME": str(casa)}, capture_output=True, text=True, check=True)
        self.assertEqual(json.loads(r.stdout)["fondos"][0]["m"], str(m))
        r = self.bash(funcion("52-animated.sh", "ruta_fotograma") + f'ruta_fotograma "{v}"')
        self.assertTrue(r.strip().endswith("fotogramas/anime/lluvia.v2.mp4.png"), r)
        self.assertIn('f.o.split("/").slice(-2).join("/") + ".png"', (R / "shell/servicios/Fondos.qml").read_text(encoding="utf-8"))

    @unittest.skipUnless(shutil.which("ffmpeg"), "sin ffmpeg")
    def test_miniaturas_de_video(self):
        a = Path(self.t, "anim"); a.mkdir()
        subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "color=red:s=64x36:d=1", str(a / "con espacio.gif")], check=True)
        shutil.copy(a / "con espacio.gif", a / "otro.gif"); shutil.copy(a / "otro.gif", a / "otro.mkv"); (a / "roto.mp4").write_bytes(b"nada")
        self.bash('tiene() { command -v "$1" >/dev/null; }; lista_animados() { find "$STATE/anim" -type f | sort; }\n'
                  + funcion("52-animated.sh", "ruta_fotograma") + funcion("52-animated.sh", "fotogramas_que_faltan") + "fotogramas_que_faltan; true")
        self.assertEqual(sorted(os.listdir(Path(self.t, "fotogramas/anim"))), ["con espacio.gif.png", "otro.gif.png", "otro.mkv.png"])   # el mismo nombre no comparte foto


if __name__ == "__main__":
    unittest.main()
