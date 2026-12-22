-- 色界 Irokai · keybinds
-- The text after "--" at the end of a bind is the description shown in the shortcuts panel (Super+H),
-- so it stays in Spanish.
local mod = "SUPER"
local R   = "IROKAI_AVISAR=1 ~/.local/bin/irokai "   -- (failures show a notification: nobody sees the output of a key press)

-- Menus
hl.bind(mod .. " + M",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar centro inicio"))   -- Centro Irokai (todo en un sitio)
hl.bind(mod .. " + Y",              hl.dsp.exec_cmd("qs -c irokai ipc call panel abrir centro estetica")) -- Elegir estética
hl.bind(mod .. " + H",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar atajos ''"))   -- Ver todos los atajos (con buscador)
pcall(hl.unbind, mod .. " + W")
hl.bind(mod .. " + W",              hl.dsp.exec_cmd(R .. "app-rapida"))             -- Abrir tu navegador o app (se elige en Ajustes)
hl.bind(mod .. " + ALT + G",        hl.dsp.exec_cmd(R .. "guia"))                   -- Abrir la guía

-- Screenshots, Windows style
hl.bind(mod .. " + ALT + R",        hl.dsp.exec_cmd(R .. "grabar"))                 -- Grabar la pantalla con sonido (otra vez = parar)
hl.bind(mod .. " + SHIFT + T",      hl.dsp.exec_cmd(R .. "texto"))                  -- Copiar el texto de una zona de la pantalla
hl.bind(mod .. " + CONTROL + T",    hl.dsp.exec_cmd(R .. "texto traducir"))         -- Traducir el texto de una zona al español (usa internet)
hl.bind(mod .. " + SHIFT + S",      hl.dsp.exec_cmd("qs -c irokai ipc call captura editar"))      -- Captura con editor: zona, dibujar, copiar o guardar

-- Wallpapers
hl.bind(mod .. " + SHIFT + N",      hl.dsp.exec_cmd(R .. "fondo carpeta-siguiente")) -- Siguiente carpeta de fondos (anime → lofi → …)
hl.bind(mod .. " + CONTROL + N",    hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar fondos ''"))  -- Elegir fondo con vista previa
hl.bind(mod .. " + ALT + W",        hl.dsp.exec_cmd(R .. "animado siguiente"))      -- Siguiente fondo animado
hl.bind(mod .. " + CONTROL + W",    hl.dsp.exec_cmd(R .. "animado parar"))          -- Quitar fondo animado

-- Displays, sounds, animations, theme
hl.bind(mod .. " + ALT + P",        hl.dsp.exec_cmd(R .. "pantallas ciclo"))        -- Cambiar modo de pantallas
hl.bind("XF86Display",              hl.dsp.exec_cmd(R .. "pantallas ciclo"))        -- Tecla de proyector
hl.bind(mod .. " + SHIFT + P",      hl.dsp.exec_cmd("qs -c irokai ipc call panel abrir centro ajustes"))  -- Pantallas: cuáles usar y dónde está la externa
hl.bind(mod .. " + ALT + T",        hl.dsp.exec_cmd(R .. "tema alternar"))         -- Modo claro / oscuro
hl.bind(mod .. " + ALT + S",        hl.dsp.exec_cmd(R .. "sonidos"))                -- Sonidos sí / no
hl.bind(mod .. " + ALT + A",        hl.dsp.exec_cmd(R .. "animaciones siguiente"))  -- Siguiente estilo de animación
hl.bind(mod .. " + ALT + N",        hl.dsp.exec_cmd("qs -c irokai ipc call pantalla luzNocturna ''")) -- Luz nocturna (menos luz azul)
hl.bind(mod .. " + ALT + K",        hl.dsp.exec_cmd("qs -c irokai ipc call pantalla cafeina ''"))   -- Cafeína: la pantalla no se apaga ni se bloquea
hl.bind(mod .. " + ALT + D",        hl.dsp.exec_cmd("qs -c irokai ipc call notificaciones noMolestar ''"))   -- No molestar (sin notificaciones)
hl.bind(mod .. " + G",              hl.dsp.exec_cmd(R .. "modo alternar-juego"))    -- Modo juego (máximo rendimiento)
pcall(hl.unbind, mod .. " + B")   -- instalaciones antiguas: su base abría aquí el navegador; sin esto, Super+B haría las dos cosas
hl.bind(mod .. " + B",              hl.dsp.exec_cmd(R .. "modo alternar-ahorro"))   -- Modo ahorro de batería
hl.bind(mod .. " + I",              hl.dsp.exec_cmd("qs -c irokai ipc call panel abrir centro ajustes"))  -- Ajustes de Irokai
hl.bind(mod .. " + SHIFT + E",      hl.dsp.exec_cmd("qs -c irokai ipc call widgets editar"))  -- Widgets del escritorio: moverlos y elegir el visualizador de música
hl.bind(mod .. " + ALT + Down",     hl.dsp.exec_cmd(R .. "minimizar")    )   -- Minimizar la ventana (como Win+↓ en Windows)
hl.bind(mod .. " + ALT + Up",       hl.dsp.exec_cmd(R .. "restaurar")    )   -- Recuperar la última ventana minimizada

-- Extra Irokai Shell panels (cheat sheet, lyrics) and updates
hl.bind(mod .. " + SHIFT + H",      hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar atajos ''")) -- Chuleta visual de atajos
hl.bind(mod .. " + SHIFT + M",      hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar letras ''"))        -- Letras de la canción (karaoke)
hl.bind(mod .. " + SHIFT + U",      hl.dsp.exec_cmd("~/.local/bin/irokai _terminal --mantener -e ~/.local/bin/irokai actualizar"))          -- Actualizaciones del sistema (con instantánea y retención)

-- ── Like Windows / GNOME / KDE (easier to remember) ──
-- Super+1…9 → workspace 1…9   ·   Super+Shift+1…9 → move the window to that workspace
-- Each display has its own workspaces: the laptop panel 1-9, the next display (left to right) 11-19, and so on.
-- Super+N acts on the display under the mouse, so switching on one screen never jumps to the other.
local function tecla(n) return "code:" .. (n == 0 and 19 or (9 + n)) end
local function interna(m) local n = tostring(m.name or ""); return n:find("^eDP") or n:find("^LVDS") or n:find("^DSI") end
function IROKAI_BASE_PANTALLA(m)
    local ms = {}
    for _, x in ipairs(hl.get_monitors()) do ms[#ms + 1] = x end
    table.sort(ms, function(a, b)
        if (interna(a) ~= nil) ~= (interna(b) ~= nil) then return interna(a) ~= nil end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    for i, x in ipairs(ms) do if x.name == m.name then return (i - 1) * 10 end end
    return 0
end
function IROKAI_ESCRITORIO(n, mover)
    local m = hl.get_monitor_at_cursor() or hl.get_active_monitor()
    if not m then return end
    local ws = IROKAI_BASE_PANTALLA(m) + n
    if mover then
        hl.dispatch(hl.dsp.window.move({ workspace = ws }))
    else
        hl.dispatch(hl.dsp.focus({ monitor = m.name }))   -- a new workspace is created on the focused display
        hl.dispatch(hl.dsp.focus({ workspace = ws }))
    end
end
-- Super+Alt+←/→: send the window to the display on that side; if there's none that way (screens stacked one above the
-- other), to the next/previous one. With two displays either arrow sends it to the other. It lands on the workspace
-- showing there, and the focus goes with it.
function IROKAI_A_PANTALLA(lado)
    local a = hl.get_active_monitor()
    if not a then return end
    local ms, mejor = {}, nil
    for _, m in ipairs(hl.get_monitors()) do ms[#ms + 1] = m end
    if #ms < 2 then return end
    local cx = a.x + (a.width or 0) / 2
    for _, m in ipairs(ms) do
        local d = (m.x + (m.width or 0) / 2 - cx) * lado
        if m.name ~= a.name and d > 0 and (not mejor or d < (mejor.x + (mejor.width or 0) / 2 - cx) * lado) then mejor = m end
    end
    if not mejor then
        table.sort(ms, function(p, q) return IROKAI_BASE_PANTALLA(p) < IROKAI_BASE_PANTALLA(q) end)
        for i, m in ipairs(ms) do if m.name == a.name then mejor = ms[(i - 1 + lado) % #ms + 1] end end
    end
    if mejor and mejor.name ~= a.name then hl.dispatch(hl.dsp.window.move({ monitor = mejor.name })) end
end
pcall(hl.unbind, mod .. " + ALT + Left"); pcall(hl.unbind, mod .. " + ALT + Right")
hl.bind(mod .. " + ALT + Left",  function() IROKAI_A_PANTALLA(-1) end)                                 -- Enviar la ventana a la pantalla de la izquierda (o a la anterior)
hl.bind(mod .. " + ALT + Right", function() IROKAI_A_PANTALLA(1) end)                                  -- Enviar la ventana a la pantalla de la derecha (o a la siguiente)

-- Super+drag between displays. While a window is being dragged it gets no move animation: when it crosses to the other
-- screen it's re-tiled there, and the slide from one screen to the other drew it across both for a moment. A floating
-- window dropped half on each screen is moved (and shrunk if it doesn't fit) fully onto the one under the mouse.
local arrastrada = nil
local function dir(w) return "address:" .. w.address end
function IROKAI_ARRASTRE(empieza)
    if empieza then
        arrastrada = hl.get_active_window()
        if arrastrada then pcall(hl.dispatch, hl.dsp.window.set_prop({ prop = "no_anim", value = "1", window = dir(arrastrada) })) end
        return
    end
    local w = arrastrada; arrastrada = nil
    if not w then return end
    pcall(hl.dispatch, hl.dsp.window.set_prop({ prop = "no_anim", value = "0", window = dir(w) }))
    local ok, flota = pcall(function() return w.floating end)
    if not ok or not flota then return end
    local m = hl.get_monitor_at_cursor()
    if not m then return end
    local x, y, an, al = w.at.x, w.at.y, w.size.x, w.size.y
    local mx, my, mw, mh = m.x, m.y, m.width, m.height
    if x >= mx and y >= my and x + an <= mx + mw and y + al <= my + mh then return end
    if an > mw or al > mh then
        an, al = math.min(an, math.floor(mw * 0.9)), math.min(al, math.floor(mh * 0.9))
        pcall(hl.dispatch, hl.dsp.window.resize({ x = an, y = al, window = dir(w) }))
    end
    x = math.max(mx, math.min(x, mx + mw - an)); y = math.max(my, math.min(y, my + mh - al))
    pcall(hl.dispatch, hl.dsp.window.move({ x = x, y = y, window = dir(w) }))
end
hl.bind(mod .. " + mouse:272", function() IROKAI_ARRASTRE(true) end)   -- Mover la ventana con el ratón
hl.bind(mod .. " + mouse:272", function() IROKAI_ARRASTRE(false) end, { release = true })   -- (oculto)

-- A workspace sitting on a display outside that display's range gets put back in place. 1-3 are persistent (base
-- config) and pinned to no display, so a reload with the mouse on the external screen would leave them there: those
-- go back to the laptop panel. Any other one (the first workspace Hyprland gives a screen you just plugged in, or the
-- external screen's 11-19 after unplugging it) is renumbered into its display's range.
function IROKAI_ORDENAR_ESCRITORIOS()
    local ms = hl.get_monitors()
    local primera
    for _, m in ipairs(ms) do if IROKAI_BASE_PANTALLA(m) == 0 then primera = m end end
    local ocupado = {}
    for _, w in ipairs(hl.get_workspaces()) do ocupado[w.id] = true end
    for _, w in ipairs(hl.get_workspaces()) do
        local m = w.monitor
        if m and w.id > 0 then
            local base = IROKAI_BASE_PANTALLA(m)
            if w.id <= base or w.id > base + 10 then
                if w.id <= 3 and primera and #ms > 1 then
                    pcall(hl.dispatch, hl.dsp.workspace.move({ workspace = w.id, monitor = primera.name }))
                else
                    for n = base + 1, base + 9 do
                        if not ocupado[n] then
                            if pcall(hl.dispatch, hl.dsp.workspace.change_id({ workspace = w.id, id = n })) then
                                ocupado[w.id] = nil; ocupado[n] = true
                            end
                            break
                        end
                    end
                end
            end
        end
    end
    -- a display left with nothing of its own (all its workspaces were moved back) shows its first one
    for _, m in ipairs(hl.get_monitors()) do
        local base = IROKAI_BASE_PANTALLA(m)
        local a = m.active_workspace and m.active_workspace.id or 0
        if base > 0 and (a <= base or a > base + 10) then
            pcall(hl.dispatch, hl.dsp.focus({ monitor = m.name }))
            pcall(hl.dispatch, hl.dsp.focus({ workspace = base + 1 }))
        end
    end
end
-- Hyprland creates the persistent workspaces after reading the config, so this also runs a moment after loading.
-- Only with real displays: "Hyprland --verify-config" (CI, "irokai contrato") has none, and creating a timer there makes
-- Hyprland 0.57 dump core instead of checking the config.
local function ordenar_luego()
    local ok, ms = pcall(hl.get_monitors)
    if ok and ms and #ms > 0 then pcall(hl.timer, function() pcall(IROKAI_ORDENAR_ESCRITORIOS) end, { timeout = 300, type = "oneshot" }) end
end
pcall(IROKAI_ORDENAR_ESCRITORIOS)
ordenar_luego()
for _, ev in ipairs({ "monitor.added", "monitor.removed", "config.reloaded" }) do
    hl.on(ev, ordenar_luego)
end
for i = 1, 9 do
    pcall(hl.unbind, mod .. " + " .. tecla(i))
    pcall(hl.unbind, mod .. " + SHIFT + " .. tecla(i))
    hl.bind(mod .. " + " .. tecla(i),            function() IROKAI_ESCRITORIO(i) end)                  -- Ir al escritorio 1…9 (de esta pantalla)
    hl.bind(mod .. " + SHIFT + " .. tecla(i),    function() IROKAI_ESCRITORIO(i, true) end)            -- Mover la ventana al escritorio 1…9 (de esta pantalla)
end
hl.bind("ALT + F4",                 hl.dsp.window.close())                                            -- Cerrar ventana (como Windows)
pcall(hl.unbind, "CONTROL + SHIFT + Escape")
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar sistema ''"))  -- Administrador de tareas
pcall(hl.unbind, mod .. " + D")
hl.bind(mod .. " + D",              hl.dsp.window.fullscreen({ mode = 1 }))                           -- Maximizar ventana (se ven la barra y el dock)
hl.bind(mod .. " + SHIFT + F",      hl.dsp.window.fullscreen({ mode = 1 }))                           -- Maximizar ventana
hl.bind(mod .. " + S",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar lanzador ''"))  -- Buscar apps y controlar el dock (como Windows)
-- The terminal always runs on the integrated GPU (nothing to gain on the NVIDIA card, and every frame would be copied)
pcall(hl.unbind, "SUPER + Return")
-- (sin R: «uwsm app -- IROKAI_AVISAR=1 …» fallaba con «Command not found»)
hl.bind("SUPER + Return", hl.dsp.exec_cmd("uwsm app -- ~/.local/bin/irokai _terminal"))   -- Terminal (en la gráfica que dibuja el escritorio)
-- Super+N: tap = next wallpaper · hold = wallpaper carousel
pcall(hl.unbind, mod .. " + N")
hl.bind(mod .. " + K", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar rueda ''"))   -- Rueda de acciones rápidas
hl.bind(mod .. " + O", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar hoy ''"))   -- Hoy: hora, tiempo, calendario, sistema y música
hl.bind(mod .. " + N", hl.dsp.exec_cmd(R .. "_toque-n"), { release = true })                    -- Siguiente fondo (toque)
hl.bind(mod .. " + N", hl.dsp.exec_cmd(R .. "selector"), { long_press = true })                 -- Selector de fondos (mantener)
hl.bind(mod .. " + SHIFT + D",      hl.dsp.exec_cmd(R .. "widgets"))                                   -- Mostrar / ocultar los widgets del escritorio

-- Super+Tab: app switcher (like Cmd+Tab on macOS): hold Super, Tab moves on, releasing Super goes to the app.
-- The workspace overview moves to Super+º.
pcall(hl.unbind, mod .. " + Tab")
pcall(hl.unbind, mod .. " + SHIFT + Tab")
hl.bind(mod .. " + Tab", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador siguiente"))                           -- Cambiar de app
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador anterior"))                    -- Cambiar de app (hacia atrás)
-- releasing Super with the switcher open goes to the chosen app (covers a very quick tap, before the panel has the keyboard)
pcall(hl.unbind, mod .. " + Super_L")
hl.bind(mod .. " + Super_L", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador soltar"), { release = true })   -- (oculto)
pcall(hl.unbind, mod .. " + SHIFT + A")
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar anotar ''"))               -- Anotar la pantalla (dibujar encima)
hl.bind(mod .. " + SHIFT + O", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar enfoque ''"))              -- Enfoque: rondas de trabajo, tareas y temporizadores
pcall(hl.unbind, mod .. " + masculine"); pcall(hl.unbind, mod .. " + grave")
hl.bind(mod .. " + masculine", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar vista ''"))                -- Vista general de escritorios (tecla º)
hl.bind(mod .. " + grave", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar vista ''"))                    -- (oculto) la misma tecla en teclados ingleses

-- Super+Escape was "hyprctl kill" (the next click force-closes a window): pressing Esc to cancel the window switcher
-- while holding Super triggered it by accident. It lives on a combination that's hard to hit by mistake.
pcall(hl.unbind, mod .. " + Escape")
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("qs -c irokai ipc call panel cerrar"))                -- Cerrar el selector de ventanas
hl.bind(mod .. " + CONTROL + SHIFT + Escape", hl.dsp.exec_cmd("hyprctl kill"))                    -- Forzar el cierre de una ventana (clic sobre ella)

-- ── CachyOS base keys that called Noctalia now go to Irokai Shell ──
local qs = "qs -c irokai ipc call "
local function tomar(tecla, orden, opciones)
    pcall(hl.unbind, tecla)
    -- no options means no third argument: "hl.bind(t, a, nil)" crashes Hyprland (caught with --verify-config)
    if opciones then hl.bind(tecla, hl.dsp.exec_cmd(orden), opciones) else hl.bind(tecla, hl.dsp.exec_cmd(orden)) end
end
tomar(mod .. " + Z",        qs .. "panel alternar centro inicio")              -- Centro Irokai (igual que Super + M)
tomar(mod .. " + X",        qs .. "panel alternar rapidos \"\"")               -- ajustes rápidos (wifi, sonido…)
tomar(mod .. " + Space",    qs .. "panel alternar lanzador \"\"")              -- lanzador
tomar(mod .. " + period",   qs .. "panel alternar lanzador .")                -- emojis (en español: «.corazón»)
tomar(mod .. " + L",        qs .. "sesion bloquear")                          -- bloquear
tomar(mod .. " + ALT + C",  qs .. "panel alternar sesion \"\"")                -- menú de apagado
tomar(mod .. " + V",        qs .. "panel alternar lanzador :")                -- portapapeles
tomar(mod .. " + A",        qs .. "panel alternar notificaciones \"\"")        -- avisos y calendario
tomar(mod .. " + SHIFT + W", qs .. "panel alternar fondos \"\"")               -- selector de fondos
tomar(mod .. " + ALT + E",  qs .. "panel alternar escritorios \"\"")           -- cambiar de escritorio entero, viéndolos (ejemplos y los tuyos)
tomar(mod .. " + SHIFT + L", qs .. "ajuste lookSiguiente")                       -- siguiente look (macOS, islas, ventanas, mínimo…)
tomar(mod .. " + P",        R .. "color")                                     -- Cuentagotas: copiar un color
tomar("Print",              R .. "captura zona")                              -- Captura de una zona (se copia)
tomar(mod .. " + Print",    R .. "captura pantalla")                          -- Captura de toda la pantalla (se guarda)
-- volume, brightness and media: direct commands (Irokai Shell's OSD picks them up by itself)
tomar("XF86AudioRaiseVolume",  "sh -c 'wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+; ~/.local/bin/irokai _evento volumen'", { locked = true, repeating = true })
tomar("XF86AudioLowerVolume",  "sh -c 'wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; ~/.local/bin/irokai _evento volumen'", { locked = true, repeating = true })
tomar("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
-- Keyboard backlight (laptop Fn keys): Irokai Shell raises, lowers or toggles it
tomar("XF86KbdBrightnessUp",   qs .. "pantalla teclado +", { locked = true })
tomar("XF86KbdBrightnessDown", qs .. "pantalla teclado -", { locked = true })
tomar("XF86KbdLightOnOff",     qs .. "pantalla teclado alternar", { locked = true })
tomar("XF86AudioMicMute",      "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", { locked = true })
tomar("XF86AudioPlay",         qs .. "musica alternar", { locked = true })
tomar("XF86AudioPause",        qs .. "musica alternar", { locked = true })
tomar("XF86AudioNext",         qs .. "musica siguiente", { locked = true })
tomar("XF86AudioPrev",         qs .. "musica anterior", { locked = true })
tomar("XF86MonBrightnessUp",   qs .. "pantalla brillo +0.05", { locked = true, repeating = true })
tomar("XF86MonBrightnessDown", qs .. "pantalla brillo -0.05", { locked = true, repeating = true })
