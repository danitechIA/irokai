"""Each display has its own workspaces: Super+1…9 acts on the display under the mouse (laptop panel 1-9, next
display 11-19…). Runs the real binds from config/hypr/irokai-atajos.lua against a fake «hl» in plain Lua."""
import shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]

FALSO = r'''
local cursor, monitores, ws, binds, hechos = nil, {}, {}, {}, {}
hl = { dsp = { window = {}, workspace = {} } }
function hl.dsp.focus(t) return { "focus", t } end
function hl.dsp.window.move(t) return { t.x and "pos" or "move", t } end
function hl.dsp.workspace.change_id(t) return { "change_id", t } end
function hl.dsp.workspace.move(t) return { "wsmove", t } end
function hl.dsp.window.set_prop(t) return { "prop", t } end
function hl.dsp.window.resize(t) return { "resize", t } end
function hl.dsp.exec_cmd() return {} end
setmetatable(hl.dsp, { __index = function() return function() return {} end end })
setmetatable(hl.dsp.window, { __index = function() return function() return {} end end })
function hl.bind(k, f, o) binds[k .. ((o and o.release) and " (suelta)" or "")] = f end
function hl.unbind() end
function hl.on() end
function hl.dispatch(d)
    hechos[#hechos + 1] = d
    if d[1] == "wsmove" then for _, w in ipairs(ws) do if w.id == d[2].workspace then for _, m in ipairs(monitores) do if m.name == d[2].monitor then w.monitor = m end end end end end
    if d[1] == "change_id" then for _, w in ipairs(ws) do if w.id == d[2].workspace then w.id = d[2].id end end end
end
function hl.get_monitors() return monitores end
function hl.get_monitor_at_cursor() return cursor end
function hl.get_active_monitor() return monitores[1] end
function hl.get_workspaces() return ws end
local activa = nil
function hl.get_active_window() return activa end
setmetatable(hl, { __index = function() return function() end end })
package.path = "''' + str(R / "config/hypr") + r'''/?.lua;" .. package.path
local hdmi = { name = "HDMI-A-1", x = 1920, y = 0 }
local edp = { name = "eDP-1", x = 0, y = 0 }
monitores = { hdmi, edp }            -- Hyprland's order isn't the one we want: the laptop panel goes first
ws = { { id = 1, monitor = edp }, { id = 2, monitor = hdmi }, { id = 5, monitor = hdmi } }
edp.active_workspace = ws[1]; hdmi.active_workspace = ws[2]
dofile("''' + str(R / "config/hypr/irokai-atajos.lua") + r'''")
local function ultimo() local d = hechos[#hechos]; return d[1] .. "=" .. tostring(d[2].workspace) end
local out = {}
for _, w in ipairs(ws) do out[#out + 1] = w.monitor.name .. ":" .. w.id end
cursor = hdmi; binds["SUPER + code:12"](); out[#out + 1] = ultimo()
cursor = edp;  binds["SUPER + code:12"](); out[#out + 1] = ultimo()
cursor = hdmi; binds["SUPER + SHIFT + code:10"](); out[#out + 1] = ultimo()
hl.get_active_monitor = function() return edp end
binds["SUPER + ALT + Right"](); out[#out + 1] = hechos[#hechos][1] .. "=" .. hechos[#hechos][2].monitor
binds["SUPER + ALT + Left"](); out[#out + 1] = hechos[#hechos][2].monitor   -- nothing to the left: the previous one, cycling
edp.x, hdmi.x, hdmi.y = 0, 0, 1080                                                                  -- stacked: still the other one
binds["SUPER + ALT + Right"](); out[#out + 1] = hechos[#hechos][2].monitor
hl.get_active_monitor = function() return monitores[1] end
monitores = { edp }; cursor = nil; binds["SUPER + code:13"](); out[#out + 1] = ultimo()
-- Super+drag: no move animation while dragging; a floating window dropped across two screens lands fully on one
local function props() local s = {} for _, d in ipairs(hechos) do if d[1] == "prop" then s[#s + 1] = d[2].value end end return table.concat(s) end
monitores = { edp, hdmi }; edp.width, edp.height, hdmi.width, hdmi.height = 1920, 1080, 1280, 720
hdmi.x, hdmi.y = 0, 1080; hechos = {}
activa = { address = "0xa", floating = false, at = { x = 0, y = 0 }, size = { x = 1900, y = 1000 } }
binds["SUPER + mouse:272"](); cursor = hdmi; binds["SUPER + mouse:272 (suelta)"]()
out[#out + 1] = props() .. ":" .. #hechos
hechos = {}
activa = { address = "0xb", floating = true, at = { x = 100, y = 700 }, size = { x = 1500, y = 800 } }
binds["SUPER + mouse:272"](); binds["SUPER + mouse:272 (suelta)"]()
for _, d in ipairs(hechos) do
    if d[1] == "resize" then out[#out + 1] = "resize=" .. d[2].x .. "x" .. d[2].y end
    if d[1] == "pos" then out[#out + 1] = "pos=" .. d[2].x .. "," .. d[2].y end
end
print(table.concat(out, " "))
'''


@unittest.skipUnless(shutil.which("lua"), "lua not installed")
class EscritoriosPorPantalla(unittest.TestCase):
    def test_super_n_en_la_pantalla_del_raton(self):
        r = subprocess.run(["lua", "-"], input=FALSO, capture_output=True, text=True, cwd=R)
        self.assertEqual(r.returncode, 0, r.stderr)
        # 2 (persistent, pinned to no display) goes back to the laptop panel; 5 on the external one becomes 11
        self.assertEqual(r.stdout.split(), ["eDP-1:1", "eDP-1:2", "HDMI-A-1:11", "focus=13", "focus=3", "move=11", "move=HDMI-A-1", "HDMI-A-1", "HDMI-A-1", "focus=4",
                                             "10:2", "resize=1152x648", "pos=100,1080"])


if __name__ == "__main__":
    unittest.main()
