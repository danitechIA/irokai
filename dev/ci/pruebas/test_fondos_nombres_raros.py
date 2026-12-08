"""Fondos con nombres y archivos venenosos (auditoría de robustez, 05/12/2026): espacios, comillas, emoji, saltos de línea,
«$(…)», guion delante, vacíos, rotos, enlaces rotos y en bucle. La lista no se cae, no ejecuta nada, se salta los vacíos y
los enlaces rotos, y los nombres no empiezan por espacio."""
import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
PNG = bytes.fromhex("89504e470d0a1a0a0000000d4948445200000001000000010806000000"
                    "1f15c4890000000d49444154789c6360000002000154a24f5d0000000049454e44ae426082")


class FondosNombresRaros(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-veneno-"); self.w = os.path.join(self.t, "w"); os.makedirs(self.w)
        for n in ["con espacio.png", "comilla'simple.png", 'comilla"doble.png', "emoji🌸.png", "salto\nlinea.png", "-guion.png",
                  "dolar$(touch PWN).png", "ñandú.JPG"]:
            open(os.path.join(self.w, n), "wb").write(PNG)
        open(os.path.join(self.w, "vacio.png"), "wb").close()
        open(os.path.join(self.w, "roto.jpg"), "wb").write(os.urandom(500))
        os.symlink("noexiste.png", os.path.join(self.w, "enlace-roto.png")); os.symlink(".", os.path.join(self.w, "bucle"))

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def test_lista(self):
        env = dict(os.environ, HOME=self.t, XDG_CONFIG_HOME=os.path.join(self.t, "cfg"))
        r = subprocess.run(["python3", str(R / "share/fondos_lista.py"), self.w, os.path.join(self.t, "mini"), ""],
                           capture_output=True, text=True, timeout=30, cwd=self.t, env=env)
        self.assertEqual(r.returncode, 0, r.stderr)
        f = json.loads(r.stdout)["fondos"]
        nombres = {os.path.basename(x["o"]) for x in f}
        self.assertNotIn("vacio.png", nombres); self.assertNotIn("enlace-roto.png", nombres)
        self.assertIn("salto\nlinea.png", nombres); self.assertIn("dolar$(touch PWN).png", nombres)
        self.assertTrue(all(not x["n"].startswith(" ") for x in f), [x["n"] for x in f])
        self.assertFalse(os.path.exists(os.path.join(self.t, "PWN"))); self.assertFalse(os.path.exists(os.path.join(self.w, "PWN")))

    def test_estado_danado(self):
        # favoritos con bytes que no son UTF-8 y colores.json que no es un objeto: antes la lista se caía y el selector salía vacío
        cfg = os.path.join(self.t, "cfg", "irokai"); os.makedirs(cfg)
        open(os.path.join(cfg, "fondos-favoritos"), "wb").write(os.urandom(700))
        os.makedirs(os.path.join(self.t, ".cache/irokai")); open(os.path.join(self.t, ".cache/irokai/colores.json"), "w").write("[1, 2]")
        env = dict(os.environ, HOME=self.t, XDG_CONFIG_HOME=os.path.join(self.t, "cfg"))
        r = subprocess.run(["python3", str(R / "share/fondos_lista.py"), self.w, os.path.join(self.t, "mini"), ""],
                           capture_output=True, text=True, timeout=30, env=env)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertGreater(len(json.loads(r.stdout)["fondos"]), 5)


class EstadoDanadoShell(unittest.TestCase):
    """El tiempo y el fondo con sus archivos dañados (auditoría de robustez): «undefined°» en Hoy y escritorio negro."""
    def test_tiempo_valida(self):
        t = (R / "shell/servicios/Tiempo.qml").read_text(encoding="utf-8")
        self.assertIn("function valido(d)", t)
        self.assertIn("if (!raiz.valido(d)) { raiz.actualizar(); return }", t)

    def test_fondo_ruta_valida_y_respaldo(self):
        f = (R / "shell/servicios/Fondo.qml").read_text(encoding="utf-8")
        self.assertIn("raiz.rutaValida(r)", f); self.assertIn("raiz.rutaValida(j.todas)", f)
        self.assertIn("visible: !raiz.arriba || raiz.arriba.status !== Image.Ready", (R / "shell/modulos/fondo/Fundido.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
