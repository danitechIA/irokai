"""Interfaz en inglés: el diccionario cuadra con el código, lo que dibujan las tablas sale traducido y el español
no cambia. Si falla test_todo_traducido: `dev/idioma.py faltan`, añadir la frase a share/idiomas/en.json."""
import json, re, shutil, subprocess, sys, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
AQUI = Path(__file__).resolve().parent
DIC = json.loads((R / "share/idiomas/en.json").read_text(encoding="utf-8"))
ESPANOL = re.compile(r"[áéíóúñ¿¡«]|\b(de|la|el|los|las|con|para|del|una|por)\b")
NOMBRES = {"Rosé Pine", "Shōnen"}


def traducir(textos, *modo):
    r = subprocess.run(["node", str(AQUI / "idioma.js"), *modo], input=json.dumps(textos), capture_output=True, text=True, timeout=30)
    if r.returncode: raise AssertionError(r.stderr)
    return dict(json.loads(r.stdout))


class Diccionario(unittest.TestCase):
    def test_entradas(self):
        for k, v in DIC.items():
            self.assertTrue(k and v, k)
            self.assertEqual(k.count("{}"), v.count("{}"), k)
            for f in (lambda s: len(s) - len(s.lstrip()), lambda s: len(s) - len(s.rstrip())):
                self.assertEqual(f(k), f(v), f"espacios distintos: {k!r} → {v!r}")
            self.assertNotEqual(k.replace("{}", "").strip(" ·:,."), "", f"patrón que coincide con todo: {k!r}")

    def test_sin_envolver_dos_veces(self):
        for p in (R / "shell").rglob("*.qml"):
            t = p.read_text(encoding="utf-8")
            self.assertNotIn("Idioma.t(Idioma.t(", t, p.name)
            if p.parent.name != "nucleo" and re.search(r"\bIdioma\.", t):
                self.assertRegex(t, r'import "[./]*nucleo"', p.name)

    def test_ajuste(self):
        self.assertRegex((R / "shell/nucleo/Esquema.js").read_text(encoding="utf-8"), r'k: "idioma"')
        self.assertIn("singleton Idioma", (R / "shell/nucleo/qmldir").read_text(encoding="utf-8"))

    def test_inicio_de_sesion(self):
        self.assertIn("/usr/share/irokai-greeter/share/idiomas/en.json", (R / "share/inicio-sesion/instalar.sh").read_text(encoding="utf-8"))

    def test_nada_visible_sin_traducir(self):
        r = subprocess.run([sys.executable, str(R / "dev/idioma.py"), "faltan"], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        # frases enteras (con espacios); los trozos y las palabras de búsqueda no cuentan
        malas = [(f, s) for s, f in json.loads(r.stdout).items()
                 if s == s.strip() and not s.endswith("«") and s[0].isupper() and " " in s and ESPANOL.search(s)]
        self.assertEqual(malas, [])


    def test_palabras_sueltas(self):
        """«Todos» o «Salir» no tienen espacios ni tildes y nadie los echaba en falta"""
        malas = {(p.name, m) for p in (R / "shell").rglob("*.qml")
                 for m in re.findall(r'Idioma\.t\("((?:[^"\\]|\\.)*)"\)', p.read_text(encoding="utf-8"))
                 if re.search(r"[a-zá-ú]", m) and json.loads(f'"{m}"') not in DIC}
        self.assertEqual(malas, set())

    def test_paletas(self):
        PROPIOS = {"Ayu", "Café", "Catppuccin", "Dracula", "Eldritch", "Everforest", "Gruvbox", "Kanagawa", "Matrix", "Noctalia", "Nord",
                   "One Dark", "Rosé Pine", "Sakura", "Tokyo Night"}
        nombres = {json.loads(p.read_text(encoding="utf-8")).get("nombre", p.stem) for p in (R / "share/temas").glob("*.json")}
        self.assertEqual(nombres - PROPIOS - set(DIC), set())


@unittest.skipIf(shutil.which("node") is None, "sin node")
class Traduccion(unittest.TestCase):
    def test_todo_traducido(self):
        r = subprocess.run(["node", str(AQUI / "centro_filas.js"), "--textos"], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        t = traducir(json.loads(r.stdout))
        self.assertGreater(len(t), 800)
        self.assertEqual({a: b for a, b in t.items() if ESPANOL.search(b) and b not in NOMBRES}, {})

    def test_esteticas_y_atajos(self):
        v = [m for p in (R / "share/estilos").glob("*.conf")
             for m in re.findall(r'^(?:NOMBRE|DESCRIPCION)="(.*)"', p.read_text(encoding="utf-8"), re.M)]
        a = subprocess.run([sys.executable, str(R / "share/atajos.py"), "--json", str(R / "config/hypr/irokai-atajos.lua")],
                           capture_output=True, text=True, timeout=30)
        for x in json.loads(a.stdout): v += [x["d"], x["c"]]
        b = subprocess.run([sys.executable, "-c", "import sys, json; sys.path.insert(0, sys.argv[1]); import compositores as C; print(json.dumps([x[3] for x in C.ATAJOS]))",
                            str(R / "share")], capture_output=True, text=True, timeout=30, check=True)
        otros = json.loads(b.stdout); v += otros                       # los de niri, sway, labwc y Wayfire
        self.assertEqual([x for x in otros if x not in DIC and x != "Emojis"], [])
        malas = {a: b for a, b in traducir(v).items() if ESPANOL.search(b) and b not in NOMBRES and ".corazón" not in b}
        self.assertEqual(malas, {})

    def test_compuestos(self):
        t = traducir(["Pantalla 2", "ASPECTO 美", "PUESTO 3", "30 MB · 󰈸 impacto alto · El sonido del ordenador. Sin esto no se oye nada.",
                      "Luna · Mi canción", "archivo.txt", "", "faltan 3 días"])
        self.assertEqual(t["Pantalla 2"], "Display 2")
        self.assertEqual(t["ASPECTO 美"], "APPEARANCE 美")
        self.assertEqual(t["30 MB · 󰈸 impacto alto · El sonido del ordenador. Sin esto no se oye nada."],
                         "30 MB · 󰈸 high impact · The computer's sound. Without it you hear nothing.")
        self.assertEqual(t["Luna · Mi canción"], "Luna · Mi canción")      # lo tuyo no se toca
        self.assertEqual(t["archivo.txt"], "archivo.txt")
        self.assertIn("left", t["faltan 3 días"])

    def test_por_partes(self):
        casos = {"󰐃 Fijado · hace 5 min · 3 líneas · 1200 letras": "󰐃 Pinned · 5 min ago · 3 lines · 1200 characters",
                 "ayer 18:40 · imagen": "yesterday 18:40 · picture", "4 dic": "4 Dec", "12 min": "12 min ago",
                 "54 % · quedan 2 h 5 min · salud 71 % (dura menos que nueva)": "54 % · 2 h 5 min left · health 71 % (lasts less than when new)",
                 "80 % · llena en 40 min": "80 % · full in 40 min"}
        self.assertEqual(traducir(list(casos), "--partes"), casos)


if __name__ == "__main__": unittest.main()
