-- 色界 Irokai · Hyprland integration
-- Loads what the "irokai" command generates (look, animations, sounds).
-- No need to edit this file: change things from the Control Centre (Super+M) or with "irokai".

-- Keep the NVIDIA card asleep (Hyprland 0.57+): at startup Hyprland asks EGL which GPUs exist and glvnd ALSO loads
-- the NVIDIA driver, which wakes the card and keeps it awake for the whole session (~3-7 W) even when the desktop
-- runs on the Intel GPU (AQ_DRM_DEVICES). With the desktop on the integrated GPU, Hyprland starts seeing only Mesa,
-- and once it's running the normal list comes back, so apps and games you open can still use the NVIDIA card.
do
    local st = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/irokai/gpu-escritorio"
    local f = io.open(st); local modo = f and f:read("*l") or ""; if f then f:close() end
    local d = "/usr/share/glvnd/egl_vendor.d/"
    local mesa, nv = d .. "50_mesa.json", d .. "10_nvidia.json"
    local function existe(p) local h = io.open(p); if h then h:close(); return true end return false end
    if modo:match("^intel ") and existe(mesa) and existe(nv) then
        hl.env("__EGL_VENDOR_LIBRARY_FILENAMES", mesa)
        hl.timer(function() hl.env("__EGL_VENDOR_LIBRARY_FILENAMES", nv .. ":" .. mesa) end, { timeout = 3000, type = "oneshot" })
    end
end

pcall(require, "config.irokai.ajustes")
pcall(require, "config.irokai.curvas")
pcall(require, "config.irokai.teclado")   -- keyboard layouts chosen in the Centre (if any; otherwise yours)
pcall(require, "config.irokai.raton")     -- mouse and touchpad settings chosen in the Centre (if any)
pcall(require, "config.irokai.animaciones")

-- Irokai applies colours live (hyprctl eval) and reloads by itself when needed. Without autoreload there are no
-- chained reloads (stutter) when the wallpaper changes.
hl.config({ misc = { disable_autoreload = true } })
-- If the desktop (which is also the lock screen) restarts while locked, it can take the lock back. Without this,
-- Hyprland shows "the lockscreen app died" and there's nowhere to type the password.
hl.config({ misc = { allow_session_lock_restore = true } })
-- Debian and others leave hyprland-guiutils out: without this, a yellow notice over the bar at every login (Irokai has its own dialogs)
hl.config({ misc = { disable_hyprland_guiutils_check = true } })
-- Frame scheduling with an extra buffer: less stutter on integrated GPUs when they're at 100 %
-- (wallpaper transitions, blur).
hl.config({ render = { new_render_scheduling = true } })
-- Fullscreen without blackouts: cm_auto_hdr switches the monitor to HDR (black screen for ~1 s on enter and exit),
-- direct_scanout (CachyOS sets 2) flickers on Intel+NVIDIA laptops, and send_content_type tells the monitor a
-- video or game is fullscreen, which makes many (AOC, LG…) change picture mode and go dark for 1-2 s.
hl.config({ render = { cm_auto_hdr = 0, direct_scanout = 0, send_content_type = false } })

-- Everything that depends on the mode (game/saver/normal) lives in one function: "irokai modo" calls it again
-- live (hyprctl eval) instead of reloading the whole config, which redraws everything at once.
function IROKAI_APLICAR_MODO()
local ligero = IROKAI_MODO == "juego" or IROKAI_MODO == "ahorro"   -- performance modes
hl.config({
    general    = { gaps_in = IROKAI_HUECO_IN or 5, gaps_out = IROKAI_HUECO_OUT or 12, border_size = IROKAI_BORDE or 2 },
    decoration = {
        rounding = IROKAI_REDONDEO or 10, rounding_power = 2.5,
        active_opacity = ligero and 1 or 0.96, inactive_opacity = ligero and 1 or 0.9,
        shadow = { enabled = not ligero, range = 14, render_power = 3, offset = { 0, 4 }, color = "rgba(0a0a12aa)", color_inactive = "rgba(0a0a1244)" },
        -- 2 blur passes look almost the same as 3 for noticeably less GPU
        blur   = { enabled = not ligero, size = 6, passes = 2, noise = 0.02, contrast = 1.05, brightness = 0.9, vibrancy = 0.2, popups = true, special = false, xray = false },
    },
})
end
IROKAI_APLICAR_MODO()

-- Sounds when opening/closing windows and switching workspaces (irokai sonidos todo). Played directly, so very cheap.
if IROKAI_SONIDO_CMD then   -- IROKAI_SONIDOS is read on every sound, so the mode can change it live
    local function sonar(f) if IROKAI_SONIDOS and f and f ~= "" then hl.exec_cmd(IROKAI_SONIDO_CMD .. f) end end
    hl.on("window.open",      function() sonar(IROKAI_SND_ABRIR) end)
    hl.on("window.close",     function() sonar(IROKAI_SND_CERRAR) end)
    hl.on("workspace.active", function() sonar(IROKAI_SND_ESCRITORIO) end)
end

-- solo_video: only look at the display the video wallpaper is on. With several displays mpvpaper runs on the main
-- one only (the external one, see salida_animado in bin/irokai); checking all of them kept the video playing behind
-- windows whenever the laptop screen happened to be empty.
local function pantalla_video(ms)
    if #ms <= 1 then return nil end
    for _, m in ipairs(ms) do
        local n = tostring(m.name or "")
        if not (n:find("^eDP") or n:find("^LVDS") or n:find("^DSI")) then return n end
    end
    return tostring(ms[1].name or "")
end
local function escritorio_tapado(solo_video)
    local con_ventanas = {}   -- active workspaces with a visible window
    for _, c in ipairs(hl.get_windows()) do
        if c.mapped and not c.hidden and c.workspace then con_ventanas[tostring(c.workspace)] = true end
    end
    local ms = hl.get_monitors()
    local video = solo_video and pantalla_video(ms) or nil
    for _, m in ipairs(ms) do
        if (not video or tostring(m.name) == video) and not (m.active_workspace and con_ventanas[tostring(m.active_workspace)]) then return false end
    end
    return true
end
local animado_parado = false
-- Video wallpaper: frozen while windows cover it. mpvpaper -p only pauses when fully covered and a translucent window
-- doesn't count, so the video kept playing and Hyprland redid the window's blur every frame (measured: 42 % → 8 %).
-- In game/saver mode "irokai modo" has already frozen it, so it isn't resumed here.
local function animado_revisar(dir)
    local v = io.open(dir .. "animado")   -- no video wallpaper: nothing to freeze, and no window list to walk
    if not v then animado_parado = false; return end
    v:close()
    local f = io.open(dir .. "modo"); local modo = f and f:read("*l") or "normal"; if f then f:close() end
    if modo ~= "normal" then animado_parado = false; return end
    local tapado = escritorio_tapado(true)
    if not tapado and not animado_parado then return end   -- visible and not frozen: nothing to do
    animado_parado = tapado
    hl.exec_cmd("pkill -" .. (tapado and "STOP" or "CONT") .. " -x mpvpaper")   -- repeating STOP is free (the video may be a new process)
end
-- Run on every window and workspace change, and by bin/irokai after it starts or resumes the video.
-- (Desktop widgets hide themselves in Irokai Shell, display by display: shell/modulos/widgets/Widgets.qml.)
function IROKAI_REVISAR_WIDGETS()
    animado_revisar((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/irokai/")
end
-- events arrive before Hyprland updates the workspace's windows, so check 200 ms later
local function revisar_luego() hl.timer(IROKAI_REVISAR_WIDGETS, { timeout = 200, type = "oneshot" }) end
for _, ev in ipairs({ "window.open", "window.close", "window.move_to_workspace", "workspace.active" }) do
    pcall(hl.on, ev, revisar_luego)
end
IROKAI_REVISAR_WIDGETS()

-- No layer animation for the wallpaper and desktop widgets: Hyprland's "layersIn slide" on a new wallpaper layer made
-- the old one jump before the crossfade (two animations at once).
hl.layer_rule({ name = "irokai-fondo-sin-anim", match = { namespace = "^(noctalia-wallpaper.*|noctalia-desktop-widget.*|mpvpaper|irokai-fondo|irokai-widgets)$" }, no_anim = true })

-- Irokai's floating terminal menus
hl.window_rule({ match = { class = "^(irokai-menu)$" }, float = true, center = true, size = { "monitor_w*0.55", "monitor_h*0.62" }, pin = true })
pcall(require, "config.irokai-atajos")
pcall(require, "config.irokai-atajos-usuario")   -- your own keybind changes (Centre → Shortcuts), if any

-- Minimised windows (Super+Alt+↓): when the group is shown (dock click, Alt+Tab…) only the chosen window comes
-- back and the rest hide again, so no app ends up showing on every workspace.
hl.on("workspace.special_active", function() hl.exec_cmd("~/.local/bin/irokai _restaurar-activa") end)

-- Requests waiting for an answer (LocalSend's "X wants to send you a file") always come into view: the app marks its
-- window urgent, and on another workspace you'd never notice and the transfer would sit there waiting.
-- The window is brought to your current workspace and focused, without switching workspace.
IROKAI_TRAER_SI_URGENTE = { "^org%.localsend", "^localsend" }
function IROKAI_TRAER_URGENTE(w)
    if not w then return end
    local clase = tostring(w.class or "")
    for _, patron in ipairs(IROKAI_TRAER_SI_URGENTE) do
        if clase:match(patron) then
            local v = "address:" .. tostring(w.address)
            hl.dispatch(hl.dsp.window.move({ workspace = "e+0", window = v }))
            hl.dispatch(hl.dsp.focus({ window = v }))
            return true
        end
    end
end
pcall(hl.on, "window.urgent", IROKAI_TRAER_URGENTE)

-- Fullscreen videos and games don't count as idle: the screen neither turns off nor locks
hl.window_rule({ name = "irokai-sin-reposo-pantalla-completa", match = { class = ".*" }, idle_inhibit = "fullscreen" })

-- Spotify always opaque: it redraws the whole window when shown (Chromium), and translucent it forced the blur behind
-- it to be redone every frame. Fast workspace switching: ~40 % → ~34 % GPU.
hl.window_rule({ name = "irokai-spotify-opaco", match = { class = "^(spotify|Spotify)$" }, opacity = "1 override 1 override" })

-- VS Code translucent with blur, like the terminal. VS Code itself isn't modified: Hyprland does it.
hl.window_rule({ match = { class = "^(com\\.microsoft\\.VSCode|code|Code|code-oss|codium|VSCodium)$" }, opacity = "0.95 0.90" })

-- Desktop GPU: with the desktop on the NVIDIA card, displays wired to the integrated GPU are turned off (no copies
-- through the CPU). Checked when a display is plugged or unplugged; costs nothing otherwise.
pcall(require, "config.irokai.gpu")
-- One handler for plugging/unplugging displays: display mode, GPU and video wallpaper, IN THAT ORDER
-- (two separate processes used to race each other and could reload at the same time)
hl.on("monitor.added", function() hl.exec_cmd("~/.local/bin/irokai _monitor-evento") end)
hl.on("monitor.removed", function() hl.exec_cmd("~/.local/bin/irokai _monitor-evento") end)

-- Effects quality ("irokai rendimiento"): last, so it can override blur and shadows
pcall(require, "config.irokai.rendimiento")
pcall(require, "config.irokai.mosaico")       -- tiling or floating windows (Quick settings)
pcall(require, "config.irokai-ventanas-usuario")   -- how YOU want each app to open ("irokai reglas"): after ours, so yours win

-- Irokai Shell: blur behind the bars when "glass" is chosen; no Hyprland layer animation (the shell animates)
hl.layer_rule({ name = "irokai-shell", match = { namespace = "^irokai-(barra|barra2|dock|avisos|osd)$" }, no_anim = true, blur = true, ignore_alpha = 0.3 })
-- fullscreen panels do their own glass, a blurred capture taken when they open (componentes/Panel.qml). With
-- Hyprland's blur every scroll frame re-blurred the whole screen: ~45 fps on Intel graphics
hl.layer_rule({ name = "irokai-paneles", match = { namespace = "^irokai-(rapidos|lanzador|centro|notificaciones|hoy|rueda|sesion|fondos|escritorios|sistema|vista|atajos|cambiador|imagenes|letras|clima|musica|conexiones|enfoque)$" }, no_anim = true })
-- no blur (it would cover the whole screen) and no Hyprland animation: wallpaper, widgets, annotate and screenshot crop
hl.layer_rule({ name = "irokai-shell-fondo", match = { namespace = "^irokai-(fondo|transicion|widget.*|anotar|captura)$" }, no_anim = true })
