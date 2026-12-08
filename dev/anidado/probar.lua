-- Irokai 3 para probarlo dentro de una ventana (lo abre dev/probar-escritorio.sh). Atajos con ALT
-- (la tecla Super la usa tu escritorio de verdad).
hl.monitor({ output = "", mode = "preferred", position = "0x0", scale = 1 })
hl.config({ general = { gaps_in = 5, gaps_out = 10, border_size = 2 }, decoration = { rounding = 10, blur = { enabled = true, size = 8, passes = 3 } },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true }, ecosystem = { no_donation_nag = true, no_update_news = true } })
hl.layer_rule({ name = "irokai-shell", match = { namespace = "^irokai-(barra|dock|avisos|rapidos|lanzador|centro|notificaciones|hoy|rueda|sesion|fondos|sistema|osd|vista|atajos|letras)$" }, no_anim = true, blur = true, ignore_alpha = 0.3 })
hl.on("hyprland.start", function () hl.exec_cmd(os.getenv("IROKAI_PRUEBA_ARRANQUE") or "true") end)
local qs = "qs -p " .. (os.getenv("IROKAI_QS") or "") .. " ipc call "
local t = {
    ["ALT + M"] = "panel alternar centro inicio", ["ALT + SPACE"] = "panel alternar lanzador ''", ["ALT + N"] = "panel alternar fondos ''",
    ["ALT + O"] = "panel alternar hoy ''", ["ALT + K"] = "panel alternar rueda ''", ["ALT + X"] = "panel alternar rapidos ''",
    ["ALT + A"] = "panel alternar notificaciones ''", ["ALT + TAB"] = "panel alternar vista ''", ["ALT + H"] = "panel alternar atajos ''",
    ["ALT + L"] = "sesion bloquear", ["ALT + ESCAPE"] = "panel alternar sesion ''", ["ALT + SHIFT + E"] = "widgets editar",
}
for tecla, orden in pairs(t) do hl.bind(tecla, hl.dsp.exec_cmd(qs .. orden)) end
hl.bind("ALT + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind("ALT + Q", hl.dsp.window.close())
