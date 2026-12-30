"""«irokai compositor preparar»: atajos y arranque en niri, sway, labwc y Wayfire sin romper lo del usuario."""
import os, re, subprocess, sys, tempfile, unittest, unittest.mock
import xml.dom.minidom as minidom
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
GUION = RAIZ / "share/compositores.py"
MIO = {
    "niri": ("niri/config.kdl", 'input { }\nbinds {\n    Mod+T { spawn "alacritty"; }\n}\n'),
    "sway": ("sway/config", "set $mod Mod4\nbindsym $mod+Return exec foot\n"),
    "labwc": ("labwc/rc.xml", '<?xml version="1.0"?>\n<labwc_config>\n  <keyboard>\n    <keybind key="W-Return"><action name="Execute" command="foot"/></keybind>\n  </keyboard>\n</labwc_config>\n'),
    "wayfire": ("wayfire.ini", "[core]\nplugins = command autostart\n\n[command]\nbinding_terminal = <super> KEY_ENTER\ncommand_terminal = foot\n"),
}


class Config(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.cfg = Path(t.name)

    def orden(self, *a, falla=False):
        r = subprocess.run([sys.executable, str(GUION), *a], capture_output=True, text=True, timeout=20,
                           env={**os.environ, "XDG_CONFIG_HOME": str(self.cfg), "IROKAI_DE_SERIE": "/no-existe"})
        self.assertEqual(r.returncode != 0, falla, r.stderr)
        return r.stdout + r.stderr

    def test_poner_repetir_y_quitar(self):
        for c, (ruta, mio) in MIO.items():
            with self.subTest(c):
                p = self.cfg / ruta; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(mio)
                self.orden("preparar", c); uno = p.read_text()
                self.assertNotEqual(uno, mio)
                for l in mio.splitlines():
                    self.assertIn(l, uno)                                     # lo suyo sigue ahí
                self.assertEqual(p.with_name(p.name + ".antes-de-irokai").read_text(), mio)
                self.orden("preparar", c); self.assertEqual(p.read_text(), uno)      # repetir no duplica
                self.assertIn(f"{c}|", self.orden("lista"))
                self.orden("quitar", c)
                self.assertEqual(p.read_text().rstrip(), mio.rstrip())

    def test_sin_dos_barras_ni_avisos_ajenos(self):
        """niri y el sway de openSUSE abren waybar y swaync o mako; en Hyprland no se toca nada (22/12/2026)."""
        for hypr, espera in ((1, ["-x swaync|mako|dunst"] + ["-x waybar|swaync|mako|dunst"] * 2), (0, [])):
            with self.subTest(hypr=hypr):
                reg = self.cfg / f"reg{hypr}"; reg.write_text("")
                r = subprocess.run(["bash", "-c", f"""pgrep() {{ return {hypr}; }}; sleep() {{ :; }}; pkill() {{ echo "${{*:3}}" >> "{reg}"; }}
                    eval "$(sed -n '/^quitar_piezas_ajenas()/,/^}}/p' "{RAIZ}/lib/irokai/10-desktop.sh")"; quitar_piezas_ajenas; wait"""], capture_output=True, text=True, timeout=10)
                self.assertEqual(r.stderr, ""); self.assertEqual(reg.read_text().splitlines(), espera)
        self.assertIn("quitar_piezas_ajenas", (RAIZ / "bin/irokai").read_text(encoding="utf-8"))

    def test_wayfire_una_tecla_una_cosa(self):
        """Super+I abría los ajustes e invertía los colores, y Super+Esc cerraba el panel y pedía cerrar sesión (22/12/2026)."""
        mio = ("[core]\nplugins = \\\n  command \\\n  invert\n\n[command]\nbinding_logout = <super> KEY_ESC\ncommand_logout = wlogout\n"
               "repeatable_binding_vol = KEY_VOLUMEUP | <super> KEY_UP\nbinding_t = <super> KEY_ENTER\n\n[autostart]\nautostart_wf_shell = true\n")
        meta = self.cfg / "meta"; meta.mkdir()
        (meta / "invert.xml").write_text('<?xml version="1.0"?><wayfire><plugin name="invert"><option name="toggle" type="activator"><default>&lt;super&gt; KEY_I</default></option></plugin></wayfire>')
        p = self.cfg / "wayfire.ini"; p.write_text(mio)
        with unittest.mock.patch.dict(os.environ, {"WAYFIRE_PLUGIN_XML_PATH": str(meta)}):
            self.orden("preparar", "wayfire"); uno = p.read_text(); self.orden("preparar", "wayfire"); self.assertEqual(p.read_text(), uno)
        vale = [l for l in uno.splitlines() if not l.startswith("#")]
        for l in ("binding_logout = none", "repeatable_binding_vol = <super> KEY_UP", "binding_t = <super> KEY_ENTER", "toggle = none", "autostart_wf_shell = false"):
            self.assertIn(l, vale)
        pl = next(l for l in vale if l.startswith("plugins")).split()
        for x in ("command", "invert", "ipc", "ipc-rules", "wm-actions", "session-lock"):
            self.assertEqual(pl.count(x), 1, x)
        self.assertFalse([l for l in uno.splitlines() if l.startswith("#") and l.endswith("\\")])
        self.orden("quitar", "wayfire"); self.assertEqual(p.read_text(), mio)

    def test_de_serie_con_la_terminal_de_irokai(self):
        serie = self.cfg / "serie"; serie.write_text('spawn-at-startup "waybar"\nbinds {\n    Mod+T hotkey-overlay-title="Open a Terminal: alacritty" { spawn "alacritty"; }\n}\n')
        with unittest.mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": str(self.cfg), "IROKAI_DE_SERIE": str(serie)}):
            subprocess.run([sys.executable, str(GUION), "preparar", "niri"], check=True, capture_output=True)
        t = (self.cfg / "niri/config.kdl").read_text(); self.assertIn('// spawn-at-startup "waybar"', t); self.assertIn('{ spawn "kitty"; }', t)
        self.assertRegex((self.cfg / "niri/irokai.kdl").read_text(), r"hotkey-overlay \{\s+skip-at-startup\s+\}")      # tapaba la bienvenida (Fedora)

    def test_niri_con_super_escrito(self):
        """niri 26.12 trae Super+Alt+C: para niri no es Mod+Alt+C, ganaba el suyo y el menú de apagar no se abría (30/12/2026)."""
        p = self.cfg / "niri/config.kdl"; p.parent.mkdir(parents=True)
        for mio, veces in (("    Super+Alt+C { x; } // Clear\n    Super+Alt+W { y; }\n", 1), ("    Alt+Super+c repeat=false { x; }\n", 1),
                           ("    // Super+Alt+C { x; }\n", 0), ("    Mod+Alt+C { x; }\n", 0)):
            for tecla, n in (("", veces), ('input { \n mod-key "Alt"\n }\n', 0)):
                with self.subTest(mio=mio, tecla=tecla):
                    p.write_text(tecla + "binds {\n" + mio + "}\n"); self.orden("preparar", "niri")
                    t = (self.cfg / "niri/irokai.kdl").read_text()
                    self.assertEqual(t.count("    Super+"), n); self.assertEqual(t.count("    Super+Alt+c "), n)
                    self.assertEqual(t.count("    Mod+Alt+c "), 1)

    def test_ejemplos_de_opensuse(self):
        """openSUSE guarda los ejemplos en doc/packages: niri y Wayfire se quedaban sin preparar y sin Irokai (22/12/2026)."""
        t = GUION.read_text(encoding="utf-8")
        for f in ("niri/default-config.kdl", "wayfire/wayfire.ini"): self.assertIn(f'"/usr/share/doc/packages/{f}"', t)

    def test_labwc_sin_nada(self):
        self.orden("preparar", "labwc")
        t = (self.cfg / "labwc/rc.xml").read_text(); minidom.parseString(t)
        self.assertIn("<default/>", t)                                        # sin esto se perderían las teclas de labwc
        self.assertIn("_escritorio", (self.cfg / "labwc/autostart").read_text())

    def test_sin_ejemplo_en_el_disco(self):
        self.orden("preparar", "niri")          # sin ejemplo en el disco (instalado sin documentación): la mínima de Irokai (22/12/2026)
        t = (self.cfg / "niri/config.kdl").read_text(encoding="utf-8")
        for x in ("close-window", "focus-workspace 9", 'spawn "kitty"', 'include "irokai.kdl"'): self.assertIn(x, t)
        self.assertEqual(t.count("{"), t.count("}"))
        self.orden("preparar", "wayfire")
        t = (self.cfg / "wayfire.ini").read_text(encoding="utf-8")
        self.assertIn("command_terminal = kitty", t); self.assertEqual(t.count("[command]"), 1)

    def test_ordenes_existen(self):
        """Cada IPC de los atajos es de un panel o función que ya usan los atajos de Hyprland o existe en el shell."""
        sys.path.insert(0, str(RAIZ / "share")); import compositores as k
        qml = "\n".join(p.read_text(encoding="utf-8") for p in (RAIZ / "shell").rglob("*.qml"))
        vistos = set()
        for m, t, o, d in k.ATAJOS:
            self.assertNotIn((m, t), vistos, "atajo repetido"); vistos.add((m, t))
            x = re.match(r"qs -c irokai ipc call (\w+) (\w+)", o)
            if x:
                self.assertRegex(qml, rf'target: "{x[1]}"'); self.assertRegex(qml, rf"function {x[2]}\(")
        self.assertEqual(k.mods("SS", {"super": "a", "shift": "b"}), ["a", "b"])
        self.assertEqual(k.mods("CS", {"ctrl": "a", "shift": "b", "super": "z"}), ["a", "b"])

    def test_vigilante_sin_hyprctl(self):
        self.assertIn("compositor_vivo || break", (RAIZ / "bin/irokai").read_text(encoding="utf-8"))


class TeclasQueSeEnsenan(unittest.TestCase):
    """Super+H y el Centro enseñaban en niri, sway, labwc y Wayfire las teclas de Hyprland, que allí no hacen nada (22/12/2026)."""
    def lista(self, **e):
        import json, os, subprocess, sys
        R = Path(__file__).resolve().parents[3]
        r = subprocess.run([sys.executable, str(R / "share/atajos.py"), "--json", str(R / "config/hypr/irokai-atajos.lua")],
                           capture_output=True, text=True, check=True, env={"PATH": os.environ["PATH"], "HOME": "/nonexistent", **e})
        return {x["k"]: x for x in json.loads(r.stdout)}

    def test_segun_el_compositor(self):
        hypr = self.lista(HYPRLAND_INSTANCE_SIGNATURE="x", XDG_CURRENT_DESKTOP="Hyprland")
        self.assertIn("Super + G", hypr); self.assertEqual(hypr["Super + Shift + L"]["c"], "Irokai")
        for e in ({"SWAYSOCK": "/x"}, {"NIRI_SOCKET": "/x"}, {"XDG_CURRENT_DESKTOP": "labwc:wlroots"}, {"XDG_CURRENT_DESKTOP": "Wayfire"}):
            t = self.lista(**e)
            self.assertNotIn("Super + G", t, e)
            for k in ("Super + Espacio", "Super + Alt + H", "Super + Shift + S", "Super + Alt + E", "Super + Ctrl + N", "Ctrl + Shift + Esc", "ImprPant", "Vol +"): self.assertIn(k, t, e)
        self.assertEqual(self.lista(WAYLAND_DISPLAY="w", XDG_CURRENT_DESKTOP="KDE"), {})
        self.assertIn("Super + G", self.lista())

    def test_al_actualizar(self):
        # quien ya lo tenía preparado recibe las teclas nuevas; donde no se preparó, no se toca nada
        R = Path(__file__).resolve().parents[3]
        with tempfile.TemporaryDirectory() as d:
            c = Path(d); (c / "sway").mkdir(); (c / "niri").mkdir()
            (c / "sway/config").write_text("set $mod Mod4\n\ninclude irokai.conf\n"); (c / "sway/irokai.conf").write_text("# viejo\n")
            (c / "niri/config.kdl").write_text("// lo mío\n")
            subprocess.run([sys.executable, str(R / "share/compositores.py"), "al-dia"], check=True, capture_output=True, env={**os.environ, "XDG_CONFIG_HOME": d})
            t = (c / "sway/irokai.conf").read_text()
            self.assertIn("Mod4+Mod1+h", t); self.assertIn("Mod4+Ctrl+n", t); self.assertNotIn("Ctrl+Shift+n", t)
            self.assertEqual((c / "niri/config.kdl").read_text(), "// lo mío\n"); self.assertFalse((c / "niri/irokai.kdl").exists())
        self.assertIn('compositores.py" al-dia', (R / "lib/irokai/91-updates.sh").read_text())


if __name__ == "__main__":
    unittest.main()
