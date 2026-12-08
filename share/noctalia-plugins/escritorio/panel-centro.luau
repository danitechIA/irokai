--!nonstrict
-- 色界 Irokai Escritorio · «Centro Irokai» (Super+M): todo Irokai en un panel nativo, sin terminal.
--   Inicio: acciones rápidas · Estética · Ajustes · Atajos (con buscador)
-- Abrir en una pestaña: noctalia msg panel-open irokai/escritorio:panel-centro <inicio|escritorio|estetica|apariencia|ajustes|arranque|atajos|bienvenida[-N]|editor>
--   o con un resultado a la vista: … panel-centro diagnostico|apps
local C = require("./comun.luau")
local render

local HOME = noctalia.getenv("HOME") or ""
local IROKAI = HOME .. "/.local/bin/irokai"
local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

local AP = C.ap()     -- aspecto elegido en Apariencia → «Paneles de Irokai» (se relee en cada render)
local pestana = "inicio"
local paso = 1        -- paso de la bienvenida
local datos = nil
local busca = ""
local apar = nil      -- catálogo de «Apariencia» (irokai apariencia catalogo)
local wids = nil      -- widgets de Irokai con sus ajustes (irokai apariencia widgets)
local widSel = nil    -- el widget abierto en la pestaña Widgets (⚙ en un widget → ese)
local widTipo = nil   -- sin id (Noctalia no lo da): se abre el primero de este tipo
local widTexto = {}   -- textos a medio escribir (ciudad extra…)
local vis = nil       -- visualizadores del escritorio (irokai visualizador estado)
local arr = nil       -- pestaña «Arranque»: lo que arranca al iniciar sesión (irokai arranque listar)
local arrApps, arrBusca, arrAviso, arrConfirma = nil, "", nil, nil   -- «Añadir una app» abierto (lista de apps) · filtro · último resultado

local function cargar()
  noctalia.runAsync(shq(IROKAI) .. " _centro-json", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then datos = d end
    render()
  end)
end

local function cargarApariencia()
  noctalia.runAsync(shq(IROKAI) .. " apariencia catalogo", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then apar = d end
    render()
  end)
end
local function cargarArranque()
  noctalia.runAsync(shq(IROKAI) .. " arranque listar", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then arr = d end
    render()
  end)
end
local function cambiarArranque(orden, id)
  noctalia.runAsync(shq(IROKAI) .. " arranque " .. orden .. " " .. shq(id) .. " 2>&1", function(r)
    arrAviso = (r.stdout or ""):gsub("%s+$", ""); cargarArranque()
  end)
end
local function cargarWids()
  noctalia.runAsync(shq(IROKAI) .. " apariencia widgets", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then
      wids = d
      if widTipo and not widSel then for _, x in ipairs(d) do if x.tipo == widTipo then widSel = x.id; break end end end
      widTipo = nil
    end
    render()
  end)
end
local function cargarVis()
  noctalia.runAsync(shq(IROKAI) .. " visualizador estado", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then vis = d end
    render()
  end)
end

-- ejecutar: «cerrar» primero cuando la acción necesita la pantalla libre (capturas, zona…)
local function ejecutar(cmd, cerrar, recargar)
  -- (captura, copiar texto y cuentagotas esperan 0,35 s: lo que tarda el panel en irse; si no, salía en la pantalla congelada)
  if cerrar then   -- apps y terminales: en su propia sesión (setsid). Si no, Noctalia las mataba a los ~3 s al cerrar el panel
    panel.close(); noctalia.runAsync("setsid -f sh -c " .. shq(cmd .. " >/dev/null 2>&1") .. " >/dev/null 2>&1"); return
  end
  noctalia.runAsync(cmd .. " >/dev/null 2>&1", function() if recargar then cargar() end end)
end
-- Cambiar widgets/visualizadores/apariencia reescribe settings.toml y Noctalia cierra el panel al recargarlo:
-- tras el cambio se vuelve a pedir en la misma pestaña (si sigue abierto, panel-open no hace nada).
local function sinCerrar(cmd, despues)
  local volver = pestana == "bienvenida" and "bienvenida-sigue" or pestana   -- la bienvenida sigue en su paso
  noctalia.runAsync(cmd .. " >/dev/null 2>&1; sleep 0.4; noctalia msg panel-open irokai/escritorio:panel-centro " .. volver .. " >/dev/null 2>&1",
    function() if despues then despues() end end)
end
-- Órdenes que recargan la configuración de Noctalia (la ciudad del tiempo): al recargar, Noctalia mata lo que lanzó el
-- panel y la orden se quedaba a medias. Van aparte (setsid), dejan su salida y su código en un archivo y se lee al acabar.
local function aparte(cmd, fin)
  local f = HOME .. "/.cache/irokai/.centro-tarea"
  noctalia.runAsync("rm -f " .. shq(f) .. "; setsid -f sh -c " .. shq(cmd .. " > " .. f .. " 2>&1; echo \"##$?\" >> " .. f) .. " >/dev/null 2>&1")
  local n = 0
  local function mirar()
    n = n + 1
    local t = noctalia.readFile(f) or ""
    local c = t:match("##(%d+)%s*$")
    if c then fin(tonumber(c), (t:gsub("##%d+%s*$", "")))
    elseif n < 50 then noctalia.runAsync("sleep 0.3", mirar)
    else fin(1, "No ha respondido a tiempo") end
  end
  noctalia.runAsync("sleep 0.3", mirar)
end
local function irokai(args, cerrar, recargar) ejecutar(shq(IROKAI) .. " " .. args, cerrar, recargar) end
-- Resultado de un comando de Irokai dentro del propio Centro (diagnóstico, estado de las apps), sin terminal
local salida = nil   -- { titulo, lineas, cargando }
local function verSalida(titulo, args)
  salida = { titulo = titulo, lineas = {}, cargando = true }; render()
  noctalia.runAsync(shq(IROKAI) .. " " .. args .. " 2>&1 | sed 's/\x1b\[[0-9;]*m//g'", function(r)
    if not salida or salida.titulo ~= titulo then return end
    salida.cargando = false
    for l in string.gmatch(r.stdout or "", "[^\n]+") do salida.lineas[#salida.lineas + 1] = l end
    render()
  end)
end
local function terminal(args) ejecutar("kitty --class irokai-menu -e " .. shq(IROKAI) .. " " .. args, true) end
local function terminalAbierta(args) ejecutar("kitty --class irokai-menu --hold -e " .. shq(IROKAI) .. " " .. args, true) end  -- deja leer el resultado

-- ── piezas ──
-- Resaltado al pasar el ratón: onHover NUNCA redibuja (cuelga Noctalia); solo anota y update() repinta después.
local sobre, sucio = nil, false
local function hover(clave)
  return function(estado)
    local nuevo = (estado == true or estado == "true") and clave or (sobre == clave and nil or sobre)
    if nuevo ~= sobre then sobre = nuevo; sucio = true end
  end
end
function update() if sucio then sucio = false; pcall(render) end end

local function tecla(t)   -- atajo de teclado como una «tecla» pequeña
  return ui.row({ gap = 0, paddingH = 6, paddingV = 2, radius = 6, fill = "on_surface/0.08", border = "outline/0.25", borderWidth = 1 }, {
    ui.label({ text = t, fontSize = 9, fontWeight = "bold", color = "on_surface_variant", maxLines = 1 }),
  })
end

-- tono de cada sección: los tres colores de la paleta del fondo (primario, secundario, terciario) → más vida
local tono = "primary"
-- Buscador de todo (cabecera del Centro): mientras busca, filaAjuste y accion apuntan las filas que coinciden en
-- «captura», con su control de verdad: se cambian desde los resultados. Una opción nueva sale sola en el buscador.
local buscaTodo, buscaPest, buscaGen = "", nil, 0
local captura = nil
local SIN_TILDE = { ["\161"] = "a", ["\169"] = "e", ["\173"] = "i", ["\179"] = "o", ["\186"] = "u", ["\188"] = "u", ["\177"] = "n",
  ["\129"] = "a", ["\137"] = "e", ["\141"] = "i", ["\147"] = "o", ["\154"] = "u", ["\145"] = "n" }
local function plano(x)   -- minúsculas y sin tildes, en una sola pasada (el límite de CPU de Noctalia es corto)
  return (tostring(x or ""):lower():gsub("\195([\128-\191])", function(c) return SIN_TILDE[c] or "" end))
end
local palabras = {}   -- las de buscaTodo, ya sin tildes (se calculan una vez por render)
local function coincide(...)   -- todas las palabras buscadas en el texto (en cualquier orden, sin tildes)
  local partes = {}
  for i = 1, select("#", ...) do local x = select(i, ...); if x ~= nil then partes[#partes + 1] = tostring(x) end end   -- sub o atajo pueden ser nil
  local t = plano(table.concat(partes, " "))
  for _, w in ipairs(palabras) do if not t:find(w, 1, true) then return false end end
  return true
end
local function apuntar(el, ...)
  if captura and coincide(captura.nombre, captura.seccion, ...) then captura.res[#captura.res + 1] = { p = captura.p, el = el, tarjeta = captura.tarjeta } end
  return el
end
local accionBase
local function accion(clave, icono, titulo, sub, onClick, activo, atajo)
  if captura then captura.tarjeta = true; local el = accionBase(clave, icono, titulo, sub, onClick, activo, atajo); apuntar(el, titulo, sub, atajo); captura.tarjeta = false; return el end
  return accionBase(clave, icono, titulo, sub, onClick, activo, atajo)
end
accionBase = function(clave, icono, titulo, sub, onClick, activo, atajo)
  local h = sobre == clave
  local t = C.tono(AP, tono)
  local relleno, borde = C.tarjeta(AP, t, activo, h)
  return ui.column({ key = clave, gap = C.hueco(AP, 8), align = "start", padding = C.hueco(AP, 12), radius = 16, width = 158,
      height = AP.TEXTO == "grande" and 116 or (AP.DENSIDAD == "compacta" and 92 or 104),
      fill = relleno, border = borde, borderWidth = 1,
      onClick = onClick, onHover = hover(clave), tooltip = sub }, {
    ui.row({ gap = 0, align = "center", width = 134 }, {   -- ancho interior de la tarjeta: la tecla queda a la derecha
      ui.row({ width = 34, height = 34, radius = 17, align = "center", justify = "center",
          fill = (activo or h) and t or (t .. "/0.28") }, {
        ui.glyph({ name = icono, size = 18, color = (activo or h) and ("on_" .. t) or t }),
      }),
      ui.spacer({ flexGrow = 1 }),
      atajo and tecla(atajo) or ui.spacer({}),
    }),
    ui.label({ text = titulo, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface", maxLines = 1 }),
    ui.label({ text = sub, fontSize = C.fs(AP, 10), color = "on_surface_variant", maxLines = 1 }),
  })
end

local nRejilla = 0   -- clave distinta para cada rejilla del mismo render (varias hermanas con «rejilla» mezclaban su estado)
local function rejilla(items, por)
  nRejilla = nRejilla + 1
  local filas, fila = {}, {}
  for i, it in ipairs(items) do
    fila[#fila + 1] = it
    if #fila == por or i == #items then
      filas[#filas + 1] = ui.row({ key = "f" .. #filas, gap = C.hueco(AP, 10), align = "start" }, fila); fila = {}
    end
  end
  return ui.column({ key = "rejilla" .. nRejilla, gap = C.hueco(AP, 10), align = "start" }, filas)
end

local function titulo(t, kanji, color)   -- sección: kanji en su color de la paleta + nombre; fija el tono de sus tarjetas
  tono = color or "primary"
  if captura then captura.seccion = t end   -- el buscador cuenta también el título de la sección («barras de música»)
  local c = C.tono(AP, tono)
  local kids = {}
  if kanji and AP.KANJI == "true" then kids[#kids + 1] = ui.label({ text = kanji, fontSize = C.fs(AP, 15), fontWeight = "bold", color = c }) end
  kids[#kids + 1] = ui.label({ text = t, fontSize = C.fs(AP, 11), fontWeight = "bold", color = c })
  kids[#kids + 1] = ui.box({ height = 1, flexGrow = 1, fill = c .. "/0.3" })
  return ui.row({ gap = 8, align = "center" }, kids)
end

-- Cabecera: el fondo actual (miniatura con el sello de la estética), su kanji, la estética y accesos rápidos
local function heroe(d)
  local logo = d.logo and noctalia.fileExists(d.logo) and d.logo or nil
  return ui.row({ key = "heroe", gap = 16, align = "center", padding = 14, radius = 20, fill = "primary/0.20", border = "primary/0.5", borderWidth = 1 }, {
    logo and ui.image({ key = "logo", path = logo, width = 84, height = 84, radius = 16, fit = "cover" })
      or ui.box({ width = 84, height = 84, radius = 16, fill = "primary/0.2" }),
    ui.column({ gap = 4, align = "start", flexGrow = 1 }, {
      ui.row({ gap = 10, align = "center" }, {
        ui.label({ text = d.kanji or "色", fontSize = 26, fontWeight = "bold", color = "primary" }),
        ui.label({ text = d.nombreEst or "Irokai", fontSize = 20, fontWeight = "bold", color = "on_surface" }),
      }),
      ui.row({ gap = 6, align = "center" }, {
        ui.glyph({ name = d.animado and "movie" or "photo", size = 13, color = "on_surface_variant" }),
        ui.label({ text = d.fondo or "", fontSize = 12, color = "on_surface_variant", maxLines = 1 }),
      }),
      ui.row({ gap = 6, align = "center" }, {
        ui.button({ text = "Elegir fondo", glyph = "photo", controlSize = "sm", variant = "primary",
          onClick = function() panel.close(); noctalia.runAsync("noctalia msg panel-open irokai/escritorio:panel-fondos") end }),
        ui.button({ text = "Aleatorio", glyph = "arrows-shuffle", controlSize = "sm", variant = "ghost",
          onClick = function() irokai("fondo aleatorio", false, true) end }),
        ui.button({ text = "Animado", glyph = "movie", controlSize = "sm", variant = "ghost",
          onClick = function() irokai("animado siguiente", false, true) end }),
      }),
    }),
  })
end

local function filaAjuste(clave, icono, texto, sub, control)
  local t = C.tono(AP, tono)
  local relleno, borde = C.tarjeta(AP, t, false, false)
  return apuntar(ui.row({ key = clave, gap = 12, align = "center", padding = C.hueco(AP, 12), radius = 16, fill = relleno, border = borde, borderWidth = 1 }, {
    ui.row({ width = 34, height = 34, radius = 17, align = "center", justify = "center", fill = t .. "/0.28" }, {
      ui.glyph({ name = icono, size = 18, color = t }) }),
    ui.column({ gap = 1, align = "start", flexGrow = 1 }, {
      ui.label({ text = texto, fontSize = C.fs(AP, 13), color = "on_surface" }),
      sub and ui.label({ text = sub, fontSize = C.fs(AP, 10), color = "on_surface_variant" }) or ui.spacer({}),
    }),
    control,
  }), texto, sub)
end

-- Interruptores: cada clic invierte el valor REAL (el que llega de Irokai), no el que dice el interruptor. Noctalia guarda
-- su propio estado por clave y, si el valor cambia por otro lado (preset, Deshacer, la terminal), se desfasa y mandaba
-- «encender» a algo ya encendido: el clic no hacía nada.
local function interruptor(clave, valor)
  return ui.toggle({ key = clave .. "t", checked = valor == "si",
    onChange = function() irokai("_ajuste " .. clave .. " " .. (valor == "si" and "no" or "si"), false, true) end })
end

local function selector(clave, opciones, valores, actual, ajusteClave)
  local idx = 0
  for i, v in ipairs(valores) do if v == actual then idx = i - 1 end end   -- ui.select empieza en 0
  return ui.select({ key = clave .. "s", options = opciones, selectedIndex = idx, controlSize = "sm", width = 150,
    onChange = function(i) local v = valores[(i or 0) + 1]; if v then irokai("_ajuste " .. ajusteClave .. " " .. v, false, true) end end })
end

-- ── pestañas ──
-- «Arranque»: como el apartado Inicio del Administrador de tareas de Windows. Cada cosa con su RAM e impacto, y un
-- interruptor; lo necesario para el escritorio, con candado. Los cambios se notan al volver a iniciar sesión.
local function arranque()
  local hijos = {}
  if not arr then return ui.label({ text = "Mirando qué arranca al iniciar sesión…", fontSize = 12, color = "on_surface_variant" }) end
  local total, n = 0, 0
  for _, x in ipairs(arr) do if x.activo and type(x.ram) == "number" then total = total + x.ram end; if x.activo then n = n + 1 end end
  hijos[#hijos + 1] = titulo("Al iniciar sesión", "起", "primary")
  hijos[#hijos + 1] = ui.label({ text = string.format("%d cosas arrancan solas · %d MB en uso ahora. Cada una dice qué es: apaga solo lo marcado «Puedes apagarlo» si no lo usas. Los cambios se notan al volver a iniciar sesión.", n, total),
    fontSize = C.fs(AP, 11), color = "on_surface_variant" })
  if arrAviso and arrAviso ~= "" then hijos[#hijos + 1] = ui.label({ text = arrAviso, fontSize = C.fs(AP, 11), color = "tertiary" }) end
  local colorImpacto = { alto = "error", medio = "tertiary", bajo = "secondary" }
  local CONSEJO = { libre = { "Puedes apagarlo", "secondary" }, dejar = { "Mejor déjalo", "tertiary" }, necesario = { "Necesario", "primary" } }
  local icono = { Hyprland = "terminal-2", App = "app-window", Servicio = "settings-automation" }
  local filas = {}
  for i, x in ipairs(arr) do
    local t = C.tono(AP, x.necesario and "secondary" or "primary")
    local relleno, borde = C.tarjeta(AP, t, false, false)
    local cons = CONSEJO[x.consejo] or CONSEJO.dejar
    local medida = x.origen .. " · " .. (type(x.ram) == "number" and (x.ram .. " MB · impacto " .. x.impacto) or x.impacto)
    local control
    if x.necesario then
      control = ui.row({ tooltip = "No se puede apagar: lo necesita el escritorio" }, { ui.glyph({ name = "lock", size = 16, color = "on_surface_variant" }) })
    elseif arrConfirma == x.id then   -- «mejor déjalo»: hay que confirmarlo
      control = ui.row({ gap = 4, align = "center" }, {
        ui.button({ text = "Apagar igualmente", controlSize = "sm", variant = "outline", onClick = function() arrConfirma = nil; cambiarArranque("apagar", x.id) end }),
        ui.button({ text = "No", controlSize = "sm", variant = "ghost", onClick = function() arrConfirma = nil; render() end }),
      })
    else
      control = ui.toggle({ key = "arr-t" .. x.id, checked = x.activo == true, onChange = function()
        local v = not (x.activo == true)
        if not v and x.consejo == "dejar" then arrConfirma = x.id; render() else cambiarArranque(v and "encender" or "apagar", x.id) end end })
    end
    filas[#filas + 1] = ui.row({ key = "arr" .. x.id, gap = 12, align = "center", padding = C.hueco(AP, 12), radius = 16, fill = relleno, border = borde, borderWidth = 1 }, {
      ui.row({ width = 34, height = 34, radius = 17, align = "center", justify = "center", fill = t .. "/0.28" }, {
        ui.glyph({ name = icono[x.origen] or "player-play", size = 18, color = t }) }),
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.row({ gap = 8, align = "center" }, {
          ui.label({ text = x.nombre, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface", maxLines = 1 }),
          ui.row({ paddingH = 8, paddingV = 2, radius = 8, fill = cons[2] .. "/0.2" }, { ui.label({ text = cons[1], fontSize = C.fs(AP, 10), color = cons[2] }) }),
          colorImpacto[x.impacto] and ui.row({ paddingH = 8, paddingV = 2, radius = 8, fill = colorImpacto[x.impacto] .. "/0.2" }, {
            ui.label({ text = "impacto " .. x.impacto, fontSize = C.fs(AP, 10), color = colorImpacto[x.impacto] }) }) or ui.spacer({}),
        }),
        ui.label({ text = x.explica or "", fontSize = C.fs(AP, 11), color = "on_surface", maxLines = 2 }),
        ui.label({ text = medida, fontSize = C.fs(AP, 10), color = "on_surface_variant", maxLines = 1 }),
      }),
      control,
    })
  end
  hijos[#hijos + 1] = ui.column({ key = "arr-lista", gap = C.hueco(AP, 6), align = "stretch" }, filas)
  hijos[#hijos + 1] = titulo("Añadir una app al inicio", "加", "tertiary")
  if not arrApps then
    hijos[#hijos + 1] = ui.button({ text = "Elegir app…", glyph = "plus", controlSize = "sm", variant = "outline", onClick = function()
      noctalia.runAsync(shq(IROKAI) .. " arranque apps", function(r)
        arrApps = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or {}; render() end) end })
  else
    local lista, q = {}, string.lower(arrBusca or "")
    for _, a in ipairs(arrApps) do
      if #lista < 8 and (q == "" or string.find(string.lower(a.nombre), q, 1, true)) then
        lista[#lista + 1] = ui.row({ key = "ap-" .. a.archivo, gap = 8, align = "center", paddingH = 10, paddingV = 6, radius = 12, fill = "tertiary/0.12" }, {
          ui.label({ text = a.nombre, fontSize = C.fs(AP, 12), color = "on_surface", flexGrow = 1, maxLines = 1 }),
          ui.button({ text = "Añadir", controlSize = "sm", variant = "ghost", onClick = function()
            arrApps = nil; arrBusca = ""; cambiarArranque("anadir", a.archivo) end }),
        })
      end
    end
    hijos[#hijos + 1] = ui.input({ key = "arr-busca", value = arrBusca, placeholder = "Busca la app (Discord, Steam…)", controlSize = "sm", width = 260,
      onChange = function(v) arrBusca = v; render() end })
    hijos[#hijos + 1] = ui.column({ key = "arr-apps", gap = 4, align = "stretch" }, lista)
  end
  return ui.scroll({ key = "arr-sc", flexGrow = 1, gap = C.hueco(AP, 10) }, hijos)
end

local function inicio()
  local d = datos or {}
  local grab = d.grabando
  local function abrirPanel(id) return function() panel.close(); noctalia.runAsync("noctalia msg panel-open irokai/escritorio:" .. id) end end
  local hijos = { heroe(d) }
  if (d.actualizacion or "") ~= "" then   -- versión nueva de Irokai: se ve aquí hasta que se actualice
    hijos[#hijos + 1] = ui.row({ key = "upd", gap = 12, align = "center", padding = 12, radius = 18, fill = "tertiary/0.20", border = "tertiary/0.6", borderWidth = 1 }, {
      ui.row({ width = 40, height = 40, radius = 12, fill = "tertiary", align = "center", justify = "center" }, { ui.glyph({ name = "download", size = 20, color = "on_tertiary" }) }),
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.label({ text = "Irokai " .. d.actualizacion .. " disponible", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Se instala en un momento y, si algo fallara, vuelve sola a la versión anterior", fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.button({ text = "Actualizar ahora", glyph = "download", controlSize = "sm", variant = "primary", onClick = function() terminalAbierta("actualizar comprobar") end }),
    })
  end
  return ui.scroll({ key = "sc-inicio", flexGrow = 1, gap = 14 }, {
    ui.column({ key = "cabecera", gap = 10, align = "stretch" }, hijos),
    titulo("ASPECTO", "美", "primary"),
    rejilla({
      accion("a-est", "palette", "Estética", "Cambia todo el look", function() pestana = "estetica"; render() end),
      accion("a-tema", "moon", "Claro / oscuro", "Tema del sistema", function() ejecutar("noctalia msg theme-mode-toggle") end, false, "Super+Alt+T"),
      accion("a-wid", "layout-dashboard", "Widgets y música", "Mover, barras, esfera…", function() pestana = "escritorio"; cargarVis(); render() end, false, "Super+⇧+E"),
      accion("a-pan", "device-desktop", "Pantallas", "Externa, espejo, posición", function() pestana = "ajustes"; render() end, false, "Super+⇧+P"),
    }, 4),
    titulo("APPS A JUEGO", "連", "secondary"),
    rejilla({
      accion("a-vsc", "brand-vscode", "VS Code", "Configurado y a juego", function() terminalAbierta("vscode") end),
      accion("a-spo", "brand-spotify", "Spotify", "Spicetify · lee el aviso", function() terminalAbierta("spotify-tema activar") end),
      accion("a-dis", "brand-discord", "Discord", "Vesktop · lee el aviso", function() terminalAbierta("discord activar") end),
      accion("a-apps", "apps", "Estado", "Qué apps están a juego", function() verSalida("Apps a juego", "apps") end),
    }, 4),
    titulo("HERRAMIENTAS", "道", "tertiary"),
    rejilla({
      accion("a-cap", "screenshot", "Captura", "De una zona", function() ejecutar("sleep 0.35; noctalia msg screenshot-region", true) end, false, "Super+⇧+S"),
      accion("a-grab", grab and "player-stop" or "player-record", grab and "Parar grabación" or "Grabar pantalla", "Con sonido", function() irokai("grabar", true) end, grab, "Super+Alt+R"),
      accion("a-ocr", "text-scan-2", "Copiar texto", "De la pantalla", function() ejecutar("sleep 0.35; " .. shq(IROKAI) .. " texto", true) end, false, "Super+⇧+T"),
      accion("a-col", "color-picker", "Cuentagotas", "Copiar un color", function() ejecutar("sleep 0.35; hyprpicker -a -n", true) end, false, "Super+P"),
      accion("a-sis", "activity", "Monitor", "Rendimiento y procesos", abrirPanel("panel-sistema"), false, "Ctrl+⇧+Esc"),
      accion("a-mez", "adjustments-horizontal", "Mezclador", "Volumen por app", function() ejecutar("pavucontrol", true) end),
      accion("a-env", "send", "Enviar al móvil", "LocalSend", function() ejecutar("localsend", true) end),
      accion("a-disco", "chart-donut", "Espacio en disco", "Qué ocupa cada carpeta", function() ejecutar("filelight", true) end),
    }, 4),
    titulo("SISTEMA", "整", "primary"),
    rejilla({
      accion("a-upd", "refresh", "Actualizar", "Sistema e Irokai", function() terminal("actualizar") end),
      accion("a-diag", "stethoscope", "Diagnóstico", "Revisa que todo vaya bien", function() verSalida("Diagnóstico", "diagnostico") end),
      accion("a-jue", "device-gamepad-2", "Pack de juegos", "Steam, Lutris, Heroic, MangoHud…", function() irokai("juegos instalar", true) end),
      accion("a-bien", "sparkles", "Bienvenida", "Los primeros pasos otra vez", function() pestana = "bienvenida"; paso = 1; cargarApariencia(); render() end),
      accion("a-limp", "trash", "Limpiar", "Cachés y restos", function() terminal("limpiar") end),
      accion("a-guia", "book", "Guía", "Aprende a usarlo", function() irokai("guia", true) end, false, "Super+Alt+G"),
      accion("a-res", "history", "Restauración", "Copias del sistema", function() ejecutar("btrfs-assistant-launcher || btrfs-assistant", true) end),
      accion("a-part", "server-2", "Discos", "Particiones y USB", function() ejecutar("partitionmanager", true) end),
      accion("a-imp", "printer", "Impresoras", "Añadir y configurar", function() ejecutar("system-config-printer", true) end),
      accion("a-ini", "login", "Inicio de sesión", "Llevar el look al login", function() ejecutar("noctalia msg greeter-sync") end),
    }, 4),
  })
end

local KANJI = { samurai = "侍", sakura = "桜", shonen = "激", calma = "静", montana = "山", manga = "漫", animados = "動",
  anime = "夢", lofi = "夜", mecha = "機", pixel = "画", retro = "昔", cachyos = "色" }
-- ── Editor de estética (Estética → «Editar la actual»): share/estilo_editar.py; las de serie se copian a las tuyas ──
local edit = nil      -- { id, valores, editada, propia, esquemas, animaciones }
local editTexto = {}  -- lo que se está escribiendo (nombre, kanji, color)
local function cargarEditor(id)
  noctalia.runAsync(shq(IROKAI) .. " estilo ver " .. shq(id), function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) == "table" then edit = d end
    render()
  end)
end
local editError = nil   -- valor rechazado en el editor: se explica bajo la cabecera (antes no pasaba nada y no se sabía por qué)
local EDIT_AYUDA = { ACENTO = "Escribe un color de 6 cifras, como e53935", KANJI = "Pon 1 o 2 caracteres", NOMBRE = "Pon un nombre (sin comillas)" }
local function editarClave(clave, valor)
  local id = edit.id   -- copia: si se pulsa «Volver» antes de que acabe, edit es nil y edit.id daba un error
  noctalia.runAsync(shq(IROKAI) .. " estilo editar " .. shq(id) .. " " .. clave .. " " .. shq(valor) .. " >/dev/null 2>&1",
    function(r)
      if not edit or edit.id ~= id then cargar(); return end
      editError = (r and r.exitCode ~= 0) and ("«" .. tostring(valor) .. "» no vale. " .. (EDIT_AYUDA[clave] or "Prueba con otro valor")) or nil
      cargarEditor(id); cargar()
    end)
end
local ESQUEMA_TXT = { ["wallpaper vibrant"] = "Los del fondo", ["builtin Tokyo-Night"] = "Tokyo Night" }
local ACENTOS = { "e53935", "fb8c00", "fdd835", "43a047", "00acc1", "1e88e5", "8e24aa", "ec407a", "d27e99", "c9a227", "88c0d0", "eeeeee" }
local function editor()
  if not edit then return ui.label({ text = "Cargando…", fontSize = 12, color = "on_surface_variant" }) end
  local v = edit.valores or {}
  local function sel(clave, opciones, valores)
    local idx, n, mejor = nil, tonumber(tostring(v[clave] or ""):match("%d+") or ""), math.huge   -- «8 18»: cuenta el primero
    for i, x in ipairs(valores) do if x == v[clave] then idx = i - 1 end end
    if not idx and n then   -- número que no está en la lista (p. ej. redondeo 10): el más cercano
      for i, x in ipairs(valores) do local d = math.abs((tonumber(x:match("%d+") or "") or 0) - n); if d < mejor then mejor = d; idx = i - 1 end end
    end
    idx = idx or 0
    return ui.select({ key = "ed-" .. clave, options = opciones, selectedIndex = idx, controlSize = "sm", width = 190,
      onChange = function(i) local x = valores[(i or 0) + 1]; if x then editarClave(clave, x) end end })
  end
  local fijarAcento   -- (definida abajo; la usa también «Acento a mano»)
  local function texto(clave, ph, ancho)
    return ui.row({ gap = 6, align = "center" }, {
      ui.input({ key = "ed-t-" .. clave, value = editTexto[clave] or v[clave] or "", placeholder = ph, controlSize = "sm", width = ancho,
        onChange = function(x) editTexto[clave] = x end }),
      ui.button({ text = "Guardar", controlSize = "sm", variant = "ghost", onClick = function()
        local x = editTexto[clave]; if x and x ~= "" then editTexto[clave] = nil; if clave == "ACENTO" then fijarAcento(x) else editarClave(clave, x) end end end }) })
  end
  -- «Del fondo» = el acento sale del fondo (PALETA_IMAGEN=si). Un color fijo solo se ve si el fondo no lo pisa:
  -- al elegirlo, el fondo pasa a aportar solo los secundarios (antes el clic no hacía nada con «Del todo»).
  local delFondo = (v.PALETA_IMAGEN or "si") == "si"
  local muestras = { ui.button({ key = "ac-fondo", text = "Del fondo", glyph = "photo", controlSize = "sm",
    variant = delFondo and "primary" or "ghost", onClick = function() editarClave("PALETA_IMAGEN", "si") end }) }
  fijarAcento = function(h)
    if delFondo then
      local id = edit.id
      noctalia.runAsync(shq(IROKAI) .. " estilo editar " .. shq(id) .. " PALETA_IMAGEN parcial >/dev/null 2>&1", function() editarClave("ACENTO", h) end)
    else editarClave("ACENTO", h) end
  end
  for _, h in ipairs(ACENTOS) do
    local activo = not delFondo and (v.ACENTO or ""):lower() == h
    muestras[#muestras + 1] = ui.row({ key = "ac-" .. h, width = activo and 24 or 20, height = activo and 24 or 20, radius = 12, fill = "#" .. h,
      border = activo and "on_surface" or "outline/0.4", borderWidth = activo and 2 or 1, onClick = function() fijarAcento(h) end }, {})
  end
  local esqTxt = {}
  for i, e in ipairs(edit.esquemas or {}) do esqTxt[i] = ESQUEMA_TXT[e] or e:gsub("^builtin ", "") end
  local animTxt = { fluida = "Fluida", suave = "Suave", rapida = "Rápida", rebote = "Rebote", dramatica = "Dramática", minima = "Mínima" }
  local an = {}
  for i, a in ipairs(edit.animaciones or {}) do an[i] = animTxt[a] or a end
  return ui.scroll({ key = "sc-editor", flexGrow = 1, gap = 8 }, {
    ui.row({ key = "ed-cab", gap = 8, align = "center" }, {
      ui.button({ text = "Volver", glyph = "arrow-left", controlSize = "sm", variant = "ghost", onClick = function() pestana = "estetica"; edit = nil; render() end }),
      ui.label({ text = "Editar «" .. (v.NOMBRE or edit.id) .. "»", fontSize = C.fs(AP, 15), fontWeight = "bold", color = "on_surface" }),
      ui.spacer({ flexGrow = 1 }),
      edit.editada and ui.button({ text = "Volver a la de serie", glyph = "rotate", controlSize = "sm", variant = "ghost",
        onClick = function() local id = edit.id; noctalia.runAsync(shq(IROKAI) .. " estilo restablecer " .. shq(id) .. " >/dev/null 2>&1", function() editTexto = {}; editError = nil; if edit and edit.id == id then cargarEditor(id) end; cargar() end) end }) or ui.spacer({}),
    }),
    ui.label({ text = edit.propia and "Es una estética tuya." or "Tus cambios se guardan aparte: la de serie siempre se puede recuperar.",
      fontSize = 11, color = "on_surface_variant" }),
    editError and ui.row({ key = "ed-err", gap = 8, align = "center", padding = 10, radius = 12, fill = "error/0.15" }, {
      ui.glyph({ name = "alert-triangle", size = 16, color = "error" }),
      ui.label({ text = editError, fontSize = 12, color = "on_surface" }),
    }) or ui.spacer({}),
    titulo("IDENTIDAD", "名", "primary"),
    filaAjuste("ed-nom", "signature", "Nombre", nil, texto("NOMBRE", "Nombre", 170)),
    filaAjuste("ed-kan", "language-katakana", "Kanji del sello", "1 o 2 caracteres", texto("KANJI", (datos or {}).kanji or "色", 60)),
    titulo("COLOR", "色", "secondary"),
    filaAjuste("ed-col", "color-swatch", "De dónde salen los colores", "Del fondo, o un tema clásico fijo", sel("COLORES", esqTxt, edit.esquemas or {})),
    filaAjuste("ed-acc", "palette", "Color de acento", delFondo and "Ahora sale del fondo · elige uno para fijarlo" or "Bordes y detalles de la estética", ui.row({ gap = 5, align = "center" }, muestras)),
    filaAjuste("ed-hex", "hash", "Acento a mano", "Código de color, p. ej. e53935", texto("ACENTO", "e53935", 90)),
    filaAjuste("ed-pi", "photo", "Cuánto manda el fondo", "En los colores de la estética",
      sel("PALETA_IMAGEN", { "Todo (también el acento)", "Todo menos el acento", "Nada: colores fijos" }, { "si", "parcial", "no" })),
    filaAjuste("ed-fij", "lock", "Fija", "Se queda aunque cambies de fondo", ui.toggle({ key = "ed-fijt", checked = v.FIJA == "si",
      onChange = function() editarClave("FIJA", v.FIJA == "si" and "no" or "si") end })),
    titulo("FORMA Y MOVIMIENTO", "形", "tertiary"),
    filaAjuste("ed-ani", "sparkles", "Animaciones", nil, sel("ANIMACION", an, edit.animaciones or {})),
    filaAjuste("ed-red", "border-radius", "Esquinas de las ventanas", nil,
      sel("REDONDEO", { "Rectas", "Poco", "Algo", "Redondeadas", "Muy redondeadas", "Al máximo" }, { "0", "4", "8", "12", "16", "24" })),
    filaAjuste("ed-bor", "border-outer", "Grosor del borde", nil, sel("BORDE", { "Sin borde", "Fino", "Normal", "Grueso", "Muy grueso" }, { "0", "1", "2", "3", "4" })),
    filaAjuste("ed-hue", "layout-distribute-horizontal", "Separación entre ventanas", nil,
      sel("HUECOS", { "Juntas", "Normal", "Amplia", "Muy amplia" }, { "2 6", "6 14", "10 22", "16 32" })),
  })
end

local function estetica()
  local d = datos or {}
  local tarjetas = {}
  for _, e in ipairs(d.estilos or {}) do
    local activa = e.id == d.estilo
    local h = sobre == "e-" .. e.id
    local acento = "#" .. (e.a or "888888")
    -- kanji legible sobre cualquier acento: oscuro si el color es claro (p. ej. Manga, blanco)
    local r, g, b = tonumber((e.a or "888888"):sub(1, 2), 16) or 136, tonumber((e.a or "888888"):sub(3, 4), 16) or 136, tonumber((e.a or "888888"):sub(5, 6), 16) or 136
    local tinta = (0.299 * r + 0.587 * g + 0.114 * b) > 165 and "#151515" or "#ffffff"
    local desc = (e.d or ""):gsub("%s+[^%s]+$", function(x) return utf8.len(x:gsub("^%s+", "")) <= 4 and "" or x end)   -- sin el símbolo final
    tarjetas[#tarjetas + 1] = ui.row({ key = "e-" .. e.id, gap = 12, align = "center", padding = 12, radius = 16, width = 318, height = 78,
        fill = activa and "primary/0.30" or (h and "primary/0.18" or "surface_container/0.55"),
        border = (activa or h) and "primary/0.85" or "outline/0.2", borderWidth = 1, onHover = hover("e-" .. e.id),
        onClick = function() irokai("estilo " .. e.id, false, true) end }, {
      ui.row({ width = 50, height = 50, radius = 14, align = "center", justify = "center", fill = acento }, {   -- sello con el color de la estética
        ui.label({ text = (e.k ~= nil and e.k ~= "" and utf8.len(e.k) and utf8.len(e.k) <= 2) and e.k or KANJI[e.id] or "色", fontSize = 26, fontWeight = "bold", color = tinta }) }),
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.row({ gap = 6, align = "center" }, {
          ui.label({ text = e.n or e.id, fontSize = 14, fontWeight = "bold", color = "on_surface", maxLines = 1 }),
          activa and ui.glyph({ name = "check", size = 15, color = "primary" }) or ui.spacer({}),
        }),
        ui.label({ text = desc, fontSize = 10, color = "on_surface_variant", maxLines = 2, maxWidth = 230 }),
      }),
    })
  end
  return ui.scroll({ key = "sc-est", flexGrow = 1, gap = 10 }, {
    ui.row({ key = "est-cab", gap = 8, align = "center" }, {
      ui.label({ text = "Cada fondo ya elige la suya automáticamente; aquí puedes forzar otra.", fontSize = 11, color = "on_surface_variant" }),
      ui.spacer({ flexGrow = 1 }),
      d.estilo and ui.button({ text = "Editar la actual", glyph = "pencil", controlSize = "sm", variant = "primary",
        onClick = function() pestana = "editor"; edit = nil; editError = nil; editTexto = {}; cargarEditor(""); render() end }) or ui.spacer({}),
    }),
    rejilla(tarjetas, 2),
  })
end

-- «Tus colores (RGB)»: cualquier color para cada color de la paleta (lo usan barra, dock, avisos, paneles y widgets).
-- Junto con lo de arriba (qué color usa cada cosa), cualquier elemento puede llevar el RGB exacto que se quiera.
local aperturas = 0   -- (se usa también en «Tus colores»: tiene que estar declarada antes)
local rgbTexto = {}
local SV = "surface" .. "_variant"   -- nombre de la clave de paleta_viva.py (en la interfaz el rol es «surface_container»)
local ROLES_RGB = { { "primary", "primario", "Primario", "Botones, bordes, barra y lo que use «Primario»" },
  { "secondary", "secundario", "Secundario", "Lo que use «Secundario»" }, { "tertiary", "terciario", "Terciario", "Lo que use «Terciario»" },
  { "surface", "fondo", "Fondo de paneles", "Barra, menús, Centro y tarjetas" }, { SV, "fondo2", "Fondo de tarjetas", "Tarjetas y botones" },
  { "on_surface", "texto", "Texto", "Letras principales" }, { "on_surface_variant", "texto2", "Texto secundario", "Subtítulos y detalles" },
  { "outline", "borde", "Bordes finos", "Líneas y contornos" } }
local MUESTRAS_RGB = { "e53935", "ff7043", "fdd835", "00e676", "00bcd4", "2979ff", "7c4dff", "ec407a", "ffffff", "9e9e9e", "1a1a1a" }
local function tusColores()
  local propios = {}
  for k, v in tostring(((datos or {}).extra or {}).COLORES_PROPIOS or ""):gmatch("([%w_]+)=(#%x%x%x%x%x%x)") do propios[k] = v end
  local filas = { ui.label({ key = "rgb-t", text = "TUS COLORES (RGB) · cualquier color, por encima de los del fondo. Vacío = el del fondo.",
    fontSize = C.fs(AP, 11), fontWeight = "bold", color = "on_surface_variant" }) }
  for _, r in ipairs(ROLES_RGB) do
    local clave, cmd, txt, sub = r[1], r[2], r[3], r[4]
    local actual = propios[clave]
    local rol = clave == SV and "surface_container" or clave   -- Noctalia 5.4: el rol se llama así en la interfaz
    local muestras = { ui.row({ key = "rgb-a-" .. cmd, width = 26, height = 26, radius = 13, fill = actual or rol,
      border = "on_surface/0.5", borderWidth = 2 }, {}) }
    for _, h in ipairs(MUESTRAS_RGB) do
      muestras[#muestras + 1] = ui.row({ key = "rgb-" .. cmd .. h, width = 16, height = 16, radius = 8, fill = "#" .. h,
        border = "outline", borderWidth = 1, onClick = function() irokai("colores propio " .. cmd .. " '#" .. h .. "'", false, true) end }, {})
    end
    muestras[#muestras + 1] = ui.input({ key = "rgb-in-" .. cmd .. aperturas, value = rgbTexto[cmd] or (actual or ""), placeholder = "#rrggbb",
      controlSize = "sm", width = 96, onChange = function(v) rgbTexto[cmd] = v end })
    muestras[#muestras + 1] = ui.button({ glyph = "check", controlSize = "sm", variant = "ghost", tooltip = "Usar este color",
      onClick = function() local v = rgbTexto[cmd]; if v and v:match("^#?%x%x%x%x%x%x$") then rgbTexto[cmd] = nil; irokai("colores propio " .. cmd .. " " .. shq(v), false, true) end end })
    if actual then
      muestras[#muestras + 1] = ui.button({ glyph = "x", controlSize = "sm", variant = "ghost", tooltip = "Quitar: vuelve el del fondo",
        onClick = function() rgbTexto[cmd] = nil; irokai("colores propio " .. cmd .. " quitar", false, true) end })
    end
    filas[#filas + 1] = filaAjuste("rgb-" .. cmd, "color-picker", txt .. " · RGB", (actual and (actual .. " · ") or "") .. sub, ui.row({ gap = 4, align = "center" }, muestras))
  end
  return filas
end
local perfilNuevo = nil   -- nombre que se está escribiendo en Apariencia → Mis perfiles
local carpetaNueva = nil  -- ruta que se está escribiendo en Ajustes → Carpeta de fondos
local ciudadNueva = nil   -- lo que se está escribiendo en «Ciudad» (se guarda con el botón)
local ciudadError = nil    -- igual con la ciudad del tiempo
local appsW = nil          -- apps para elegir la de Super+W (irokai app-rapida lista): se pide al abrir, no en cada refresco
local function cargarAppsW()
  noctalia.runAsync(shq(IROKAI) .. " app-rapida lista", function(r)
    local j = r and r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(j) == "table" then appsW = j; pcall(render) end
  end)
end
local function selectorAppW()
  local opc, val, idx = { "Navegador predeterminado" }, { "auto" }, 0
  for _, a in ipairs(appsW and appsW.apps or {}) do
    opc[#opc + 1] = a.n; val[#val + 1] = a.id
    if appsW.actual == a.id then idx = #val - 1 end
  end
  return ui.select({ key = "appws", options = opc, selectedIndex = idx, controlSize = "sm", width = 190,
    onChange = function(i) local v = val[(i or 0) + 1]
      if v then if appsW then appsW.actual = v end; irokai("_ajuste APP_RAPIDA " .. shq(v), false, true) end end })
end
aperturas = 0        -- cuenta las veces que se abre: las cajas de texto usan clave nueva y empiezan vacías (declarada arriba)
local carpetaError = nil   -- «Usar» con una carpeta que no vale: el motivo sale bajo «Carpeta de fondos»
local function ajustes()
  local d = datos or {}
  local c = d.conf or {}
  local x = d.extra or {}
  local cuando = { "Nunca", "Cada 15 min", "Cada 30 min", "Cada hora", "Cada 2 horas" }
  local pa = d.pantallas or {}
  return ui.scroll({ key = "sc-aj", flexGrow = 1, gap = 8 }, {
    titulo("APPS", "窓", "primary"),
    filaAjuste("aj-appw", "world", "App de Super+W", "El navegador o la app que quieras abrir con esa tecla", selectorAppW()),
    titulo("PANTALLAS", "画", "secondary"),
    filaAjuste("aj-pmo", "device-desktop", "Qué pantallas usar", pa.externa and "Con la externa conectada" or "Conecta una pantalla externa para elegir",
      selector("pm", { "Solo la externa", "Solo el portátil", "Las dos", "Duplicar (espejo)" }, { "externa", "portatil", "ambas", "espejo" }, pa.modo, "PANTALLAS_MODO")),
    filaAjuste("aj-ppo", "arrows-left-right", "Dónde está la externa", "Para mover el ratón de una a otra",
      selector("pp", { "A la izquierda", "A la derecha", "Arriba", "Abajo" }, { "izquierda", "derecha", "arriba", "abajo" }, pa.pos, "PANTALLA_POS")),
    titulo("ASPECTO", "美", "primary"),
    filaAjuste("aj-est", "wand", "Estética automática", "Cada carpeta de fondos aplica la suya", interruptor("ESTETICA_AUTO", c.ESTETICA_AUTO)),
    filaAjuste("aj-pal", "color-swatch", "Colores de cada fondo", "Todo el sistema a juego con el fondo", interruptor("PALETA_POR_FONDO", c.PALETA_POR_FONDO)),
    filaAjuste("aj-ani", "sparkles", "Animaciones", nil,
      selector("an", { "Según la estética", "Fluida", "Suave", "Rápida", "Rebote", "Dramática", "Mínima" }, { "auto", "fluida", "suave", "rapida", "rebote", "dramatica", "minima" }, c.ANIMACIONES, "ANIMACIONES")),
    titulo("RENDIMIENTO", "速", "secondary"),
    filaAjuste("aj-ren", "gauge", "Calidad de efectos", "Ahora: " .. (d.nivel or "?"),
      selector("re", { "Automática", "Alta", "Equilibrada", "Ligera" }, { "auto", "alto", "equilibrado", "ligero" }, c.RENDIMIENTO, "RENDIMIENTO")),
    filaAjuste("aj-hz", "device-desktop", "Frecuencia de la pantalla", "Menos Hz = menos gráfica",
      selector("hz", { "Máxima", "60 Hz", "75 Hz", "100 Hz", "120 Hz", "144 Hz", "165 Hz" }, { "max", "60", "75", "100", "120", "144", "165" }, d.hz, "hz")),
    filaAjuste("aj-esc", "zoom-in", "Tamaño en la pantalla del portátil", "Si todo se ve muy grande o muy pequeño",
      selector("es", { "Automático", "100 %", "125 %", "150 %", "200 %" }, { "auto", "1", "1.25", "1.5", "2" }, c.ESCALA_PORTATIL or "auto", "ESCALA_PORTATIL")),
    filaAjuste("aj-esx", "zoom-in", "Tamaño en la pantalla externa", "Automático: según lo densa que sea (un 4K pequeño se agranda)",
      selector("ex", { "Automático", "100 %", "125 %", "150 %", "200 %" }, { "auto", "1", "1.25", "1.5", "2" }, c.ESCALA_EXTERNA or "auto", "ESCALA_EXTERNA")),
    filaAjuste("aj-mod", "device-gamepad-2", "Modo", "Juego: Super+G · Ahorro: Super+B",
      selector("mo", { "Normal", "Juego", "Ahorro" }, { "normal", "juego", "ahorro" }, d.modo, "modo")),
    filaAjuste("aj-nv", "cpu", "Apps en la gráfica dedicada", "Solo si el monitor va a la dedicada (en modo juego, siempre)", interruptor("GRAFICA_SIEMPRE", c.GRAFICA_SIEMPRE)),
    filaAjuste("aj-en", "battery-charging", "Energía automática", "Con batería, perfil de ahorro", interruptor("ENERGIA_AUTO", c.ENERGIA_AUTO)),
    titulo("AVISOS Y SONIDO", "音", "tertiary"),
    filaAjuste("aj-son", "volume", "Sonidos", "Inicio, bloqueo, volumen…", interruptor("SONIDOS", c.SONIDOS)),
    filaAjuste("aj-sniv", "music", "Cuándo suenan", nil,
      selector("sn", { "Solo lo importante", "También ventanas y escritorios" }, { "normal", "todo" }, x.SONIDOS_NIVEL, "SONIDOS_NIVEL")),
    filaAjuste("aj-svol", "volume-2", "Volumen de los sonidos", "Suena uno de prueba al cambiarlo",
      selector("sv", { "Muy bajo", "Bajo", "Medio", "Alto", "Máximo" }, { "0.2", "0.35", "0.5", "0.75", "1.0" }, x.SONIDOS_VOLUMEN, "SONIDOS_VOLUMEN")),
    filaAjuste("aj-avi", "bell", "Avisos de Irokai", "Mensajes cortos al cambiar algo", interruptor("AVISOS", c.AVISOS)),
    titulo("FONDOS Y COLORES", "絵", "primary"),
    filaAjuste("aj-fauto", "clock-play", "Cambiar el fondo solo", "Uno distinto cada cierto tiempo",
      selector("fa", cuando, { "no", "15", "30", "60", "120" }, x.FONDO_AUTO, "FONDO_AUTO")),
    filaAjuste("aj-int", "color-filter", "Intensidad de los colores", "Más apagados o más vivos que los del fondo",
      selector("ci", { "Suaves", "Del fondo", "Vivos", "Muy vivos" }, { "suave", "normal", "viva", "intensa" }, x.COLORES_INTENSIDAD, "COLORES_INTENSIDAD")),
    filaAjuste("aj-acc", "palette", "Color principal", "Bordes, botones… El color de cada cosa, en Apariencia → Colores",
      selector("ca", { "Primario", "Secundario", "Terciario" }, { "primary", "secondary", "tertiary" }, x.COLORES_ACENTO, "COLORES_ACENTO")),
    filaAjuste("aj-term", "terminal-2", "Terminal siempre legible", "Rojo, verde, azul… se distinguen con cualquier fondo", interruptor("TERMINAL_LEGIBLE", c.TERMINAL_LEGIBLE)),
    filaAjuste("aj-fij", "lock", "Bloquear colores", "Cambias de fondo y los colores se quedan", interruptor("COLORES_FIJOS", x.COLORES_FIJOS)),
    filaAjuste("aj-fav", "heart", "Aleatorio solo entre favoritos", "Marca favoritos con ♥ en el selector (Super+N)", interruptor("FONDOS_SOLO_FAVORITOS", x.FONDOS_SOLO_FAVORITOS)),
    filaAjuste("aj-carp", "folder", "Carpeta de fondos", carpetaError or x.CARPETA_FONDOS or "",
      ui.row({ gap = 6, align = "center" }, {
        ui.input({ key = "carp" .. aperturas, value = carpetaNueva or "", placeholder = "Otra carpeta…", controlSize = "sm", width = 170,
          onChange = function(v) carpetaNueva = v end }),
        ui.button({ text = "Usar", controlSize = "sm", variant = "primary", onClick = function()
          if carpetaNueva and carpetaNueva ~= "" then   -- si no vale, se dice por qué en vez de no hacer nada
            local pedida = carpetaNueva
            noctalia.runAsync(shq(IROKAI) .. " fondos carpeta " .. shq(pedida) .. " 2>&1", function(r)   -- sin tubería: se perdía el código
              local txt = (r and r.stdout or ""):gsub("\27%[[%d;]*m", ""):gsub("^%s*✘%s*", ""):gsub("%s+$", "")
              carpetaError = (r and r.exitCode ~= 0) and ("⚠ " .. txt) or nil
              if not carpetaError then carpetaNueva = nil end
              cargar()
            end)
          end end }),
        ui.button({ text = "Abrir", controlSize = "sm", variant = "ghost", onClick = function() irokai("fondo abrir", true) end }),
      })),
    filaAjuste("aj-hor", "sun-moon", "Fondo según la hora", "Una carpeta para la mañana (7-14 h), la tarde (14-20 h) y la noche",
      ui.row({ gap = 4, align = "center" }, (function()
        local opc, val = { "—" }, { "-" }
        for _, c in ipairs(d.categorias or {}) do opc[#opc + 1] = C.mayus(c); val[#val + 1] = c end
        local function sel(k, clave) local v = x[clave]; if v == nil or v == "" then v = "-" end
          local s = selector(k, opc, val, v, clave); return s end
        return { sel("hm", "FONDO_MANANA"), sel("ht", "FONDO_TARDE"), sel("hn", "FONDO_NOCHE") }
      end)())),
    filaAjuste("aj-spo", "brand-spotify", "Colores de Spotify", "Si usas el tema de Spotify",
      selector("sp", { "Los de cada fondo", "Los de la estética" }, { "fondo", "estetica" }, x.SPOTIFY_COLORES, "SPOTIFY_COLORES")),
    titulo("ACCESIBILIDAD", "易", "secondary"),
    filaAjuste("aj-red", "accessible", "Reducir animaciones", "Movimientos mínimos en todo el escritorio", interruptor("REDUCIR_ANIM", x.REDUCIR_ANIM)),
    filaAjuste("aj-blq", "lock", "Apagar y bloquear solo con el escritorio vacío", "Apagar la pantalla (10 min) y bloquear (15 min) solo sin apps a la vista", interruptor("BLOQUEO_VACIO", c.BLOQUEO_VACIO)),
    filaAjuste("aj-apa", "brush", "Tamaño, contraste y más", "En la pestaña Apariencia",
      ui.button({ text = "Abrir", controlSize = "sm", variant = "ghost", onClick = function() pestana = "apariencia"; apar = nil; cargarApariencia(); render() end })),
    titulo("TIEMPO", "天", "tertiary"),
    filaAjuste("aj-ciu", "map-pin", "Ciudad", ciudadError or ((x.CIUDAD == "auto" or (x.CIUDAD or "") == "") and "Automática (por tu conexión)" or ("Ahora: " .. x.CIUDAD)),
      ui.row({ gap = 6, align = "center" }, {
        ui.input({ key = "ciu" .. aperturas, value = ciudadNueva or "", placeholder = "Escribe una ciudad…", controlSize = "sm", width = 170,
          onChange = function(v) ciudadNueva = v end }),
        ui.button({ text = "Guardar", controlSize = "sm", variant = "primary", onClick = function()
          if ciudadNueva and ciudadNueva ~= "" then   -- si no la encuentra, se dice (antes se guardaba igual)
            local pedida = ciudadNueva
            ciudadError = "Buscando «" .. pedida .. "»…"; render()
            aparte(shq(IROKAI) .. " tiempo ciudad " .. shq(pedida), function(codigo, salida)
              local txt = salida:gsub("\27%[[%d;]*m", ""):gsub("^.*✘%s*", ""):gsub("%s+$", "")
              ciudadError = codigo ~= 0 and ("⚠ " .. txt) or nil
              if not ciudadError then ciudadNueva = nil end
              cargar()
            end)
          end end }),
        ui.button({ text = "Auto", controlSize = "sm", variant = "ghost", onClick = function() ciudadError = nil; aparte(shq(IROKAI) .. " tiempo auto", function() cargar() end) end }),
      })),
  })
end

-- ── Apariencia: se dibuja sola a partir del catálogo (share/apariencia.py). Una opción nueva allí = una fila aquí ──
local ICONO_ZONA = { colores = "palette", paneles = "layout-sidebar", interfaz = "adjustments", barra = "layout-navbar", dock = "layout-bottombar", avisos = "bell",
  bloqueo = "lock", widgets = "layout-dashboard", fondo = "photo" }
local function cambiarApariencia(args)
  sinCerrar(shq(IROKAI) .. " apariencia " .. args, cargarApariencia)
end
local perfilGen = 0   -- al guardar un perfil cambia la clave de la caja del nombre: así se vacía
local function apariencia()
  if not apar then return ui.label({ text = "Cargando…", fontSize = 12, color = "on_surface_variant" }) end
  local presets = {}
  for _, p in ipairs(apar.presets or {}) do
    presets[#presets + 1] = ui.button({ key = "pr-" .. p.id, text = p.t, controlSize = "sm", variant = "ghost",
      onClick = function() cambiarApariencia("preset " .. p.id) end })
  end
  if apar.deshacer then
    table.insert(presets, ui.button({ key = "deshacer", text = "Deshacer", glyph = "arrow-back-up", controlSize = "sm", variant = "primary",
      onClick = function() cambiarApariencia("deshacer") end }))
  end
  local perf = {}
  for _, p in ipairs((datos or {}).perfiles or {}) do
    perf[#perf + 1] = ui.row({ key = "pf-" .. p, gap = 2, align = "center" }, {
      ui.button({ text = p, glyph = "user-circle", controlSize = "sm", variant = "ghost", onClick = function() irokai("perfil poner " .. shq(p), false, true) end }),
      ui.button({ glyph = "x", controlSize = "sm", variant = "ghost", tooltip = "Borrar el perfil «" .. p .. "»",
        onClick = function() irokai("perfil borrar " .. shq(p), false, true) end }),
    })
  end
  perf[#perf + 1] = ui.input({ key = "pf-nombre" .. perfilGen .. "-" .. aperturas, value = perfilNuevo or "", placeholder = "Nombre del perfil…", controlSize = "sm", width = 170,
    onChange = function(v) perfilNuevo = v end })
  perf[#perf + 1] = ui.button({ text = "Guardar como perfil", glyph = "device-floppy", controlSize = "sm", variant = "primary", onClick = function()
    if perfilNuevo and perfilNuevo ~= "" then irokai("perfil guardar " .. shq(perfilNuevo), false, true); perfilNuevo = nil; perfilGen = perfilGen + 1 end end })
  local hijos = {
    ui.label({ text = "Cada cambio se ve al momento. «+GPU» = gasta algo más de gráfica. Primario, secundario y terciario son los tres colores que salen del fondo.", fontSize = 11, color = "on_surface_variant" }),
    titulo("ESTILOS COMPLETOS", "型", "primary"),
    ui.row({ key = "presets", gap = 6, align = "center" }, presets),
    titulo("MIS PERFILES", "己", "secondary"),
    ui.label({ text = "Guarda tu escritorio entero (aspecto, estética, fondo y colores) y vuelve a él con un clic.", fontSize = 11, color = "on_surface_variant" }),
    ui.row({ key = "perfiles", gap = 6, align = "center" }, perf),
  }
  for _, z in ipairs(apar.zonas or {}) do
    hijos[#hijos + 1] = ui.row({ key = "z-" .. z.id, gap = 8, align = "center" }, {
      titulo(C.mayus(z.t), z.k, z.c),
      ui.button({ text = "Restablecer", glyph = "rotate", controlSize = "sm", variant = "ghost",
        onClick = function() cambiarApariencia("restablecer " .. z.id) end }),
    })
    for _, o in ipairs(z.op or {}) do
      local control
      if o.falta then   -- no está en el escritorio: en vez de un menú que no hace nada, el atajo para ponerlo
        hijos[#hijos + 1] = filaAjuste("ap-" .. o.id, ICONO_ZONA[z.id] or "settings", o.t, o.s,
          ui.button({ key = o.id .. "b", text = "Ponerlo", glyph = "plus", controlSize = "sm", variant = "ghost",
            onClick = function() pestana = "escritorio"; cargarVis(); render() end }))
        continue
      end
      local esBool = #o.v == 2 and o.v[1] == "true" and o.v[2] == "false"
      if esBool then
        control = ui.toggle({ key = o.id .. "t", checked = o.actual == "true",
          onChange = function() cambiarApariencia("set " .. o.id .. " " .. (o.actual == "true" and "false" or "true")) end })
      else
        local idx = 0
        for i, v in ipairs(o.v) do if v == o.actual then idx = i - 1 end end
        control = ui.select({ key = o.id .. "s", options = o.o, selectedIndex = idx, controlSize = "sm", width = 190,
          onChange = function(i) local v = o.v[(i or 0) + 1]; if v then cambiarApariencia("set " .. o.id .. " " .. v) end end })
      end
      local sub = o.s ~= "" and o.s or nil
      if o.gpu then sub = (sub and (sub .. " · ") or "") .. "+GPU" end
      hijos[#hijos + 1] = filaAjuste("ap-" .. o.id, ICONO_ZONA[z.id] or "settings", o.t, sub, control)
    end
    if z.id == "colores" then for _, f in ipairs(tusColores()) do hijos[#hijos + 1] = f end end
  end
  return ui.scroll({ key = "sc-apar", flexGrow = 1, gap = 8 }, hijos)
end

-- ── Escritorio (Super+Shift+E): widgets y visualizador de música ──
-- ───── Widgets: los ajustes de cada widget, aquí y no en el modo edición ─────
local ICONO_W = { reloj = "clock", tiempo = "cloud", sistema = "cpu", musica = "music" }
local NO_DIA = { segundos = true, ciudad_extra = true, zona_extra = true }   -- el diseño «Día» no los usa
local PRIMERO = { diseno = 1, tamano = 2, fondo_w = 3, acento = 4, texto = 5, texto2 = 6, letra_dia = 7 }   -- lo más usado arriba
local SOLO_DIA = { letra_dia = true, peso_dia = true, idioma_dia = true, fecha_dia = true, hora_dia = true, sombra_dia = true, kanji_dia = true }
local function widgets()
  local hijos = {
    titulo("TUS WIDGETS", "飾", "primary"),
    ui.label({ text = "Cambia cualquier widget aquí. Atajo: haz un clic en el widget y pulsa ⚙ Ajustes. Para moverlos, añadirlos o quitarlos usa «Mover y colocar».", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
    rejilla({
      accion("wg-mov", "arrows-move", "Mover y colocar", "Arrastra, añade o quita", function() ejecutar("noctalia msg desktop-widgets-toggle-edit", true) end, false, "Super+⇧+E"),
      accion("wg-ver", "eye", "Mostrar / ocultar", "Todos los widgets", function() sinCerrar(shq(IROKAI) .. " widgets") end, false, "Super+⇧+D"),
      accion("wg-vis", "chart-bar", "Visualizador", "Barras, ondas y esfera de la música", function() pestana = "escritorio"; cargarVis(); render() end),
    }, 3),
  }
  if not wids then hijos[#hijos + 1] = ui.label({ text = "Cargando…", fontSize = 12, color = "on_surface_variant" })
  elseif #wids == 0 then hijos[#hijos + 1] = ui.label({ text = "No tienes widgets de Irokai en el escritorio. Pulsa «Mover y colocar» y añade Irokai Reloj, Clima, Sistema o Música.", fontSize = 12, color = "on_surface_variant" }) end
  for _, w in ipairs(wids or {}) do
    local abierto = widSel == w.id or (#wids == 1) or captura ~= nil   -- el buscador ve los ajustes de todos
    hijos[#hijos + 1] = ui.button({ key = "wg-h-" .. w.id, text = w.nombre, glyph = ICONO_W[w.tipo] or "layout-dashboard", controlSize = "md",
      variant = abierto and "primary" or "ghost", onClick = function() widSel = (widSel == w.id) and "" or w.id; render() end })
    if abierto then
      local function poner(clave, valor) sinCerrar(shq(IROKAI) .. " apariencia wset " .. shq(w.id) .. " " .. shq(clave) .. " " .. shq(tostring(valor)), cargarWids) end
      local diseno
      for _, a in ipairs(w.ajustes) do if a.clave == "diseno" then diseno = a.valor end end
      local orden = {}
      for i, a in ipairs(w.ajustes) do orden[#orden + 1] = { a = a, n = PRIMERO[a.clave] or (10 + i) } end
      table.sort(orden, function(x, y) return x.n < y.n end)
      for _, o in ipairs(orden) do
        local a = o.a
        if (not SOLO_DIA[a.clave] or diseno == "dia") and not (NO_DIA[a.clave] and diseno == "dia") then
          local k, control = "wg-" .. w.id .. "-" .. a.clave, nil
          if a.tipo == "select" and #(a.opciones or {}) > 4 then   -- muchas opciones (letras): desplegable, si no no caben
            local textos, idx = {}, 0
            for i, o in ipairs(a.opciones) do textos[i] = o.t; if o.v == a.valor then idx = i - 1 end end
            control = ui.select({ key = k .. "s", options = textos, selectedIndex = idx, controlSize = "sm", width = 200,
              onChange = function(i) local o = a.opciones[(i or 0) + 1]; if o and o.v ~= a.valor then poner(a.clave, o.v) end end })
          elseif a.tipo == "select" then
            local bs = {}
            for _, o in ipairs(a.opciones or {}) do
              bs[#bs + 1] = ui.button({ text = o.t, controlSize = "sm", variant = a.valor == o.v and "primary" or "ghost", onClick = function() poner(a.clave, o.v) end })
            end
            control = ui.row({ gap = 4 }, bs)
          elseif a.tipo == "bool" then
            control = ui.toggle({ key = k .. "t", checked = a.valor == true, onChange = function() poner(a.clave, a.valor == true and "false" or "true") end })
          elseif a.tipo == "int" then
            local n = tonumber(a.valor) or 0
            local paso = (a.clave == "tamano") and 8 or 1
            control = ui.row({ gap = 6, align = "center" }, {
              ui.button({ glyph = "minus", controlSize = "sm", variant = "ghost", onClick = function() poner(a.clave, n - paso) end }),
              ui.label({ text = tostring(n), fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
              ui.button({ glyph = "plus", controlSize = "sm", variant = "ghost", onClick = function() poner(a.clave, n + paso) end }),
            })
          else
            control = ui.row({ gap = 4, align = "center" }, {
              ui.input({ key = k .. "i" .. aperturas, value = widTexto[k] or a.valor or "", controlSize = "sm", width = 160, onChange = function(x) widTexto[k] = x end }),
              ui.button({ text = "Guardar", controlSize = "sm", variant = "ghost", onClick = function() local x = widTexto[k]; widTexto[k] = nil; if x then poner(a.clave, x == "" and "defecto" or x) end end }) })
          end
          hijos[#hijos + 1] = filaAjuste(k, ICONO_W[w.tipo] or "settings", captura and (w.nombre .. " · " .. a.texto) or a.texto, a.ayuda ~= "" and a.ayuda or nil, control)
        end
      end
    end
  end
  return ui.scroll({ key = "sc-wid", flexGrow = 1, gap = 8 }, hijos)
end

local function escritorio()
  local v = vis or {}
  local function hacer(args) sinCerrar(shq(IROKAI) .. " visualizador " .. args, cargarVis) end
  local b = v.barras
  local estiloB = b and b._estilo or nil
  local function sitioB(nombre, texto)   -- botón de sitio: resaltado el actual
    return ui.button({ text = texto, controlSize = "sm", variant = (b and b._sitio == nombre) and "primary" or "ghost",
      onClick = function() hacer("barras-sitio " .. nombre) end })
  end
  local function tarjeta(clave, icono, t, sub, activo, onClick) return accion(clave, icono, t, sub or "", onClick, activo) end
  local function selColor(clave, clase, actual)   -- mismas opciones que Apariencia → Colores
    local valores = { "serie", "primario", "secundario", "terciario", "primario-secundario", "secundario-terciario", "primario-terciario" }
    local textos = { "El de Noctalia", "Primario", "Secundario", "Terciario", "Degradado primario → secundario", "Degradado secundario → terciario", "Degradado primario → terciario" }
    local idx = 0
    for i, x in ipairs(valores) do if x == actual then idx = i - 1 end end
    return ui.select({ key = clave, options = textos, selectedIndex = idx, controlSize = "sm", width = 190,
      onChange = function(i) local x = valores[(i or 0) + 1]; if x then hacer("color " .. clase .. " " .. x) end end })
  end
  local hijos = {
    titulo("WIDGETS", "飾", "primary"),
    rejilla({
      accion("w-wid", "layout-grid", "Tus widgets", "Reloj, clima… y sus ajustes", function() pestana = "widgets"; cargarWids(); render() end),
    }, 4),
    titulo("BARRAS DE MÚSICA", "▮", "secondary"),
    rejilla({
      tarjeta("vb-espejo", "chart-bar", "En espejo", "Graves en el centro", estiloB == "espejo", function() hacer("barras espejo") end),
      tarjeta("vb-clas", "chart-histogram", "Clásicas", "De graves a agudos", estiloB == "clasicas", function() hacer("barras clasicas") end),
      tarjeta("vb-finas", "chart-bar", "Finas", "64 barras", estiloB == "finas", function() hacer("barras finas") end),
      tarjeta("vb-gru", "chart-bar", "Gruesas", "20 barras", estiloB == "gruesas", function() hacer("barras gruesas") end),
      tarjeta("vb-q", "x", "Sin barras", "Quitarlas", b == nil, function() hacer("quitar barras") end),
    }, 4),
    b and ui.row({ key = "vb-sitio", gap = 6, align = "center" }, {
      ui.label({ text = "Sitio:", fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      sitioB("abajo", "Abajo"), sitioB("arriba", "Arriba"), sitioB("izquierda", "Izquierda"), sitioB("derecha", "Derecha"), sitioB("centro", "Centro"),
      ui.spacer({ flexGrow = 1 }),
      ui.button({ text = "Dar la vuelta", glyph = "arrows-exchange", controlSize = "sm", variant = b._invertidas and "primary" or "ghost",
        tooltip = "Pasa los agudos al otro lado (en las de espejo no cambia nada: son simétricas)",
        onClick = function() hacer("barras-invertir") end }),
    }) or ui.spacer({}),
    b and filaAjuste("vb-color", "palette", "Color de las barras", "De la paleta del fondo", selColor("vb-cols", "barras", b._color)) or ui.spacer({}),
    (b and b._sitio == "a mano") and ui.label({ text = "Las has movido a mano: cambiar de estilo las deja donde están.", fontSize = C.fs(AP, 11), color = "on_surface_variant" }) or ui.spacer({}),
    titulo("ONDAS", "〰", "tertiary"),
    rejilla({
      tarjeta("vo-wave", "wave-sine", "Onda", nil, v.ondas and v.ondas.visualization_mode == '"wave"', function() hacer("ondas wave") end),
      tarjeta("vo-rings", "circles", "Anillos", nil, v.ondas and v.ondas.visualization_mode == '"rings"', function() hacer("ondas rings") end),
      tarjeta("vo-br", "circle-dot", "Barras y anillos", nil, v.ondas and v.ondas.visualization_mode == '"bars_rings"', function() hacer("ondas bars_rings") end),
      tarjeta("vo-q", "x", "Sin ondas", "Quitarlas", v.ondas == nil, function() hacer("quitar ondas") end),
    }, 4),
  }
  if v._esfera_disponible then
    local e, aj = v.esfera, v._esfera_ajustes or {}
    local lado = e and tonumber(e.box_width or "0") or 0
    hijos[#hijos + 1] = titulo("ESFERA", "●", "primary")
    hijos[#hijos + 1] = rejilla({
      tarjeta("ve-p", "circle", "Pequeña", nil, lado == 220, function() hacer("esfera pequena") end),
      tarjeta("ve-m", "circle", "Mediana", nil, lado == 300, function() hacer("esfera mediana") end),
      tarjeta("ve-g", "circle", "Grande", nil, lado == 420, function() hacer("esfera grande") end),
      tarjeta("ve-q", "x", "Sin esfera", "Quitarla", e == nil, function() hacer("quitar esfera") end),
    }, 4)
    if e then
      local function sel(clave, nombre, opciones, valores)
        local idx = 0
        for i, x in ipairs(valores) do if x == aj[nombre] then idx = i - 1 end end
        return ui.select({ key = clave, options = opciones, selectedIndex = idx, controlSize = "sm", width = 190,
          onChange = function(i) local x = valores[(i or 0) + 1]; if x then hacer("esfera-ajuste " .. nombre .. " " .. x) end end })
      end
      hijos[#hijos + 1] = filaAjuste("ve-den", "grain", "Densidad de puntos", "Menos puntos = menos gráfica", sel("ve-dens", "densidad", { "Ligera", "Media", "Original" }, { "ligera", "media", "original" }))
      hijos[#hijos + 1] = filaAjuste("ve-mov", "activity", "Movimiento", nil, sel("ve-movs", "movimiento", { "Suave", "Golpe en cada beat" }, { "original", "aurora" }))
      hijos[#hijos + 1] = filaAjuste("ve-col", "palette", "Color", "Del fondo actual", sel("ve-cols", "color", { "Primario", "Secundario", "Terciario" }, { "primario", "secundario", "terciario" }))
      hijos[#hijos + 1] = filaAjuste("ve-fps", "gauge", "Fluidez", "60 FPS = más gráfica", sel("ve-fpss", "fps", { "30 FPS", "60 FPS" }, { "30", "60" }))
    end
  end
  local siempre = ((datos or {}).extra or {}).WIDGETS_SIEMPRE
  hijos[#hijos + 1] = filaAjuste("w-siempre", "eye-check", "Siempre a la vista",
    siempre == "si" and "No se esconden: con música y una ventana encima la gráfica gasta hasta 8 veces más" or "Se esconden con ventanas encima (recomendado: ahorra mucha gráfica)",
    interruptor("WIDGETS_SIEMPRE", siempre))
  return ui.scroll({ key = "sc-esc", flexGrow = 1, gap = 10 }, hijos)
end

local atjEdit, atjAviso = nil, nil   -- atajo que se está cambiando { r = tecla de Irokai, nueva } · resultado del último cambio
local function cambiarAtajo(args)
  noctalia.runAsync(shq(IROKAI) .. " atajos " .. args .. " 2>&1", function(r)
    atjAviso = (r.stdout or ""):gsub("\27%[[0-9;]*m", ""):gsub("%s+$", "")
    if r.exitCode == 0 then atjEdit = nil end
    cargar()
  end)
end
local function atajos()
  local d = datos or {}
  local q = busca:lower()
  local grupos, orden = {}, {}
  for _, a in ipairs(d.atajos or {}) do
    if q == "" or a.k:lower():find(q, 1, true) or a.d:lower():find(q, 1, true) then
      if not grupos[a.c] then grupos[a.c] = {}; orden[#orden + 1] = a.c end
      table.insert(grupos[a.c], a)
    end
  end
  local filas = {}
  for _, cat in ipairs(orden) do
    filas[#filas + 1] = titulo(C.mayus(cat), nil, "primary")
    for i, a in ipairs(grupos[cat]) do
      local editando = atjEdit and atjEdit.r == a.r and a.r ~= ""
      filas[#filas + 1] = ui.row({ key = "k" .. cat .. i, gap = 12, align = "center", paddingH = 10, paddingV = 6, radius = 10, fill = "surface_container/0.5" }, {
        ui.label({ text = a.d, fontSize = 12, color = "on_surface", flexGrow = 1, maxLines = 1 }),
        editando and ui.row({ gap = 4, align = "center" }, {
          ui.input({ key = "atj-n", value = atjEdit.nueva or "", placeholder = "p. ej. Super+Alt+J", controlSize = "sm", width = 150, focus = true,
            onChange = function(v) atjEdit.nueva = v end }),
          ui.button({ text = "Guardar", controlSize = "sm", variant = "primary", onClick = function() cambiarAtajo("cambiar " .. shq(a.r) .. " " .. shq(atjEdit.nueva or "")) end }),
          ui.button({ glyph = "trash", controlSize = "sm", variant = "ghost", tooltip = "Quitar este atajo", onClick = function() cambiarAtajo("quitar " .. shq(a.r)) end }),
          ui.button({ glyph = "rotate", controlSize = "sm", variant = "ghost", tooltip = "Volver al de Irokai", onClick = function() cambiarAtajo("restablecer " .. shq(a.r)) end }),
          ui.button({ glyph = "x", controlSize = "sm", variant = "ghost", onClick = function() atjEdit = nil; render() end }),
        }) or tecla(a.k),
        (a.r or "") ~= "" and not editando and ui.button({ key = "ed" .. cat .. i, glyph = "pencil", controlSize = "sm", variant = "ghost", tooltip = "Cambiar la tecla",
          onClick = function() atjEdit = { r = a.r }; atjAviso = nil; render() end }) or ui.box({ width = 1 }),
      })
    end
  end
  if #filas == 0 then filas[1] = ui.label({ text = "Ningún atajo coincide", fontSize = 12, color = "on_surface_variant" }) end
  return ui.column({ key = "atj", flexGrow = 1, gap = 10, align = "stretch" }, {
    atjAviso and ui.label({ text = atjAviso, fontSize = 11, color = atjAviso:find("✔", 1, true) and "primary" or "error" }) or ui.box({ height = 1 }),
    ui.input({ key = "busca" .. aperturas, value = busca, placeholder = "Buscar un atajo…", controlSize = "md", focus = true,
      onChange = function(v) busca = v or ""; render() end }),
    ui.scroll({ key = "sc-atj", flexGrow = 1, gap = 5 }, filas),
  })
end

local function vistaSalida()
  local kids = {}
  if salida.cargando then kids[1] = ui.label({ text = "Comprobando…", fontSize = C.fs(AP, 12), color = "on_surface_variant" }) end
  for i, l in ipairs(salida.lineas) do
    local color = l:find("✘", 1, true) and "error" or (l:find("^%s*!") and "tertiary" or (l:find("✔", 1, true) and "on_surface" or "on_surface_variant"))
    kids[#kids + 1] = ui.label({ key = "l" .. i, text = l, fontSize = C.fs(AP, 12), color = color })
  end
  return ui.column({ key = "salida", flexGrow = 1, gap = 8, align = "stretch" }, {
    ui.row({ key = "sal-cab", gap = 8, align = "center" }, {
      ui.button({ text = "Volver", glyph = "arrow-left", controlSize = "sm", variant = "ghost", onClick = function() salida = nil; render() end }),
      ui.label({ text = salida.titulo, fontSize = C.fs(AP, 15), fontWeight = "bold", color = "on_surface" }),
      ui.spacer({ flexGrow = 1 }),
      (not salida.cargando and salida.titulo == "Diagnóstico") and ui.button({ text = "Reparar", glyph = "tool", controlSize = "sm", variant = "primary",
        tooltip = "Vuelve a dejar Irokai como debe estar, sin tocar tus cambios", onClick = function() verSalida("Reparar", "reparar") end }) or ui.spacer({}),
      (not salida.cargando) and ui.button({ text = "Repetir", glyph = "refresh", controlSize = "sm", variant = "ghost",
        onClick = function() local t = salida.titulo; verSalida(t, t == "Diagnóstico" and "diagnostico" or t == "Reparar" and "reparar" or "apps") end }) or ui.spacer({}),
    }),
    ui.scroll({ key = "sal-sc", flexGrow = 1, gap = 3 }, kids),
  })
end

-- ── Bienvenida (primer arranque, o «Repetir la bienvenida» en Inicio): 5 pasos con lo que más se pregunta ──
local PASOS = 5
local function bienvenida()
  local d = datos or {}
  local function actual(id)   -- valor en uso de una opción de Apariencia
    for _, z in ipairs((apar or {}).zonas or {}) do for _, o in ipairs(z.op or {}) do if o.id == id then return o.actual end end end
  end
  local function opcion(id, valor, texto, sub)
    local activa = actual(id) == valor
    return ui.column({ key = "bv-" .. id .. valor, gap = 2, align = "start", padding = 12, radius = 14, width = 200,
        fill = activa and "primary/0.30" or "surface_container/0.55", border = activa and "primary/0.85" or "outline/0.2", borderWidth = 1,
        onClick = function() cambiarApariencia("set " .. id .. " " .. valor) end }, {
      ui.label({ text = texto, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
      sub and ui.label({ text = sub, fontSize = C.fs(AP, 10), color = "on_surface_variant", maxWidth = 176 }) or nil,
    })
  end
  local cab, cuerpo = "", {}
  if paso == 1 then
    cab = "¿Qué tamaño te va mejor?"
    cuerpo = { ui.label({ text = "Barra, paneles y menús. Se ve al momento.", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
      ui.row({ key = "bv1", gap = 8 }, { opcion("tamano", "1.0", "Normal"), opcion("tamano", "1.1", "Algo más grande"),
        opcion("tamano", "1.2", "Grande", "El de serie"), opcion("tamano", "1.35", "Muy grande", "Pantallas lejos o 4K") }) }
  elseif paso == 2 then
    cab = "La barra y el dock"
    cuerpo = { ui.label({ text = "Puedes cambiarlo cuando quieras en Apariencia.", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
      titulo("BARRA", "棒", "secondary"),
      ui.row({ key = "bv2a", gap = 8 }, { opcion("b-ocultar", "false", "Siempre visible", "Arriba, con la hora y el sistema"),
        opcion("b-ocultar", "true", "Se esconde", "Aparece al llevar el ratón arriba") }),
      titulo("DOCK", "港", "tertiary"),
      ui.row({ key = "bv2b", gap = 8 }, { opcion("d-ver", "true", "Con dock", "Tus apps abajo, como en macOS"),
        opcion("d-ver", "false", "Sin dock", "Abre apps con Super+S") }) }
  elseif paso == 3 then
    cab = "Elige tu estética"
    local t = {}
    for _, e in ipairs(d.estilos or {}) do
      local activa = e.id == d.estilo
      t[#t + 1] = ui.row({ key = "bve-" .. e.id, gap = 8, align = "center", padding = 8, radius = 12, width = 200,
          fill = activa and "primary/0.30" or "surface_container/0.55", border = activa and "primary/0.85" or "outline/0.2", borderWidth = 1,
          onClick = function() irokai("estilo " .. e.id, false, true) end }, {
        ui.box({ width = 16, height = 16, radius = 8, fill = "#" .. (e.a or "888888") }),
        ui.label({ text = e.n or e.id, fontSize = C.fs(AP, 12), fontWeight = activa and "bold" or "normal", color = "on_surface" }),
      })
    end
    cuerpo = { ui.label({ text = "Cada fondo trae la suya; con Super+N cambias de fondo y con Super+Y de estética.", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
      ui.scroll({ key = "bv3", flexGrow = 1 }, { rejilla(t, 4) }) }
  elseif paso == 4 then
    cab = "¿Dónde estás? (para el tiempo)"
    local x = d.extra or {}
    cuerpo = { ui.label({ text = (x.CIUDAD == "auto" or (x.CIUDAD or "") == "") and "Ahora: automática, según tu conexión" or ("Ahora: " .. x.CIUDAD),
        fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      ui.row({ key = "bv4", gap = 6, align = "center" }, {
        ui.input({ key = "bv-ciu" .. aperturas, value = ciudadNueva or "", placeholder = "Escribe tu ciudad…", controlSize = "sm", width = 240,
          onChange = function(v) ciudadNueva = v end }),
        ui.button({ text = "Guardar", controlSize = "sm", variant = "primary", onClick = function()
          if ciudadNueva and ciudadNueva ~= "" then   -- si no la encuentra, se dice (antes se guardaba igual)
            local pedida = ciudadNueva
            ciudadError = "Buscando «" .. pedida .. "»…"; render()
            aparte(shq(IROKAI) .. " tiempo ciudad " .. shq(pedida), function(codigo, salida)
              local txt = salida:gsub("\27%[[%d;]*m", ""):gsub("^.*✘%s*", ""):gsub("%s+$", "")
              ciudadError = codigo ~= 0 and ("⚠ " .. txt) or nil
              if not ciudadError then ciudadNueva = nil end
              cargar()
            end)
          end end }),
        ui.button({ text = "Automática", controlSize = "sm", variant = "ghost", onClick = function() ciudadError = nil; aparte(shq(IROKAI) .. " tiempo auto", function() cargar() end) end }),
      }) }
  else
    cab = "5 atajos para empezar"
    local filas = {}
    for i, a in ipairs({ { "Super + M", "Este Centro: todo Irokai en un sitio" }, { "Super + N", "Siguiente fondo (mantén para elegir; F = favorito)" },
        { "Super + Y", "Cambiar de estética" }, { "Super + S", "Buscar y abrir apps" }, { "Super + H", "Todos los atajos, con buscador" } }) do
      filas[#filas + 1] = ui.row({ key = "bva" .. i, gap = 12, align = "center" }, {
        ui.label({ text = a[1], fontSize = C.fs(AP, 13), fontWeight = "bold", color = "primary", width = 110 }),
        ui.label({ text = a[2], fontSize = C.fs(AP, 12), color = "on_surface" }) })
    end
    cuerpo = { ui.column({ key = "bv5", gap = 10, align = "start" }, filas) }
  end
  local puntos = {}
  for i = 1, PASOS do puntos[#puntos + 1] = ui.box({ key = "bvp" .. i, width = i == paso and 22 or 8, height = 8, radius = 4,
    fill = i <= paso and "primary" or "outline/0.4" }) end
  local function ir(n) paso = n; if paso > PASOS then paso = 1; pestana = "inicio"; noctalia.runAsync("touch " .. shq(HOME .. "/.local/state/irokai/.bienvenida-hecha")) end; render() end
  local hijos = { ui.label({ text = "Bienvenido a Irokai 色界 · paso " .. paso .. " de " .. PASOS, fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
    ui.label({ text = cab, fontSize = C.fs(AP, 18), fontWeight = "bold", color = "on_surface" }) }
  for _, k in ipairs(cuerpo) do hijos[#hijos + 1] = k end
  hijos[#hijos + 1] = ui.spacer({ flexGrow = 1 })
  hijos[#hijos + 1] = ui.row({ key = "bv-nav", gap = 8, align = "center" }, {
    ui.button({ text = "Saltar", controlSize = "sm", variant = "ghost", onClick = function() ir(PASOS + 1) end }),
    ui.spacer({ flexGrow = 1 }), ui.row({ gap = 4, align = "center" }, puntos), ui.spacer({ flexGrow = 1 }),
    paso > 1 and ui.button({ text = "Atrás", glyph = "arrow-left", controlSize = "sm", variant = "ghost", onClick = function() ir(paso - 1) end }) or ui.spacer({}),
    ui.button({ text = paso == PASOS and "¡Listo!" or "Siguiente", controlSize = "sm", variant = "primary", onClick = function() ir(paso + 1) end }),
  })
  return ui.column({ key = "bienvenida", flexGrow = 1, gap = 12, align = "stretch" }, hijos)
end

local NOMBRES = { inicio = "Inicio", escritorio = "Escritorio", widgets = "Widgets", estetica = "Estética", apariencia = "Apariencia", ajustes = "Ajustes", arranque = "Arranque", atajos = "Atajos" }
local function resultados()
  palabras = {}
  for w in plano(buscaTodo):gmatch("%S+") do palabras[#palabras + 1] = w end
  if not apar then cargarApariencia() end
  if not vis then cargarVis() end
  if not wids then cargarWids() end
  local res = {}
  for _, p in ipairs({ { "inicio", inicio }, { "escritorio", escritorio }, { "widgets", widgets }, { "apariencia", apariencia }, { "ajustes", ajustes }, { "arranque", arranque } }) do
    captura = { p = p[1], nombre = NOMBRES[p[1]], res = res }
    pcall(p[2])
  end
  captura = nil; tono = "primary"
  local d = datos or {}
  for _, e in ipairs(d.estilos or {}) do   -- estéticas: un clic la pone
    if coincide("estetica", e.n, e.d, e.id) then
      res[#res + 1] = { p = "estetica", tarjeta = true, el = accion("bu-e-" .. e.id, "palette", e.n or e.id, "Poner esta estética", function() irokai("estilo " .. e.id, false, true) end, e.id == d.estilo) }
    end
  end
  for i, a in ipairs(d.atajos or {}) do
    if coincide("atajo", a.k, a.d) then
      res[#res + 1] = { p = "atajos", el = ui.row({ key = "bu-k" .. i, gap = 12, align = "center", paddingH = 10, paddingV = 6, radius = 10, fill = "surface_container/0.5" }, {
        ui.label({ text = a.d, fontSize = 12, color = "on_surface", flexGrow = 1, maxLines = 1 }), tecla(a.k) }) }
    end
  end
  local hijos, vistos = {}, {}
  for _, p in ipairs({ "inicio", "escritorio", "widgets", "estetica", "apariencia", "ajustes", "arranque", "atajos" }) do
    local filas, tarjetas = {}, {}
    for _, x in ipairs(res) do
      if x.p == p and not vistos[x.el] then vistos[x.el] = true; if x.tarjeta then tarjetas[#tarjetas + 1] = x.el else filas[#filas + 1] = x.el end end
    end
    if #filas + #tarjetas > 0 then
      hijos[#hijos + 1] = ui.row({ key = "bu-t-" .. p, gap = 8, align = "center" }, {
        titulo(C.mayus(NOMBRES[p]), nil, "primary"),
        ui.button({ text = "Ir a " .. NOMBRES[p], glyph = "arrow-right", controlSize = "sm", variant = "ghost", onClick = function()
          buscaTodo = ""; buscaGen = buscaGen + 1; pestana = p
          if p == "apariencia" then cargarApariencia() elseif p == "escritorio" then cargarVis() elseif p == "widgets" then cargarWids() elseif p == "arranque" then cargarArranque() end
          render() end }),
      })
      if #tarjetas > 0 then hijos[#hijos + 1] = rejilla(tarjetas, 4) end
      for _, f in ipairs(filas) do hijos[#hijos + 1] = f end
    end
  end
  if #hijos == 0 then
    hijos[1] = ui.label({ text = "Nada coincide con «" .. buscaTodo .. "». Prueba con otra palabra: color, barras, dock, fondo, sonido…", fontSize = 12, color = "on_surface_variant" })
  end
  return ui.scroll({ key = "sc-busca", flexGrow = 1, gap = 8 }, hijos)
end

render = function()
  nRejilla = 0
  if buscaTodo ~= "" and pestana ~= buscaPest then buscaTodo = ""; buscaGen = buscaGen + 1 end   -- un resultado llevó a otra pestaña
  local buscable = not salida and datos and pestana ~= "bienvenida" and pestana ~= "editor"
  AP = C.ap()
  local tabs = {}
  for _, t in ipairs({ { "inicio", "home", "Inicio" }, { "escritorio", "layout-dashboard", "Escritorio" }, { "widgets", "layout-grid", "Widgets" }, { "estetica", "palette", "Estética" },
      { "apariencia", "brush", "Apariencia" }, { "ajustes", "settings", "Ajustes" }, { "arranque", "rocket", "Arranque" }, { "atajos", "keyboard", "Atajos" } }) do
    tabs[#tabs + 1] = ui.button({ text = t[3], glyph = t[2], controlSize = "sm", variant = pestana == t[1] and "primary" or "ghost",
      onClick = function() pestana = t[1]; salida = nil; if t[1] == "apariencia" then cargarApariencia() elseif t[1] == "escritorio" then cargarVis() elseif t[1] == "widgets" then cargarWids() elseif t[1] == "arranque" then arrAviso = nil; cargarArranque() end; render() end })
  end
  local cuerpo
  if salida then cuerpo = vistaSalida()
  elseif buscable and buscaTodo ~= "" then cuerpo = resultados()
  elseif not datos then cuerpo = ui.label({ text = "Cargando…", fontSize = 12, color = "on_surface_variant" })
  elseif pestana == "estetica" then cuerpo = estetica()
  elseif pestana == "ajustes" then cuerpo = ajustes()
  elseif pestana == "atajos" then cuerpo = atajos()
  elseif pestana == "apariencia" then cuerpo = apariencia()
  elseif pestana == "escritorio" then cuerpo = escritorio()
  elseif pestana == "widgets" then cuerpo = widgets()
  elseif pestana == "editor" then local ok, v = pcall(editor); cuerpo = ok and v or ui.label({ text = "Error: " .. tostring(v), fontSize = 11, color = "error" })
  elseif pestana == "bienvenida" then local ok, v = pcall(bienvenida); cuerpo = ok and v or ui.label({ text = "Error: " .. tostring(v), fontSize = 11, color = "error" })
  elseif pestana == "arranque" then local ok, v = pcall(arranque); cuerpo = ok and v or ui.label({ text = "Error: " .. tostring(v), fontSize = 11, color = "error" })
  else cuerpo = inicio() end
  panel.render(ui.column({ flexGrow = 1, gap = 14, align = "stretch", padding = 6 }, {
    ui.row({ key = "cab", gap = 8, align = "center" }, {
      ui.label({ text = "色界", fontSize = 18, fontWeight = "bold", color = "primary" }),
      ui.label({ text = "Irokai", fontSize = 16, fontWeight = "bold", color = "on_surface" }),
      ui.spacer({ flexGrow = 1 }),
      ui.row({ key = "tabs", gap = 4 }, tabs),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = function() panel.close() end }),
    }),
    buscable and ui.row({ key = "buscar-todo", gap = 8, align = "center" }, {
      ui.input({ key = "bt" .. buscaGen .. "-" .. aperturas, value = buscaTodo, placeholder = "Buscar en todo Irokai: color, barras, dock, fondo, sonido, atajo…",
        controlSize = "md", flexGrow = 1, focus = pestana ~= "atajos" and pestana ~= "arranque",
        onChange = function(v) buscaTodo = v or ""; buscaPest = pestana; render() end }),
      buscaTodo ~= "" and ui.button({ glyph = "x", controlSize = "sm", variant = "ghost", tooltip = "Borrar la búsqueda",
        onClick = function() buscaTodo = ""; buscaGen = buscaGen + 1; render() end }) or ui.spacer({}),
    }) or ui.spacer({}),
    cuerpo,
  }))
end

function onKey(tecla, pulsada)
  if pulsada and pestana == "bienvenida" and not salida and (tecla == "Right" or tecla == "Left") then   -- ← → por los pasos
    paso = math.max(1, math.min(PASOS, paso + (tecla == "Right" and 1 or -1))); render(); return
  end
  if pulsada and tecla == "Escape" then
    if salida then salida = nil; render()
    elseif buscaTodo ~= "" then buscaTodo = ""; buscaGen = buscaGen + 1; render()   -- Esc primero borra la búsqueda
    else panel.close() end
  end
end

function onOpen(contexto)
  local c = tostring(contexto or "")
  if c == "estetica" or c == "ajustes" or c == "atajos" or c == "inicio" or c == "apariencia" or c == "escritorio" or c == "arranque" or c == "widgets" then pestana = c end
  local w, wt = c:match("^widget:([^:]*):?(%a*)$")   -- botón ⚙ de un widget: «widget:<id>:<tipo>» → sus ajustes
  if w then pestana = "widgets"; widSel = (w ~= "" and w ~= "?") and w or nil; widTipo = wt ~= "" and wt or nil end
  if c == "bienvenida" then pestana = "bienvenida"; paso = 1 elseif c == "bienvenida-sigue" then pestana = "bienvenida" end
  local n = tonumber(c:match("^bienvenida%-(%d)$") or "")   -- bienvenida-N: abre en ese paso (demo y pruebas)
  if n then pestana = "bienvenida"; paso = math.max(1, math.min(PASOS, n)) end
  if pestana == "bienvenida" then cargarApariencia() end
  if c == "editor" then pestana = "editor"; edit = nil; editError = nil; editTexto = {}; cargarEditor("") end   -- editor de la estética actual
  if pestana == "apariencia" then cargarApariencia() elseif pestana == "escritorio" then cargarVis() elseif pestana == "widgets" then cargarWids() elseif pestana == "arranque" then cargarArranque() end
  busca = ""; buscaTodo = ""; salida = nil; carpetaError = nil; ciudadError = nil; arrAviso = nil; ciudadNueva = nil; carpetaNueva = nil; aperturas = aperturas + 1   -- cajas de texto vacías
  sobre = nil; render(); cargar(); cargarAppsW()
  if c == "diagnostico" then verSalida("Diagnóstico", "diagnostico") elseif c == "apps" then verSalida("Apps a juego", "apps") end
  noctalia.setUpdateInterval(60)   -- solo mientras está abierto: repinta el resaltado del ratón si cambió
end
function onClose() sobre = nil; noctalia.setUpdateInterval(1000) end
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
