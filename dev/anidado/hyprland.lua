-- Hyprland de pruebas (dentro de una ventana) para probar Irokai Shell entero sin tocar el escritorio real.
-- Lo lanza dev/prueba-anidada.sh. Bus de sesión propio (dbus-run-session): servidor de avisos libre.
hl.monitor({ output = "", mode = "preferred", position = "0x0", scale = 1 })   -- escala 1: como una pantalla 1080p normal
hl.config({ general = { gaps_in = 5, gaps_out = 10, border_size = 2 }, decoration = { rounding = 6 }, misc = { disable_hyprland_logo = true, disable_splash_rendering = true }, ecosystem = { no_donation_nag = true, no_update_news = true } })
hl.on("hyprland.start", function ()
    hl.exec_cmd(os.getenv("IROKAI_PRUEBA_ARRANQUE") or "true")
end)
hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty"))
hl.config({ decoration = { blur = { enabled = true, size = 8, passes = 3, vibrancy = 0.25, noise = 0.015 } } })
hl.layer_rule({ name = "irokai-shell", match = { namespace = "^irokai-(barra|dock|avisos|rapidos|lanzador|centro|notificaciones|hoy|rueda|sesion|fondos|sistema|osd|vista|atajos)$" }, no_anim = true, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "irokai-fondo", match = { namespace = "^irokai-(fondo|transicion|widgets)$" }, no_anim = true })
