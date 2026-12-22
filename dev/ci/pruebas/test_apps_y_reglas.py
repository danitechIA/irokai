"""Apps predeterminadas (share/predeterminadas.py) y cómo se abre cada app (share/reglas_ventanas.py), en una casa falsa."""
import json, os, re, shutil, stat, subprocess, sys, tempfile, unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]


class Predeterminadas(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.t = Path(t.name)
        self.apps = self.t / "datos/applications"; self.apps.mkdir(parents=True); (self.t / "bin").mkdir()
        # xdg-mime de mentira: guarda en un archivo por tipo
        x = self.t / "bin/xdg-mime"
        x.write_text('#!/bin/sh\nd="$HOME/mime"; mkdir -p "$d"\nif [ "$1" = query ]; then cat "$d/$(echo "$3" | tr / _)" 2>/dev/null; exit 0; fi\n'
                     'shift; app=$1; shift; for t; do echo "$app" > "$d/$(echo "$t" | tr / _)"; done\n')
        x.chmod(x.stat().st_mode | stat.S_IXUSR)
        self.app("ver", "Visor", "image/png;image/jpeg;")
        self.app("ver-otra", "Visor", "image/png;")
        self.app("okpdf", "Lector", "application/pdf;", "NoDisplay=true\n")
        self.app("ok", "Lector", "")
        self.app("ayudante", "Ayudante", "application/pdf;", "NoDisplay=true\n")
        self.app("quitada", "Quitada", "application/pdf;", "Hidden=true\n")
        self.app("solo", "Sencillo", "application/pdf;", "\n[Desktop Action x]\nName=Otra cosa\n")

    def app(self, id_, nombre, tipos, mas=""):
        (self.apps / f"{id_}.desktop").write_text(f"[Desktop Entry]\nType=Application\nName={nombre}\nExec=x\nMimeType={tipos}\n{mas}")

    def orden(self, *a):
        env = {"HOME": str(self.t), "PATH": f"{self.t}/bin:/usr/bin:/bin", "XDG_DATA_HOME": str(self.t / "datos"), "XDG_DATA_DIRS": str(self.t / "nada"), "LANG": "es_ES.UTF-8"}
        return subprocess.run([sys.executable, str(REPO / "share/predeterminadas.py"), *a], capture_output=True, text=True, env=env)

    def lista(self):
        return {e["id"]: e for e in json.loads(self.orden("listar").stdout)}

    def test_lista_sin_repetidas_ni_ayudantes(self):
        l = self.lista()
        self.assertEqual([o[1] for o in l["imagenes"]["opciones"]], ["Visor"])
        nombres = [o[1] for o in l["pdf"]["opciones"]]
        self.assertNotIn("Ayudante", nombres); self.assertNotIn("Quitada", nombres); self.assertNotIn("Otra cosa", nombres)
        self.assertEqual(nombres, ["Lector", "Sencillo"])                    # la oculta que es puerta de una app del menú, sí
        self.assertNotIn("video", l)                                          # sin apps para eso no sale la fila

    def test_poner_solo_los_tipos_que_la_app_abre(self):
        self.assertEqual(self.orden("poner", "imagenes", "ver.desktop").returncode, 0)
        self.assertEqual(sorted(p.name for p in (self.t / "mime").iterdir()), ["image_jpeg", "image_png"])
        self.assertEqual(self.lista()["imagenes"]["actual"], "ver.desktop")

    def test_rechaza_lo_que_no_vale(self):
        for a in (("imagenes", "../ver.desktop"), ("imagenes", "noexiste.desktop"), ("imagenes", "solo.desktop"), ("cosas", "ver.desktop")):
            r = self.orden("poner", *a)
            self.assertNotEqual(r.returncode, 0, a); self.assertNotIn("Traceback", r.stderr)


class Terminal(Predeterminadas):
    """La terminal elegida: se guarda en xdg-terminals.list y «irokai _terminal» sabe pedirle lo mismo a cada una."""
    def setUp(self):
        super().setUp()
        for a in ("bash", "sed", "cat", "env", "basename", "dirname", "readlink", "mkdir", "python3", "tr", "grep", "awk", "date", "head", "sh"):
            if shutil.which(a): (self.t / "bin" / a).symlink_to(shutil.which(a))
        self.app("kitty", "kitty", ""); self.app("foot", "Foot", ""); self.app("org.kde.konsole", "Konsole", "")

    def programa(self, *ns):
        for n in ns:
            p = self.t / "bin" / n; p.write_text(f'#!/bin/sh\necho "{n}" "$@"\n'); p.chmod(0o755)

    def abrir(self, *a):
        guion = (f'CFG="$HOME/.config"; SHARE="{REPO}/share"; SIN_NVIDIA="env -u X"; tiene() {{ command -v "$1" >/dev/null 2>&1; }}; die() {{ echo "✘ $*" >&2; exit 1; }}\n'
                 f'escritorio_nvidia() {{ return 1; }}; . "{REPO}/lib/irokai/12-terminal.sh"; abrir_terminal "$@"')
        r = subprocess.run(["bash", "-c", guion, "_", *a], capture_output=True, text=True, env={"HOME": str(self.t), "PATH": str(self.t / "bin")})
        return r.stdout.strip() or r.stderr.strip()

    def test_elegir_y_conservar_las_otras(self):
        self.assertEqual(self.lista()["terminal"]["actual"], "kitty.desktop")
        l = self.t / ".config/xdg-terminals.list"; l.parent.mkdir(); l.write_text("otra.desktop\nkitty.desktop\n")
        self.assertEqual(self.orden("poner", "terminal", "foot.desktop").returncode, 0)
        self.assertEqual(l.read_text(), "foot.desktop\notra.desktop\nkitty.desktop\n")
        self.assertEqual(self.lista()["terminal"]["actual"], "foot.desktop")
        self.assertNotEqual(self.orden("poner", "terminal", "ver.desktop").returncode, 0)

    def test_cada_una_con_lo_suyo(self):
        pedir = ("--clase", "c", "--titulo", "Un título", "--mantener", "-e", "ls", "-l")
        l = self.t / ".config/xdg-terminals.list"; l.parent.mkdir()
        for app, prog, sale in (("kitty", "kitty", "kitty --class c --title Un título --hold ls -l"), ("foot", "foot", "foot --app-id c --title Un título --hold ls -l"),
                                ("Alacritty", "alacritty", "alacritty --class c --title Un título --hold -e ls -l"),
                                ("com.mitchellh.ghostty", "ghostty", "ghostty --title=Un título --wait-after-command=true -e ls -l"),
                                ("org.kde.konsole", "konsole", "konsole -p tabtitle=Un título --hold -e ls -l"), ("xterm", "xterm", "xterm -class c -T Un título -hold -e ls -l")):
            with self.subTest(prog=prog):
                self.programa(prog); l.write_text(app + ".desktop\n")
                self.assertEqual(self.abrir(*pedir), sale); self.assertEqual(self.abrir(), prog)
        self.programa("wezterm"); l.write_text("org.wezfurlong.wezterm.desktop:nueva\n")
        self.assertRegex(self.abrir(*pedir), r"^wezterm start --class c -- bash -c .* _ ls -l$")

    def test_la_elegida_ya_no_esta(self):
        l = self.t / ".config/xdg-terminals.list"; l.parent.mkdir(); l.write_text("foot.desktop\n")
        self.programa("alacritty"); self.assertEqual(self.abrir(), "alacritty")

    def test_ninguna(self):
        self.assertIn("No hay ninguna terminal", self.abrir())

    def test_misma_lista_en_los_dos_sitios(self):
        sh = re.findall(r"([\w.-]+)\.desktop:", (REPO / "lib/irokai/12-terminal.sh").read_text().split("TERMINALES=(")[1].split("\n\n")[0].split(")")[0])
        py = re.search(r"TERMINALES = (\[.*\])", (REPO / "share/predeterminadas.py").read_text()).group(1)
        self.assertEqual(sh, json.loads(py))

    def test_nadie_llama_a_kitty_a_mano(self):
        for g in ("lib/irokai/*.sh", "share/applications/*.desktop", "shell/**/*.qml", "config/hypr/*.lua"):
            for p in REPO.glob(g):
                self.assertNotRegex(p.read_text(encoding="utf-8"), r'(?m)^[^#/-]*(?:Exec=|"|; |else )kitty"?,? "?-', p)


class Reglas(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.t = Path(t.name)

    def orden(self, *a):
        return subprocess.run([sys.executable, str(REPO / "share/reglas_ventanas.py"), str(self.t / "v.json"), str(self.t / "s.lua"), *a], capture_output=True, text=True)

    def lua(self): return (self.t / "s.lua").read_text(encoding="utf-8")

    def test_poner_y_quitar(self):
        self.orden("poner", "org.kde.dolphin", "abrir", "flotante"); self.orden("poner", "org.kde.dolphin", "escritorio", "3")
        self.assertIn('class = "^(org\\\\.kde\\\\.dolphin)$"', self.lua())
        self.assertIn("float = true", self.lua()); self.assertIn('workspace = "3"', self.lua())
        self.orden("quitar", "org.kde.dolphin")
        self.assertNotIn("window_rule", self.lua())

    def test_recien_anadida_no_cambia_nada(self):
        self.orden("anadir", "kitty")
        self.assertNotIn("window_rule", self.lua())
        self.assertEqual(json.loads(self.orden("listar").stdout)[0]["clase"], "kitty")

    def test_valores_malos(self):
        for a in (("abrir", "volando"), ("escritorio", "11"), ("escritorio", "x"), ("opacidad", "0"), ("opacidad", "nan"), ("nada", "1")):
            r = self.orden("poner", "a", *a)
            self.assertNotEqual(r.returncode, 0, a); self.assertNotIn("Traceback", r.stderr)
        (self.t / "v.json").write_text('{"a": {"abrir": ["x"], "escritorio": true, "opacidad": "1"}, "b": 3, "": {}}')
        self.assertEqual([(e["abrir"], e["escritorio"], e["opacidad"]) for e in json.loads(self.orden("listar").stdout)], [("normal", 0, 1)] * 2)

    def test_una_clase_rara_no_sale_de_la_cadena(self):
        self.orden("poner", 'x"]) os.exit() --\\', "abrir", "completa")
        l = next(x for x in self.lua().splitlines() if "window_rule" in x)
        cadena = re.search(r'class = "((?:[^"\\]|\\.)*)" \}, fullscreen = true \}\)$', l)
        self.assertIsNotNone(cadena, l)
        if shutil.which("Hyprland"):
            r = subprocess.run(["Hyprland", "--verify-config", "-c", str(self.t / "s.lua")], capture_output=True, text=True, timeout=30)
            self.assertIn("config ok", r.stdout + r.stderr)

    def genera(self, fin):
        subprocess.run([sys.executable, str(REPO / "share/reglas_ventanas.py"), str(self.t / "v.json"), str(self.t / f"s{fin}"), "generar"], check=True)
        return (self.t / f"s{fin}").read_text(encoding="utf-8")

    def test_en_sway_y_niri(self):
        """Hasta el 22/12/2026 esto solo existía en Hyprland."""
        for a in (("abrir", "flotante"), ("escritorio", "3"), ("opacidad", "0.9")): self.orden("poner", "org.kde.dolphin", *a)
        self.orden("poner", "mpv", "abrir", "maximizada"); self.orden("anadir", "kitty")
        s = self.genera(".conf")
        self.assertIn('for_window [app_id="^org.kde.dolphin$"] floating enable, move position center, opacity 0.9', s)
        self.assertIn('assign [class="^org.kde.dolphin$"] workspace number 3', s)
        n = self.genera(".kdl")
        self.assertIn('window-rule {\n    match app-id="^org.kde.dolphin$"\n    open-floating true\n    opacity 0.9\n}', n)
        self.assertIn("open-maximized true", n)
        for t in (s, n): self.assertNotIn("kitty", t)
        self.assertNotIn("mpv", s)                                     # en sway no hay «maximizada»

    def test_una_clase_rara_en_sway_y_niri(self):
        self.orden("poner", 'x"] exec mal; } $a #\\', "abrir", "completa")
        self.assertEqual([l for l in self.genera(".conf").splitlines() if not l.startswith("#")], [f'for_window [{q}="^x.. exec mal. . .a ..$"] fullscreen enable' for q in ("app_id", "class")])
        self.assertIn('match app-id="^x.. exec mal. . .a ..$"\n', self.genera(".kdl"))

    def test_irokai_la_carga_despues_de_las_suyas(self):
        lua = (REPO / "config/hypr/irokai.lua").read_text(encoding="utf-8")
        self.assertGreater(lua.index("config.irokai-ventanas-usuario"), lua.index('"irokai-spotify-opaco"'))
        self.assertGreater(lua.index("config.irokai-ventanas-usuario"), lua.index("config.irokai.mosaico"))


if __name__ == "__main__":
    unittest.main()
