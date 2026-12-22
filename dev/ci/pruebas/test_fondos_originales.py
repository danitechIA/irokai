"""Fondos originales de la 3.2 (22/12/2026): vienen dibujados y generar.py los prepara; al actualizar, los de antes se cambian
por los nuevos sin tocar nada que sea del usuario."""
import os, re, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
O = R / "share/originales"
sys.path.insert(0, str(O))
sys.dont_write_bytecode = True
import generar

MAGICK = shutil.which("magick") or shutil.which("convert")


def tam(p):
    return subprocess.run([MAGICK, str(p), "-format", "%wx%h", "info:"], capture_output=True, text=True).stdout


@unittest.skipUnless(MAGICK, "sin ImageMagick")
class Originales(unittest.TestCase):
    def setUp(self):
        self.d = Path(tempfile.mkdtemp(prefix="irokai-fondos-")); self.addCleanup(shutil.rmtree, self.d)
        self.drm = self.d / "drm"; self.w = self.d / "w"

    def pantalla(self, modo):
        (self.drm / "card0-DP-1").mkdir(parents=True, exist_ok=True); (self.drm / "card0-DP-1/modes").write_text(modo + "\n1280x720\n")

    def generar(self, *a):
        return subprocess.run([sys.executable, str(O / "generar.py"), str(self.w), *a], capture_output=True, text=True, env=dict(os.environ, IROKAI_DRM=str(self.drm)))

    def antiguo(self, rel):
        """Uno de los de antes, rehecho desde su fila de la hoja de referencia (misma vista de 80×45)."""
        i = generar.ANTIGUOS.index(rel); p = self.w / rel; p.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([MAGICK, str(O / "antiguos.png"), "-crop", f"80x45+0+{45 * i}", "+repage", "-filter", "point", "-resize", "2560x1440!", str(p)], check=True)
        return p

    def test_estan_todos(self):
        """Cada fondo del catálogo tiene su imagen y no sobra ninguna; todo cabe en el paquete."""
        fijos = {f"{c}-{n}" for c, k in generar.VARIANTES.items() for n in range(1, k + 1)}
        self.assertEqual(sorted(p.stem for p in (O / "fondos").iterdir()), sorted(fijos))
        self.assertEqual({p.stem for p in (O / "animados").iterdir()}, set(generar.ANIMADOS))
        self.assertEqual(tam(O / "antiguos.png"), f"80x{45 * len(generar.ANTIGUOS)}")
        self.assertLess(sum(p.stat().st_size for p in O.rglob("*") if p.is_file()), 40e6)

    def test_sin_el_generador_viejo(self):
        """Los de antes eran SVG hechos en el equipo del usuario: ya no queda nada de eso."""
        s = (O / "generar.py").read_text(encoding="utf-8")
        for x in ("<svg", "rsvg-convert", "libx264"):
            self.assertNotIn(x, s)

    def test_tamano_segun_la_pantalla(self):
        """2560 px; 3840 si hay una pantalla mayor. No se pisa lo que ya hay ni quedan restos."""
        self.pantalla("1920x1080")
        r = self.generar("--solo", "calma", "--rapido")
        p = self.w / "calma/irokai-calma-1.png"
        self.assertEqual((r.returncode, r.stdout.strip()), (0, "✓ calma/irokai-calma-1.png"), r.stderr)
        self.assertEqual(tam(p), "2560x1440")
        p.write_bytes(b"mio"); self.generar("--solo", "calma", "--rapido"); self.assertEqual(p.read_bytes(), b"mio")
        p.unlink(); self.pantalla("3840x2160"); self.generar("--solo", "calma", "--rapido")
        self.assertEqual(tam(p), "3840x2160"); self.assertEqual(os.listdir(p.parent), [p.name])

    def test_pixel_sin_suavizar(self):
        """El pixel art se copia tal cual: a otro tamaño sus cuadros saldrían borrosos."""
        self.pantalla("1920x1080"); self.generar("--solo", "pixel", "--rapido")
        self.assertEqual((self.w / "pixel/irokai-pixel-1.png").read_bytes(), (O / "fondos/pixel-1.png").read_bytes())

    def test_renovar(self):
        """Se cambia el de antes; se quedan el retocado, el de otro tamaño y el ajeno con ese nombre; el borrado no vuelve."""
        self.pantalla("1920x1080")
        viejo = self.antiguo("calma/irokai-calma-1.png"); firma = self.antiguo("calma/irokai-calma-2.png"); corte = self.antiguo("calma/irokai-calma-3.png"); otro = self.antiguo("lofi/irokai-lofi-1.png")
        subprocess.run([MAGICK, str(firma), "-fill", "white", "-draw", "rectangle 300,300 330,306", str(firma)], check=True)
        subprocess.run([MAGICK, str(corte), "-crop", "2560x1080+0+100", "+repage", str(corte)], check=True)
        otro.write_bytes(self.antiguo("retro/irokai-retro-1.png").read_bytes()); (self.w / "retro/irokai-retro-1.png").unlink()
        suyo = self.w / "calma/foto.png"; suyo.write_bytes(viejo.read_bytes())
        antes = {p: p.read_bytes() for p in (viejo, firma, corte, otro, suyo)}
        r = self.generar("--renovar")
        self.assertEqual((r.returncode, r.stdout.split()), (0, ["calma/irokai-calma-1.png"]), r.stderr)
        self.assertNotEqual(viejo.read_bytes(), antes[viejo]); self.assertEqual(tam(viejo), "2560x1440")
        for p in (firma, corte, otro, suyo):
            self.assertEqual(p.read_bytes(), antes[p], p.name)
        self.assertEqual(os.listdir(self.w / "retro"), [])
        self.assertEqual(self.generar("--renovar").stdout, "")       # y a la segunda no hay nada que cambiar

    def test_el_zip_cabe_en_el_servidor(self):
        """Cloudflare no admite más de 25 MiB por archivo: los fondos (casi todo el zip) no pasan de 16 MB, y publicar.sh lo mira antes de las pruebas."""
        total = sum(os.path.getsize(os.path.join(d, a)) for d, _, aa in os.walk(O) for a in aa if "__pycache__" not in d)
        self.assertLess(total, 16_000_000)
        publicar = R / "publicar.sh"
        if os.path.exists(publicar):      # (not in the public tree)
            with open(publicar, encoding="utf-8") as f:
                p = f.read()
            self.assertLess(p.index("-le 26214400"), p.index("gh workflow run CI"))

    def test_letras_de_otra_distro(self):
        """Cada distro dibujó las letras con su tipografía: se reconoce igual; un retoque fuera de las letras, no."""
        self.pantalla("1920x1080")
        letra = self.antiguo("irokai/irokai-irokai-1.png"); firma = self.antiguo("irokai/irokai-irokai-2.png")
        for p, donde in ((letra, "1000,600 1500,800"), (firma, "300,1300 420,1340")):
            subprocess.run([MAGICK, str(p), "-fill", "white", "-draw", f"rectangle {donde}", str(p)], check=True)
        self.assertEqual(self.generar("--renovar").stdout.split(), ["irokai/irokai-irokai-1.png"])

    def test_enlace_intacto(self):
        """Un enlace a una imagen de otro sitio no se cambia por un archivo."""
        p = self.antiguo("calma/irokai-calma-1.png"); fuera = self.d / "fuera.png"; p.rename(fuera); p.symlink_to(fuera)
        self.generar("--renovar"); self.assertTrue(p.is_symlink())


class Migracion(unittest.TestCase):
    """renovar_originales: una sola vez, limpia las copias del que cambia y vuelve a enseñar el que está puesto."""
    def correr(self, puestos, lista="calma/irokai-calma-1.png", veces=1, sale=0):
        d = Path(tempfile.mkdtemp(prefix="irokai-mig-")); self.addCleanup(shutil.rmtree, d)
        for x in ("w/calma", "s", "c/pantalla/calma", "c/miniaturas/calma", "h/originales"): (d / x).mkdir(parents=True)
        for x in ("w/calma/irokai-calma-1.png", "w/calma/mia.png", "c/pantalla/calma/irokai-calma-1.png", "c/pantalla/calma/mia.png", "c/miniaturas/calma/irokai-calma-1.png.jpg"): (d / x).write_text("x")
        (d / "h/originales/generar.py").write_text(f"import sys\nif {lista!r}: print({lista!r})\nsys.exit({sale})\n")
        (d / "s/fondo-pantallas.json").write_text(puestos.replace("W/", f"{d}/w/")); (d / "s/estilo").write_text("noche")
        guion = f"""STATE={d}/s CACHE={d}/c WALLS={d}/w USERCFG={d}/s; ESTETICA_AUTO=si
        . "{R}/lib/irokai/52-animated.sh"; . "{R}/lib/irokai/50-wallpaper.sh"; SHARE={d}/h
        shell_vivo() {{ return 0; }}; sleep() {{ :; }}; wallpaper_set() {{ echo "poner $1 $2" >> {d}/log; }}; sincronizar_pantalla() {{ echo sincronizar >> {d}/log; }}
        a_pantalla() {{ echo "copia:$1"; }}
        for _ in $(seq {veces}); do renovar_originales; done"""
        r = subprocess.run(["bash", "-c", guion], capture_output=True, text=True); self.assertEqual(r.stderr, "")
        log = (d / "log").read_text().replace(f"{d}/w/", "W/").splitlines() if (d / "log").exists() else []
        return d, [x.strip() for x in log]

    def test_el_puesto_se_vuelve_a_pintar(self):
        d, log = self.correr('{"todas": "W/calma/irokai-calma-1.png", "pantallas": {"DP-2": "W/calma/mia.png"}}', veces=2)
        f = "W/calma/irokai-calma-1.png"; m = "W/calma/mia.png"
        self.assertEqual(log, [f"poner {f}", f"poner copia:{f}", f"poner {m} DP-2", f"poner copia:{m} DP-2", "sincronizar"])
        self.assertFalse((d / "c/pantalla/calma/irokai-calma-1.png").exists()); self.assertFalse((d / "c/miniaturas/calma/irokai-calma-1.png.jpg").exists())
        self.assertTrue((d / "c/pantalla/calma/mia.png").exists())
        self.assertEqual((d / "s/estilo-forzado").read_text(), "noche")      # la estética que tenías se queda

    def test_si_no_esta_puesto_no_se_toca(self):
        d, log = self.correr('{"todas": "W/calma/mia.png", "pantallas": {}}')
        self.assertEqual(log, ["sincronizar"]); self.assertFalse((d / "s/estilo-forzado").exists())

    def test_solo_en_otra_pantalla(self):
        _, log = self.correr('{"todas": "W/calma/mia.png", "pantallas": {"DP-2": "W/calma/irokai-calma-1.png"}}')
        self.assertEqual(len(log), 3); self.assertTrue(all(x.endswith("DP-2") for x in log[:2]))

    def test_si_falla_se_repite_otro_dia(self):
        d, log = self.correr("{}", lista="", sale=1)
        self.assertEqual(log, []); self.assertFalse((d / "s/fondos-originales").exists())

    def test_va_en_la_actualizacion(self):
        s = re.search(r"(?ms)^post_actualizar\(\) \{.*?^\}", (R / "lib/irokai/91-updates.sh").read_text(encoding="utf-8")).group(0)
        self.assertIn("renovar_originales", s)


@unittest.skipUnless(shutil.which("ffmpeg"), "sin ffmpeg")
class Bucle(unittest.TestCase):
    """The step from the last frame to the first must look like any other step (the rain on the window once jumped there)."""

    def test_sin_saltos(self):
        W, H = 480, 270; n = W * H
        for v in sorted((R / "share/originales/animados").glob("*.mp4")):
            with self.subTest(v.name):
                d = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", v, "-vf", f"scale={W}:{H},format=gray", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
                self.assertEqual(len(d), 240 * n)
                f = lambda i: d[i * n:(i + 1) * n]
                paso = lambda a, b: (sum((x - y) ** 2 for x, y in zip(f(a), f(b))) / n) ** .5
                normales = [paso(i, i + 1) for i in (0, 1, 60, 120, 180, 237, 238)]
                self.assertLess(paso(239, 0), 1.35 * max(normales) + .8)


if __name__ == "__main__":
    unittest.main()
