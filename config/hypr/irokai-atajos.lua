-- 色界 Irokai · atajos de teclado
-- El texto tras «--» es la descripción que sale en «irokai atajos» (Super+H).
local mod = "SUPER"
local R   = "IROKAI_AVISAR=1 ~/.local/bin/irokai "   -- (si falla, lo dice con un aviso: desde una tecla nadie ve la salida)

-- Menús
hl.bind(mod .. " + M",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar centro inicio"))   -- Centro Irokai (todo en un sitio)
hl.bind(mod .. " + Y",              hl.dsp.exec_cmd("qs -c irokai ipc call panel abrir centro estetica")) -- Elegir estética
hl.bind(mod .. " + H",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar atajos ''"))   -- Ver todos los atajos (con buscador)
pcall(hl.unbind, mod .. " + W")
hl.bind(mod .. " + W",              hl.dsp.exec_cmd(R .. "app-rapida"))             -- Abrir tu navegador o app (se elige en Ajustes)
hl.bind(mod .. " + ALT + G",        hl.dsp.exec_cmd(R .. "guia"))                   -- Abrir la guía

-- Capturas como en Windows
hl.bind(mod .. " + ALT + R",        hl.dsp.exec_cmd(R .. "grabar"))                 -- Grabar la pantalla con sonido (otra vez = parar)
hl.bind(mod .. " + SHIFT + T",      hl.dsp.exec_cmd(R .. "texto"))                  -- Copiar el texto de una zona de la pantalla
hl.bind(mod .. " + CONTROL + T",    hl.dsp.exec_cmd(R .. "texto traducir"))         -- Traducir el texto de una zona al español (usa internet)
hl.bind(mod .. " + SHIFT + S",      hl.dsp.exec_cmd("qs -c irokai ipc call captura editar"))      -- Captura con editor: zona, dibujar, copiar o guardar

-- Fondos
hl.bind(mod .. " + SHIFT + N",      hl.dsp.exec_cmd(R .. "fondo aleatorio"))        -- Fondo aleatorio
hl.bind(mod .. " + CONTROL + N",    hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar fondos ''"))  -- Elegir fondo con vista previa
hl.bind(mod .. " + ALT + W",        hl.dsp.exec_cmd(R .. "animado siguiente"))      -- Siguiente fondo animado
hl.bind(mod .. " + CONTROL + W",    hl.dsp.exec_cmd(R .. "animado parar"))          -- Quitar fondo animado

-- Pantallas, sonidos, animaciones, tema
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

-- Paneles extra de Irokai Shell (chuleta, letras) y actualizaciones
hl.bind(mod .. " + SHIFT + H",      hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar atajos ''")) -- Chuleta visual de atajos
hl.bind(mod .. " + SHIFT + M",      hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar letras ''"))        -- Letras de la canción (karaoke)
hl.bind(mod .. " + SHIFT + U",      hl.dsp.exec_cmd("kitty --hold -e ~/.local/bin/irokai actualizar"))          -- Actualizaciones del sistema (con instantánea y retención)

-- ── Como en Windows / GNOME / KDE (más fácil de recordar) ──
-- Super+1…9 → escritorio 1…9   ·   Super+Shift+1…9 → mover la ventana a ese escritorio
local function tecla(n) return "code:" .. (n == 0 and 19 or (9 + n)) end
for i = 1, 9 do
    pcall(hl.unbind, mod .. " + " .. tecla(i))
    pcall(hl.unbind, mod .. " + SHIFT + " .. tecla(i))
    hl.bind(mod .. " + " .. tecla(i),            hl.dsp.focus({ workspace = i }))                       -- Ir al escritorio 1…9
    hl.bind(mod .. " + SHIFT + " .. tecla(i),    hl.dsp.window.move({ workspace = i }))                 -- Mover la ventana al escritorio 1…9
end
hl.bind("ALT + F4",                 hl.dsp.window.close())                                            -- Cerrar ventana (como Windows)
pcall(hl.unbind, "CONTROL + SHIFT + Escape")
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar sistema ''"))  -- Administrador de tareas
pcall(hl.unbind, mod .. " + D")
hl.bind(mod .. " + D",              hl.dsp.window.fullscreen({ mode = 1 }))                           -- Maximizar ventana (se ven la barra y el dock)
hl.bind(mod .. " + SHIFT + F",      hl.dsp.window.fullscreen({ mode = 1 }))                           -- Maximizar ventana
hl.bind(mod .. " + S",              hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar lanzador ''"))  -- Buscar apps y controlar el dock (como Windows)
-- La terminal se queda siempre en la gráfica integrada (en la NVIDIA no gana nada y copiaría cada fotograma)
pcall(hl.unbind, "SUPER + Return")
hl.bind("SUPER + Return", hl.dsp.exec_cmd("uwsm app -- ~/.local/bin/irokai _terminal"))   -- (sin R: «uwsm app -- IROKAI_AVISAR=1 …» fallaba con «Command not found»)  -- Terminal (en la gráfica que dibuja el escritorio)
-- Super+N: un toque = siguiente fondo · mantener = selector de fondos en carrusel
pcall(hl.unbind, mod .. " + N")
hl.bind(mod .. " + K", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar rueda ''"))   -- Rueda de acciones rápidas
hl.bind(mod .. " + O", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar hoy ''"))   -- Hoy: hora, tiempo, calendario, sistema y música
hl.bind(mod .. " + N", hl.dsp.exec_cmd(R .. "_toque-n"), { release = true })                    -- Siguiente fondo (toque)
hl.bind(mod .. " + N", hl.dsp.exec_cmd(R .. "selector"), { long_press = true })                 -- Selector de fondos (mantener)
hl.bind(mod .. " + SHIFT + D",      hl.dsp.exec_cmd(R .. "widgets"))                                   -- Mostrar / ocultar los widgets del escritorio

-- Super+Tab: cambiar de app (como Cmd+Tab en macOS): mantén Super, Tab avanza, soltar Super va a la app.
-- La vista general de escritorios pasa a Super+º.
pcall(hl.unbind, mod .. " + Tab")
pcall(hl.unbind, mod .. " + SHIFT + Tab")
hl.bind(mod .. " + Tab", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador siguiente"))                           -- Cambiar de app
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador anterior"))                    -- Cambiar de app (hacia atrás)
-- al soltar Super con el cambiador abierto, ir a la app elegida (por si el panel aún no tenía el teclado: toque muy rápido)
pcall(hl.unbind, mod .. " + Super_L")
hl.bind(mod .. " + Super_L", hl.dsp.exec_cmd("qs -c irokai ipc call cambiador soltar"), { release = true })   -- (oculto)
pcall(hl.unbind, mod .. " + SHIFT + A")
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar anotar ''"))               -- Anotar la pantalla (dibujar encima)
pcall(hl.unbind, mod .. " + masculine"); pcall(hl.unbind, mod .. " + grave")
hl.bind(mod .. " + masculine", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar vista ''"))                -- Vista general de escritorios (tecla º)
hl.bind(mod .. " + grave", hl.dsp.exec_cmd("qs -c irokai ipc call panel alternar vista ''"))                    -- (oculto) la misma tecla en teclados ingleses

-- Super+Escape era «hyprctl kill» (el siguiente clic cierra a la fuerza una ventana): con Super pulsado en el
-- selector de ventanas, Esc para cancelar lo activaba sin querer. Se pasa a una combinación difícil de pulsar.
pcall(hl.unbind, mod .. " + Escape")
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("qs -c irokai ipc call panel cerrar"))                -- Cerrar el selector de ventanas
hl.bind(mod .. " + CONTROL + SHIFT + Escape", hl.dsp.exec_cmd("hyprctl kill"))                    -- Forzar el cierre de una ventana (clic sobre ella)

-- ── Irokai 3.0: las teclas de la base de CachyOS que antes llamaban a Noctalia, ahora a Irokai Shell ──
local qs = "qs -c irokai ipc call "
local function tomar(tecla, orden, opciones)
    pcall(hl.unbind, tecla)
    -- sin opciones, sin tercer argumento: «hl.bind(t, a, nil)» tumbaba Hyprland (visto con --verify-config)
    if opciones then hl.bind(tecla, hl.dsp.exec_cmd(orden), opciones) else hl.bind(tecla, hl.dsp.exec_cmd(orden)) end
end
tomar(mod .. " + Z",        qs .. "panel alternar centro inicio")              -- Centro Irokai (como Super + M; antes eran los ajustes de Noctalia)
tomar(mod .. " + X",        qs .. "panel alternar rapidos \"\"")               -- ajustes rápidos (wifi, sonido…)
tomar(mod .. " + Space",    qs .. "panel alternar lanzador \"\"")              -- lanzador
tomar(mod .. " + period",   qs .. "panel alternar lanzador .")                -- emojis (en español: «.corazón»)
tomar(mod .. " + L",        qs .. "sesion bloquear")                          -- bloquear
tomar(mod .. " + ALT + C",  qs .. "panel alternar sesion \"\"")                -- menú de apagado
tomar(mod .. " + V",        qs .. "panel alternar lanzador :")                -- portapapeles
tomar(mod .. " + A",        qs .. "panel alternar notificaciones \"\"")        -- avisos y calendario
tomar(mod .. " + SHIFT + W", qs .. "panel alternar fondos \"\"")               -- selector de fondos
tomar(mod .. " + SHIFT + L", qs .. "ajuste lookSiguiente")                       -- siguiente look (macOS, islas, ventanas, mínimo…)
tomar("Print",              "sh -c 'grim -g \"$(slurp)\" - | wl-copy --type image/png && notify-send -a Irokai \"Captura copiada\"'")
-- (la carpeta de imágenes del sistema: ~/Imágenes en español, ~/Pictures en inglés; antes siempre ~/Imágenes)
tomar(mod .. " + Print",    "sh -c 'd=\"$(xdg-user-dir PICTURES 2>/dev/null)\"; [ -n \"$d\" ] || d=\"$HOME/Imágenes\"; mkdir -p \"$d\"; f=\"$d/captura-$(date +%F-%H%M%S).png\"; grim \"$f\" && wl-copy --type image/png < \"$f\" && notify-send -a Irokai \"Captura guardada\" \"$f\"'")
-- volumen, brillo y música: directos (el OSD de Irokai Shell los enseña solo)
tomar("XF86AudioRaiseVolume",  "sh -c 'wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+; ~/.local/bin/irokai _evento volumen'", { locked = true, repeating = true })
tomar("XF86AudioLowerVolume",  "sh -c 'wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; ~/.local/bin/irokai _evento volumen'", { locked = true, repeating = true })
tomar("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
-- Luz del teclado (teclas Fn de los portátiles): Irokai Shell la sube, la baja o la apaga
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
