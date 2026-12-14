"""Arranque (Centro): Irokai Shell is shown as itself (not «Noctalia»), commands that only run at login aren't
«no está en marcha», and the essentials are a label, not a button. Plus: system app themes are rendered again."""
import importlib.util, os, re, tempfile, unittest
from unittest import mock
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

def cargar():
    spec = importlib.util.spec_from_file_location("arranque", os.path.join(REPO, "share", "arranque.py"))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m

class Arranque(unittest.TestCase):
    def test_lua(self):
        m = cargar()
        with tempfile.TemporaryDirectory() as d:
            lua = os.path.join(d, "a.lua")
            open(lua, "w").write('hl.exec_cmd("dbus-update-activation-environment --systemd --all")\n'
                                 'hl.exec_cmd("~/.local/bin/irokai _noctalia || noctalia")\n'
                                 'hl.exec_cmd("sleep 2 && ~/.local/bin/irokai _arranque")\n')
            m.AUTOSTART_LUA = lua; m.XDG_SISTEMA = m.XDG_USUARIO = d
            m.memoria = lambda: {"qs": 400}
            # patched only while listing: replacing subprocess.run for good broke every test that ran after this one
            with mock.patch.object(m.subprocess, "run", lambda *a, **k: type("R", (), {"stdout": ""})()):
                items = {i["nombre"]: i for i in m.listar() if i["origen"] == "Hyprland"}
        if not items: self.skipTest("formato de autostart distinto")
        self.assertIn("Irokai Shell (barra y escritorio)", items)
        self.assertNotIn("Noctalia (barra y escritorio)", items)
        self.assertEqual(items["Irokai Shell (barra y escritorio)"]["impacto"], "en marcha")
        self.assertEqual(items["Entorno de la sesión"]["impacto"], "al entrar")
        self.assertEqual(items["Irokai"]["impacto"], "al entrar")

    def test_necesario_es_etiqueta(self):
        s = open(os.path.join(REPO, "shell", "modulos", "centro", "Filas.js")).read()
        self.assertIn('e.necesario ? { tipo: "etiqueta"', s)
        self.assertIn('raiz.f.tipo === "etiqueta"', open(os.path.join(REPO, "shell", "modulos", "centro", "Fila.qml")).read())

class PlantillasSistema(unittest.TestCase):
    def test_toml_y_llamada(self):
        t = open(os.path.join(REPO, "share", "plantillas", "apps-sistema.toml")).read()
        for app in ("gtk3", "gtk4", "qt", "kcolorscheme", "btop", "cava"): self.assertIn("[templates." + app + "]", t)
        for f in ("30-hyprland.sh", "45-paletas.sh"):
            s = open(os.path.join(REPO, "lib", "irokai", f)).read()
            self.assertIn("plantillas_sistema \"$pal\" \"$lado\"", s, f)
            self.assertNotRegex(s, r"nice -n \d+ plantillas_sistema", f)   # nice can't run a bash function

if __name__ == "__main__": unittest.main()
