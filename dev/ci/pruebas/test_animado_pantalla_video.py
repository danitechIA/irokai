"""Fondo animado con dos pantallas: el vídeo va solo en la externa, así que se congela cuando ESA está tapada,
aunque el portátil esté vacío (antes hacían falta todas tapadas y seguía reproduciéndose sin verse; 04/12/2026).
Los widgets siguen mirando todas. Ejecuta las funciones de config/hypr/irokai.lua con lua y un «hl» de mentira."""
import shutil, subprocess, unittest
from pathlib import Path

L = (Path(__file__).resolve().parents[3] / "config/hypr/irokai.lua").read_text(encoding="utf-8")
TROZO = L[L.index("local function pantalla_video"):L.index("local animado_parado")]

CASO = """
hl = {}
local ventanas, monitores = {}, {}
function hl.get_windows() return ventanas end
function hl.get_monitors() return monitores end
%s
local function caso(ms, ws)
    monitores = {}; ventanas = {}
    for i, m in ipairs(ms) do monitores[i] = { name = m[1], active_workspace = m[2] } end
    for i, w in ipairs(ws) do ventanas[i] = { mapped = true, hidden = false, workspace = w } end
    return tostring(escritorio_tapado(true)) .. "/" .. tostring(escritorio_tapado())
end
print(caso({{"eDP-1", 1}}, {1}))
print(caso({{"eDP-1", 1}}, {}))
print(caso({{"eDP-1", 1}, {"HDMI-A-1", 2}}, {2}))
print(caso({{"eDP-1", 1}, {"HDMI-A-1", 2}}, {1}))
print(caso({{"eDP-1", 1}, {"HDMI-A-1", 2}}, {1, 2}))
"""


class AnimadoPantallaVideo(unittest.TestCase):
    def test(self):
        lua = shutil.which("lua") or shutil.which("luajit") or shutil.which("lua5.4")
        if not lua: self.skipTest("sin lua")
        r = subprocess.run([lua, "-"], input=CASO % TROZO, capture_output=True, text=True, timeout=10)
        self.assertEqual(r.stderr, "")
        self.assertEqual(r.stdout.split(), [
            "true/true",      # una pantalla tapada
            "false/false",    # una pantalla vacía
            "true/false",     # la externa (la del vídeo) tapada y el portátil vacío: vídeo congelado, widgets a la vista
            "false/false",    # el portátil tapado y la externa vacía: el vídeo se ve
            "true/true",
        ])


if __name__ == "__main__":
    unittest.main()
