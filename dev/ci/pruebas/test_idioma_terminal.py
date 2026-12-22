"""El instalador, el desinstalador y sus ayudantes hablan inglés fuera de los sistemas en español (share/idioma.sh)."""
import os, re, subprocess, sys, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
TABLA = RAIZ / "share/idiomas/terminal-en.tsv"
ARCHIVOS = ["install.sh", "uninstall.sh", "share/compatible.sh", "share/distro.sh", "bin/irokai-japones", "bin/irokai-demo"]
LLAMADA = re.compile(r'(?<![\w-])(?:ok|aviso|paso|pregunta|pregunta_no|bien|ojo|grave|di|t) "((?:[^"\\]|\\.)*)"((?: "(?:[^"\\]|\\.)*")*)')


def tabla():
    return dict(l.split("\t") for l in TABLA.read_text(encoding="utf-8").splitlines() if l)


def sh(guion, casa="/nada", **e):
    return subprocess.run(["bash", "-c", f'source "{RAIZ}/share/idioma.sh"; {guion}'], capture_output=True, text=True,
                          env={"PATH": os.environ["PATH"], "HOME": casa, **e})


class IdiomaTerminal(unittest.TestCase):
    def test_todo_texto_tiene_traduccion(self):
        m = tabla(); faltan = []
        for f in ARCHIVOS:
            for k, _ in LLAMADA.findall((RAIZ / f).read_text(encoding="utf-8")):
                k = k.replace('\\"', '"')
                if re.search("[a-záéíóú]", k) and k not in m: faltan.append((f, k))
        self.assertEqual(faltan, [])

    def test_mismos_huecos(self):
        for es, en in tabla().items():
            with self.subTest(es=es): self.assertEqual(es.count("{}"), en.count("{}"))

    def test_avisos_y_errores_de_la_cli(self):
        r = subprocess.run([sys.executable, str(RAIZ / "dev/textos_cli.py"), "faltan"], capture_output=True, text=True)
        self.assertEqual([l for l in r.stdout.splitlines() if not re.match("[Uu]so: ", l)], [], r.stderr)

    def test_frase_con_datos_dentro(self):
        for es, en in (("Espacio libre: 15 GB", "Free space: 15 GB"), ("Modo juego", "game mode"), ("Modo normal", "Normal mode"), ("Uso: irokai volver", "Usage: irokai volver"),
                       ("No existe el perfil «a b». Mira: irokai perfil lista", "There is no profile called “a b”. See: irokai perfil lista"), ("Algo mío", "Algo mío")):
            with self.subTest(es=es):
                r = sh('t "$X"', LANG="en_US.UTF-8", X=es); self.assertEqual((r.stdout, r.stderr), (en, ""))
                self.assertEqual(sh('t "$X"', LANG="es_ES.UTF-8", X=es).stdout, es)

    def test_las_ordenes_contestan_en_su_idioma(self):
        """El diagnóstico, reparar, los perfiles… contestaban en español con el sistema en inglés (22/12/2026). Fuera de una terminal, sin códigos de color."""
        with tempfile.TemporaryDirectory() as h:
            for l, dice in (("es_ES.UTF-8", "Sonidos desactivados"), ("en_US.UTF-8", "Sounds off")):
                r = subprocess.run(["bash", str(RAIZ / "bin/irokai"), "sonidos", "no"], capture_output=True, text=True, timeout=30,
                                   env={"PATH": os.environ["PATH"], "HOME": h, "LANG": l, "IROKAI_PRUEBAS": "1"})
                self.assertIn(dice, r.stdout, r.stderr); self.assertNotIn("\x1b", r.stdout)

    def funciones(self, guion, entrada="", lang="en_US.UTF-8"):
        """Runs si_o_no / acepta / menu exactly as they are written in bin/irokai and 20-picker.sh."""
        b = (RAIZ / "bin/irokai").read_text(encoding="utf-8")
        trozo = b[b.index("L()       {"):b.index("# Notifications go through")]
        m = (RAIZ / "lib/irokai/20-picker.sh").read_text(encoding="utf-8"); m = m[m.index("menu() {"):]
        return subprocess.run(["bash", "-c", f'source "{RAIZ}/share/idioma.sh"; c_g= c_r=; {trozo}\n{m}\n{guion}'], input=entrada, capture_output=True, text=True,
                              env={"PATH": os.environ["PATH"], "HOME": "/nada", "LANG": lang}).stdout

    def test_si_o_no(self):
        """«y» no valía como sí al subir un escritorio, y las preguntas salían en español (22/12/2026)."""
        for defecto, resp, sale in (("n", "\n", "no"), ("s", "\n", "si"), ("n", "y\n", "si"), ("n", "s\n", "si"), ("s", "n\n", "no"), ("n", "", "no"), ("s", "", "si"), ("n", "x\n", "no")):
            with self.subTest(d=defecto, r=resp):
                self.assertEqual(self.funciones(f'si_o_no "¿Seguir?" {defecto} && echo si || echo no', resp).strip(), sale)

    def test_aceptar_en_su_idioma(self):
        for l, resp, sale in (("en_US.UTF-8", "accept", "1"), ("en_US.UTF-8", "I accept", "1"), ("es_ES.UTF-8", "acepto", "1"), ("es_ES.UTF-8", "accept", "0"), ("en_US.UTF-8", "yes", "0"), ("en_US.UTF-8", "", "0")):
            with self.subTest(l=l, r=resp): self.assertIn(sale, self.funciones("acepta && echo 1 || echo 0", resp + "\n", l).split())

    def test_los_avisos_que_se_aceptan_estan_en_ingles(self):
        t = "".join((RAIZ / f"lib/irokai/{f}").read_text(encoding="utf-8") for f in ("40-looks.sh", "70-devices.sh"))
        self.assertEqual(len(re.findall(r"^\$\{c_a\}⚠ Antes de", t, re.M)), 3); self.assertEqual(len(re.findall(r"^\$\{c_a\}⚠ Before", t, re.M)), 3)
        self.assertEqual(t.count("acepta || return 0"), 3)

    def test_menu_devuelve_la_opcion_original(self):
        """Se lee en inglés, pero lo que decide el «case» es la línea en español."""
        g = """elegir() { sed -n 2p | tee /dev/stderr; }; printf '%s\\n' "Modo ahorro de batería" "Sonidos on/off" "Guía" | menu "Tiempo" """
        self.assertEqual(self.funciones(g).strip(), "Sonidos on/off")
        self.assertEqual(self.funciones(g.replace("sed -n 2p", "sed -n 3p"), lang="es_ES.UTF-8").strip(), "Guía")

    def test_ninguna_pregunta_a_pelo(self):
        for f in [RAIZ / "bin/irokai", *(RAIZ / "lib/irokai").glob("*.sh")]:
            for l in f.read_text(encoding="utf-8").splitlines():
                for q in re.findall(r'read -rp "([^"]*)', l.replace("[Enter] ", "")): self.assertNotRegex(q, r"[a-záéíóú]{3}", f"{f.name}: {l.strip()[:120]}")

    def test_ayuda_con_las_mismas_ordenes(self):
        def ordenes(l):
            r = subprocess.run(["bash", str(RAIZ / "bin/irokai"), "ayuda"], capture_output=True, text=True, env={"PATH": os.environ["PATH"], "HOME": "/nada", "LANG": l, "IROKAI_PRUEBAS": "1"}).stdout
            return re.findall(r"irokai [a-zñ-]+", re.sub(r"\x1b\[[0-9;]*m", "", r))
        self.assertGreater(len(ordenes("es_ES.UTF-8")), 35); self.assertEqual(ordenes("es_ES.UTF-8"), ordenes("en_US.UTF-8"))

    def test_nada_sobra(self):
        sys.path.insert(0, str(RAIZ / "dev")); import textos_cli
        palabras = {"juego", "ahorro", "claro", "oscuro", "equilibrado", "rendimiento", "alto", "ligero", "normal"}     # datos que se traducen dentro de otra frase
        todo = "".join((RAIZ / f).read_text(encoding="utf-8") for f in [*ARCHIVOS, "bin/irokai", "lib/irokai/10-desktop.sh", "lib/irokai/60-modes.sh", "lib/irokai/92-misc.sh", "lib/irokai/72-settings.sh", "lib/irokai/40-looks.sh", "share/bajar_fondo.py", "share/apps_color.py"]).replace('\\"', '"') + "\n".join([*textos_cli.textos(), *palabras, *(p.read_text(encoding="utf-8") for p in (RAIZ / "share/estilos").glob("*.conf"))])
        todo = todo + (RAIZ / "share/salidas.py").read_text(encoding="utf-8") if isinstance(todo, str) else set(todo) | set(re.findall(r'"([^"\n]+)"', (RAIZ / "share/salidas.py").read_text(encoding="utf-8")))      # (sway and niri: textos())
        self.assertEqual([k for k in tabla() if k not in todo], [])

    def test_idioma_del_sistema(self):
        for e, esperado in (({"LANG": "es_ES.UTF-8"}, "es"), ({"LANG": "en_US.UTF-8"}, "en"), ({"LANG": "de_DE.UTF-8"}, "en"), ({}, "es"),
                            ({"LANG": "C.UTF-8"}, "es"), ({"LANG": "es_ES.UTF-8", "LC_ALL": "en_GB.UTF-8"}, "en"), ({"LANG": "est_EE.UTF-8"}, "en")):
            with self.subTest(e=e): self.assertEqual(sh("echo $IDIOMA", **e).stdout.strip(), esperado)

    def test_manda_el_ajuste_del_escritorio(self):
        with tempfile.TemporaryDirectory() as h:
            os.makedirs(f"{h}/.config/irokai"); Path(f"{h}/.config/irokai/shell.json").write_text('{"idioma": "en"}')
            self.assertEqual(sh("echo $IDIOMA", h, LANG="es_ES.UTF-8").stdout.strip(), "en")

    def test_huecos_con_texto_raro(self):
        r = sh("t 'guardada en {}' '/a & {} \\1/b'; echo; t 'no existe {} y {}' 1 2; echo; t ''", LANG="en_US.UTF-8")
        self.assertEqual(r.stdout.splitlines(), ["saved in /a & {} \\1/b", "no existe 1 y 2"]); self.assertEqual(r.stderr, "")

    def test_desinstalador_pregunta_en_ingles(self):
        with tempfile.TemporaryDirectory() as h:
            r = subprocess.run(["bash", str(RAIZ / "uninstall.sh")], input="n\n", capture_output=True, text=True,
                               env={"PATH": "/usr/bin:/bin", "HOME": h, "LANG": "en_US.UTF-8"})
            self.assertEqual((r.returncode, r.stderr), (0, ""))

    def test_la_copia_no_miente(self):
        t = (RAIZ / "install.sh").read_text(encoding="utf-8")
        self.assertIn('rm -f "$COPIA"; aviso', t)
        for f in ("uwsm", "mpv", "sway", "niri", "labwc", "autostart"): self.assertRegex(t, rf"QUE=\(\); for f in [^;]*\b{f}\b")


class ValoresDelEstado(unittest.TestCase):
    """«irokai estado» en inglés: también los valores (decía «Sounds: si» y «Screens: ambas»)."""
    def test_cada_valor_tiene_traduccion(self):
        r = Path(__file__).resolve().parents[3]
        t = dict(l.split("\t", 1) for l in (r / "share/idiomas/terminal-en.tsv").read_text(encoding="utf-8").splitlines() if "\t" in l)
        for v in "si no todo normal juego ahorro ambas externa portatil espejo activado desactivado auto fluida suave rapida rebote dramatica minima".split():
            self.assertIn(v, t)
        m = (r / "lib/irokai/92-misc.sh").read_text(encoding="utf-8")
        for x in ('fila "Pantallas" "$(L ', 'fila "Animaciones" "$(L ', '$(L "$SONIDOS")', 'activos: $(L "$e")'):
            self.assertIn(x, m)


class Pantallas(unittest.TestCase):
    def test_menu_y_estado(self):
        """El menú sale traducido y la opción elegida se reconoce por su sitio, no por sus palabras (en inglés no hacía nada)."""
        import tempfile, stat
        for lang, elige, estado in (("es_ES.UTF-8", "Externa arriba", "modo: ambas"), ("en_US.UTF-8", "External above", "mode: both")):
            with tempfile.TemporaryDirectory() as h:
                b = Path(h, "bin"); b.mkdir(); Path(h, ".config/hypr/config").mkdir(parents=True); Path(h, "sys").mkdir()
                for n, c in (("hyprctl", "case \"$1\" in monitors) echo '[]';; *) echo ok;; esac"), ("fzf", f"grep -x '{elige}'"), ("notify-send", ":")):
                    (b / n).write_text("#!/bin/sh\n" + c + "\n"); (b / n).chmod(0o755)
                e = {"HOME": h, "PATH": f"{b}:/usr/bin:/bin", "LANG": lang, "HYPRLAND_INSTANCE_SIGNATURE": "x", "IROKAI_SYS": h + "/sys"}
                o = lambda *a: subprocess.run(["bash", str(RAIZ / "bin/pantallas"), *a], env=e, capture_output=True, text=True, timeout=30)
                self.assertTrue(o("estado").stdout.startswith(estado), o("estado").stdout)
                r = o("menu"); self.assertEqual(Path(h, ".config/hypr/.posicion-pantalla").read_text().strip(), "arriba", r.stderr)


if __name__ == "__main__":
    unittest.main()
