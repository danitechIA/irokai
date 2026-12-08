-- 色界 Irokai · integración con Hyprland
-- Carga lo que genera el comando «irokai» (estética, animaciones, sonidos).
-- Este archivo no hace falta tocarlo: cambia las cosas con «irokai menu» (Super+M).

-- NVIDIA dormida (Hyprland 0.57+): al arrancar, Hyprland pregunta a EGL qué gráficas hay y glvnd carga TAMBIÉN el
-- controlador de NVIDIA, que la despierta y la deja despierta toda la sesión (~3-7 W) aunque el escritorio vaya en la
-- Intel (AQ_DRM_DEVICES). Si el escritorio va en la integrada, Hyprland arranca viendo solo el de la Intel (mesa)
-- y, en cuanto ya está en marcha, se devuelve la lista normal: las apps y juegos que abras pueden usar la NVIDIA.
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
pcall(require, "config.irokai.teclado")   -- idiomas del teclado elegidos en el Centro (si los hay; si no, los tuyos)
pcall(require, "config.irokai.raton")     -- ratón y touchpad elegidos en el Centro (si los hay)
pcall(require, "config.irokai.animaciones")

-- Irokai aplica los colores en vivo (hyprctl eval) y recarga él mismo cuando hace falta:
-- sin autorecarga se evitan recargas en cadena (= tirones) al cambiar de fondo.
hl.config({ misc = { disable_autoreload = true } })
-- Si el escritorio (que es también la pantalla de bloqueo) se reinicia con la pantalla bloqueada, puede volver a bloquearla
-- (sin esto Hyprland enseñaba «the lockscreen app died» y no había dónde escribir la contraseña; 01/12/2026)
hl.config({ misc = { allow_session_lock_restore = true } })
-- Planificación de fotogramas con búfer extra: menos tirones cuando la GPU va al 100 %
-- (transiciones de fondo, desenfoque) en gráficas integradas.
hl.config({ render = { new_render_scheduling = true } })
-- Pantalla completa sin apagones: cm_auto_hdr cambiaba el monitor a HDR (pantalla en negro ~1 s al entrar y al salir)
-- y direct_scanout (el valor de CachyOS es 2) parpadea en portátiles con Intel+NVIDIA.
-- send_content_type: avisaba al monitor de que hay «vídeo/juego» en pantalla completa y muchos (AOC, LG…)
-- cambian de modo de imagen y se apagan 1-2 s al entrar y al salir.
hl.config({ render = { cm_auto_hdr = 0, direct_scanout = 0, send_content_type = false } })

-- Lo que depende del modo (juego/ahorro/normal) va en una función: «irokai modo» la vuelve a llamar
-- en vivo (hyprctl eval) en vez de recargar toda la configuración, que redibuja todo de golpe.
function IROKAI_APLICAR_MODO()
local ligero = IROKAI_MODO == "juego" or IROKAI_MODO == "ahorro"   -- modos de rendimiento
hl.config({
    general    = { gaps_in = IROKAI_HUECO_IN or 5, gaps_out = IROKAI_HUECO_OUT or 12, border_size = IROKAI_BORDE or 2 },
    decoration = {
        rounding = IROKAI_REDONDEO or 10, rounding_power = 2.5,
        active_opacity = ligero and 1 or 0.96, inactive_opacity = ligero and 1 or 0.9,
        shadow = { enabled = not ligero, range = 14, render_power = 3, offset = { 0, 4 }, color = "rgba(0a0a12aa)", color_inactive = "rgba(0a0a1244)" },
        -- desenfoque optimizado: 2 pasadas dan casi el mismo aspecto que 3 con bastante menos GPU
        blur   = { enabled = not ligero, size = 6, passes = 2, noise = 0.02, contrast = 1.05, brightness = 0.9, vibrancy = 0.2, popups = true, special = false, xray = false },
    },
})
end
IROKAI_APLICAR_MODO()

-- Sonidos al abrir/cerrar ventanas y cambiar de escritorio (irokai sonidos todo). Se reproducen directamente: muy ligero.
if IROKAI_SONIDO_CMD then   -- IROKAI_SONIDOS se mira al sonar: así el modo puede cambiarlo en vivo
    local function sonar(f) if IROKAI_SONIDOS and f and f ~= "" then hl.exec_cmd(IROKAI_SONIDO_CMD .. f) end end
    hl.on("window.open",      function() sonar(IROKAI_SND_ABRIR) end)
    hl.on("window.close",     function() sonar(IROKAI_SND_CERRAR) end)
    hl.on("workspace.active", function() sonar(IROKAI_SND_ESCRITORIO) end)
end

-- Widgets del escritorio (visualizador «ondas», reloj…) solo cuando se ve el escritorio: tapados por ventanas
-- translúcidas, el visualizador obliga a redibujar el desenfoque de todas en cada fotograma mientras suena música
-- (GPU Intel ~60 % a 870 MHz → ~17 % a 230 MHz, medido el 26/10/2026). Se ocultan si en TODAS las pantallas el
-- escritorio activo tiene ventanas. Solo se mira al abrir/cerrar/mover ventanas o cambiar de escritorio.
local widgets_visibles = nil
-- ¿hay una esfera puesta? Sin ella, el plugin avisa «Place an NCS Visualizer widget first» con cada orden
local function hay_orbe()
    local f = io.open((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/noctalia/settings.toml")
    if not f then return false end
    local t = f:read("a"); f:close()
    return t:find('tausif/ncs%-visualizer:orb', 1) ~= nil
end
local function orbe(estado)
    if hay_orbe() then hl.exec_cmd("noctalia msg plugin tausif/ncs-visualizer:service all " .. estado .. " >/dev/null 2>&1") end
end
local widgets_turno = 0      -- cada revisión anula los «mostrar» pendientes de las anteriores
local function widgets_poner(ver)
    -- Irokai 3.0: los widgets los esconde el propio Irokai Shell, pantalla a pantalla (ver modulos/widgets/Widgets.qml)
    if IROKAI_SHELL ~= false then return end
    if widgets_visibles == ver then return end
    widgets_visibles = ver
    hl.exec_cmd("noctalia msg desktop-widgets-" .. (ver and "show" or "hide"))
    -- el servicio de Irokai descansa mientras no se ven (un juego a pantalla completa lo desactivaba por tardar)
    hl.exec_cmd("noctalia msg plugin irokai/escritorio:servicio all " .. (ver and "activo" or "reposo") .. " >/dev/null 2>&1")
    -- visualizadores que dibuja otro programa en su propia capa (NCS Visualizer)
    orbe(ver and "on" or "off")
end
-- solo_video: mira solo la pantalla del vídeo de fondo. Con varias pantallas mpvpaper va solo en la principal (la
-- externa: «salida_animado» de bin/irokai); antes se miraban todas y, con ventanas tapando el vídeo y el portátil
-- vacío, seguía reproduciéndose sin que nadie lo viera
local function pantalla_video(ms)
    if #ms <= 1 then return nil end
    for _, m in ipairs(ms) do
        local n = tostring(m.name or "")
        if not (n:find("^eDP") or n:find("^LVDS") or n:find("^DSI")) then return n end
    end
    return tostring(ms[1].name or "")
end
local function escritorio_tapado(solo_video)
    local con_ventanas = {}   -- escritorios activos con alguna ventana a la vista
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
-- Fondo animado: con ventanas encima se congela. mpvpaper -p solo pausa si lo tapan del todo, y una ventana translúcida
-- no cuenta: el vídeo seguía y Hyprland rehacía el desenfoque de la ventana en cada fotograma (medido: 42 % → 8 %).
-- En modo juego/ahorro ya está congelado por «irokai modo»: aquí no se reanuda.
local function animado_revisar(dir)
    local f = io.open(dir .. "modo"); local modo = f and f:read("*l") or "normal"; if f then f:close() end
    if modo ~= "normal" then animado_parado = false; return end
    local tapado = escritorio_tapado(true)
    if not tapado and not animado_parado then return end   -- a la vista y sin congelar: nada que hacer
    animado_parado = tapado
    hl.exec_cmd("pkill -" .. (tapado and "STOP" or "CONT") .. " -x mpvpaper")   -- repetir STOP no cuesta (el vídeo puede ser nuevo)
end
function IROKAI_REVISAR_WIDGETS()
    -- ocultos a mano («irokai widgets»): no volver a enseñarlos
    local dir = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/irokai/"
    animado_revisar(dir)
    local f = io.open(dir .. ".widgets-ocultos")
    if f then f:close(); widgets_visibles = nil; return end
    widgets_turno = widgets_turno + 1
    -- «siempre a la vista» (Centro → Escritorio): el usuario prefiere verlos aunque gasten más gráfica
    -- La esfera (otro programa) se para igual con ventanas encima: con una ventana translúcida delante, Hyprland
    -- vuelve a desenfocar todo lo de detrás en cada fotograma (medido: gráfica Intel del 8 % al 47 % solo por ella)
    f = io.open(dir .. ".widgets-siempre")
    if f then
        f:close(); widgets_poner(true)
        if escritorio_tapado() then orbe("off") else orbe("on") end
        return
    end
    if escritorio_tapado() then
        widgets_poner(false)
        -- apagar la esfera se repite siempre (no cuesta nada): si el servicio no estaba listo, la orden se perdía
        orbe("off")
        return
    end
    -- Mostrar, solo si el escritorio sigue a la vista 1,2 s después: al pasar rápido por escritorios vacíos
    -- (Super+1/2/3 seguidos) encender y apagar el visualizador en cada cambio disparaba la gráfica (picos del 73 %).
    local turno = widgets_turno
    hl.timer(function()
        if turno == widgets_turno and not escritorio_tapado() then widgets_poner(true) end
    end, { timeout = 1200, type = "oneshot" })
end
-- los eventos llegan antes de que Hyprland actualice las ventanas del escritorio: se mira 200 ms después
local function revisar_luego() hl.timer(IROKAI_REVISAR_WIDGETS, { timeout = 200, type = "oneshot" }) end
for _, ev in ipairs({ "window.open", "window.close", "window.move_to_workspace", "workspace.active" }) do
    pcall(hl.on, ev, revisar_luego)
end
IROKAI_REVISAR_WIDGETS()

-- Fondo y widgets del escritorio sin animación de capa: cuando Noctalia cambia de fondo, Hyprland animaba la capa
-- nueva («layersIn slide») y el fondo anterior daba un salto de arriba abajo antes de la transición (dos animaciones a la vez).
hl.layer_rule({ name = "irokai-fondo-sin-anim", match = { namespace = "^(noctalia-wallpaper.*|noctalia-desktop-widget.*|mpvpaper|irokai-fondo|irokai-widgets)$" }, no_anim = true })

-- Ventanas flotantes de Irokai (menú, selector de fondos, atajos…)
hl.window_rule({ match = { class = "^(irokai-menu)$" }, float = true, center = true, size = { "monitor_w*0.55", "monitor_h*0.62" }, pin = true })
pcall(require, "config.irokai-atajos")
pcall(require, "config.irokai-atajos-usuario")   -- tus cambios de atajos (Centro → Atajos), si los hay

-- Minimizadas (Super+Alt+↓): si el grupo se muestra (clic en el dock, Alt+Tab…), solo vuelve la
-- ventana elegida y el resto se esconde; así ninguna app «se repite» en todos los escritorios.
hl.on("workspace.special_active", function() hl.exec_cmd("~/.local/bin/irokai _restaurar-activa") end)

-- Peticiones que esperan respuesta (LocalSend: «X quiere enviarte un archivo») siempre a la vista: la app marca su
-- ventana como urgente y, si estaba en otro escritorio, no te enterabas y el envío se quedaba esperando (05/12/2026).
-- Se trae la ventana al escritorio en el que estás y se pone delante, sin cambiarte de escritorio.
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

-- Vídeos y juegos a pantalla completa no cuentan como inactividad: la pantalla no se apaga ni se bloquea (ver [idle] de Noctalia)
hl.window_rule({ name = "irokai-sin-reposo-pantalla-completa", match = { class = ".*" }, idle_inhibit = "fullscreen" })

-- Spotify siempre opaco: al aparecer redibuja la ventana entera (Chromium) y, translúcido, obligaba a rehacer el
-- desenfoque de todo lo que tiene detrás en cada fotograma. Cambiar de escritorio rápido: ~40 % → ~34 % de GPU.
hl.window_rule({ name = "irokai-spotify-opaco", match = { class = "^(spotify|Spotify)$" }, opacity = "1 override 1 override" })

-- VS Code translúcido con desenfoque (como la terminal). No modifica VS Code: lo hace Hyprland.
hl.window_rule({ match = { class = "^(com\\.microsoft\\.VSCode|code|Code|code-oss|codium|VSCodium)$" }, opacity = "0.95 0.90" })

-- Gráfica del escritorio: con el escritorio en la NVIDIA se apagan las pantallas de la integrada (sin copias
-- por la CPU). Se revisa al conectar o desconectar una pantalla; sin eventos no gasta nada.
pcall(require, "config.irokai.gpu")
-- Un solo manejador para conectar/desconectar pantallas: modo de pantallas, gráfica y fondo animado, EN ORDEN
-- (antes eran dos procesos a la vez, «pantallas restaurar» e «irokai _monitor-nuevo», y podían recargar a la vez)
hl.on("monitor.added", function() hl.exec_cmd("~/.local/bin/irokai _monitor-evento") end)
hl.on("monitor.removed", function() hl.exec_cmd("~/.local/bin/irokai _monitor-evento") end)

-- Calidad de efectos («irokai rendimiento»): va al final para ajustar desenfoque y sombras
pcall(require, "config.irokai.rendimiento")
pcall(require, "config.irokai.mosaico")       -- Irokai 3: mosaico o ventanas flotantes (Ajustes rápidos)

-- Irokai Shell (3.0): desenfoque detrás de los paneles cuando se elige «cristal»; sin animación propia de Hyprland
-- (las animaciones las hace el shell) y el fondo sin animar
hl.layer_rule({ name = "irokai-shell", match = { namespace = "^irokai-(barra|barra2|dock|avisos|osd)$" }, no_anim = true, blur = true, ignore_alpha = 0.3 })
-- los paneles (pantalla completa) hacen su cristal ellos mismos: una captura desenfocada al abrir (componentes/Panel.qml).
-- Con el desenfoque de Hyprland, cada fotograma del scroll volvía a desenfocar toda la pantalla: ~45 fps en la Intel
hl.layer_rule({ name = "irokai-paneles", match = { namespace = "^irokai-(rapidos|lanzador|centro|notificaciones|hoy|rueda|sesion|fondos|sistema|vista|atajos|cambiador|imagenes|letras)$" }, no_anim = true })
-- sin desenfoque (taparía toda la pantalla) pero sin animación de Hyprland: el fondo, los widgets, anotar y el recorte de captura
hl.layer_rule({ name = "irokai-shell-fondo", match = { namespace = "^irokai-(fondo|widget.*|anotar|captura)$" }, no_anim = true })
