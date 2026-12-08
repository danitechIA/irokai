"""LocalSend pide aceptar un envío marcando su ventana como urgente: Irokai la trae al escritorio en el que estás y la
pone delante (antes se quedaba en otro escritorio y el envío esperaba sin que te enteraras; 05/12/2026). Las demás
ventanas urgentes no se mueven. Ejecuta el trozo de config/hypr/irokai.lua con lua y un «hl» de mentira."""
import shutil, subprocess, unittest
from pathlib import Path

L = (Path(__file__).resolve().parents[3] / "config/hypr/irokai.lua").read_text(encoding="utf-8")
TROZO = L[L.index("IROKAI_TRAER_SI_URGENTE ="):L.index('pcall(hl.on, "window.urgent"')]

CASO = """
hl = { dsp = { window = {} } }
local hecho = {}
function hl.dsp.window.move(t) return "move " .. t.workspace .. " " .. t.window end
function hl.dsp.focus(t) return "focus " .. t.window end
function hl.dispatch(d) hecho[#hecho + 1] = d end
%s
local function caso(clase)
    hecho = {}
    IROKAI_TRAER_URGENTE({ class = clase, address = "0xabc" })
    return #hecho == 0 and "nada" or table.concat(hecho, ";")
end
print(caso("org.localsend.localsend_app"))
print(caso("localsend"))
print(caso("firefox"))
IROKAI_TRAER_URGENTE(nil)
print("ok")
"""


class TraerUrgente(unittest.TestCase):
    def test(self):
        lua = shutil.which("lua") or shutil.which("luajit") or shutil.which("lua5.4")
        if not lua: self.skipTest("sin lua")
        r = subprocess.run([lua, "-"], input=CASO % TROZO, capture_output=True, text=True, timeout=10)
        self.assertEqual(r.stderr, "")
        self.assertEqual(r.stdout.splitlines(), [
            "move e+0 address:0xabc;focus address:0xabc",
            "move e+0 address:0xabc;focus address:0xabc",
            "nada",
            "ok",
        ])


if __name__ == "__main__":
    unittest.main()
