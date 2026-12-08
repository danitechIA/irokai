-- Atajos básicos (los de Irokai están en irokai-atajos.lua: Super+H los enseña todos)
local mainMod = "SUPER"
local noctCall = "noctalia msg "
local f = io.open("/usr/bin/uwsm"); local launchPrefix = f and "uwsm app -- " or ""; if f then f:close() end

-- Teclas del 1 al 0 por posición (funciona también en teclados AZERTY)
local function digitCode(d) return "code:" .. (d == 0 and 19 or (9 + d)) end

-- Ventanas
hl.bind(mainMod .. " + Q",           hl.dsp.window.close())
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + Left",        hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + Right",       hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + Up",          hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + Down",        hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + Left",  hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + Up",    hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + Down",  hl.dsp.window.move({ direction = "d" }))
hl.bind("ALT + Tab",                 hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + Tab",         hl.dsp.exec_cmd(noctCall .. "window-switcher"))
hl.bind(mainMod .. " + V",           hl.dsp.exec_cmd(noctCall .. "panel-toggle clipboard"))   -- historial del portapapeles (como en CachyOS)
hl.bind(mainMod .. " + mouse:272",   hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273",   hl.dsp.window.resize(), { mouse = true })

-- Programas
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(launchPrefix .. TERMINAL))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(launchPrefix .. FILE_MANAGER))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(launchPrefix .. BROWSER))

-- Escritorios: Super+número va, Super+Shift+número manda la ventana
for d = 1, 9 do
    hl.bind(mainMod .. " + " .. digitCode(d),             hl.dsp.focus({ workspace = d }))
    hl.bind(mainMod .. " + SHIFT + " .. digitCode(d),     hl.dsp.window.move({ workspace = d }))
end
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Volumen, brillo y música (Noctalia enseña el indicador)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(noctCall .. "volume-up"),   { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(noctCall .. "volume-down"), { repeating = true, locked = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(noctCall .. "volume-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(noctCall .. "brightness-up"),   { repeating = true, locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noctCall .. "brightness-down"), { repeating = true, locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
