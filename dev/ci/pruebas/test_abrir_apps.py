"""Lo que se abre desde el lanzador y el dock: con el entorno de la sesión (no el del shell) y en terminal si la app lo pide."""
import os, re, subprocess, unittest
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
def leer(*p):
    with open(os.path.join(REPO, *p), encoding="utf-8") as f: return f.read()

class AbrirApps(unittest.TestCase):
    def test_todo_pasa_por_lanzar(self):
        for d, _, fs in os.walk(os.path.join(REPO, "shell")):
            for f in fs:
                if f.endswith((".qml", ".js")):
                    self.assertNotRegex(re.sub(r"//.*", "", leer(d, f)), r"\.execute\(\)", f)

    def test_lo_que_pone_el_arranque_se_quita(self):
        apps, trozo = leer("shell", "servicios", "Apps.qml"), leer("bin", "irokai").split("_noctalia|_escritorio)")[1].split("fallos=0")[0]
        puestas = set(re.findall(r"\b((?:__EGL|QSG|MALLOC|IROKAI)_[A-Z_]+)=", trozo)) - {"IROKAI_HOME"}
        self.assertIn("MALLOC_CONF", puestas)
        for v in puestas: self.assertRegex(apps, r"\b%s:" % v)

    def test_guarda_lo_de_la_sesion(self):
        linea = re.search(r"export (IROKAI_EGL_SESION=.*\\\n.*?)   #", leer("bin", "irokai")).group(0)
        def con(**e):
            return subprocess.run(["bash", "-c", linea + '\necho "$IROKAI_EGL_SESION|$IROKAI_BUCLE_SESION"'], env={"PATH": os.environ["PATH"], **e}, capture_output=True, text=True).stdout.strip()
        self.assertEqual(con(), "|")
        self.assertEqual(con(__EGL_VENDOR_LIBRARY_FILENAMES="nv:mesa"), "nv:mesa|")
        self.assertEqual(con(__EGL_VENDOR_LIBRARY_FILENAMES="mesa", IROKAI_EGL_SESION="nv:mesa", QSG_RENDER_LOOP="threaded", IROKAI_BUCLE_SESION=""), "nv:mesa|")

    def test_terminal(self):
        self.assertIn('app.runInTerminal ? [Irokai.bin, "_terminal", "-e"]', leer("shell", "servicios", "Apps.qml"))

if __name__ == "__main__": unittest.main()
