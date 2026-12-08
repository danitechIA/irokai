-- 色界 Irokai · Hyprland solo para la pantalla de inicio de sesión (lo arranca greetd como el usuario «greeter»).
-- Al entrar, Quickshell se cierra y con él este Hyprland; greetd abre entonces la sesión elegida.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.config({
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
    ecosystem = { no_donation_nag = true, no_update_news = true },
    animations = { enabled = false },
    decoration = { blur = { enabled = false } },
    input = { kb_layout = os.getenv("IROKAI_TECLADO") or "es" },
})
hl.on("hyprland.start", function ()
    hl.exec_cmd("sh -c 'IROKAI_PALETA=/var/lib/irokai-greeter/paleta.json QSG_RENDER_LOOP=basic qs -p /usr/share/irokai-greeter/shell/greeter.qml; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
