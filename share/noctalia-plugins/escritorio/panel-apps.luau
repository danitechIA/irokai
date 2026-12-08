--!nonstrict
-- 色界 Irokai Escritorio · panel «Apps» (Super+S, como en Windows)
--   · Buscar: escribe y pulsa Enter (↑↓ para elegir). Búsqueda aproximada: «vsc» encuentra VS Code.
--   · 📌 en cada app: fijarla o quitarla del dock de abajo.
--   · Pestaña «Dock»: ordenar (▲▼) o quitar las apps fijadas.
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render

local IROKAI = "~/.local/bin/irokai"
-- carpeta de Irokai (el plugin vive en <irokai>/share/noctalia-plugins/escritorio)
local IROKAI_HOME = (noctalia.pluginDir and noctalia.pluginDir() or ""):gsub("/share/noctalia%-plugins/escritorio/?$", "")

local apps, porId = nil, {}
local consulta, sel, pestana = "", 1, "apps"
local fijadas = {}

local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

-- ── lista de apps: la prepara share/apps.py fuera de Noctalia (leer cientos de .desktop
-- aquí dentro supera el límite de tiempo de los plugins) ──
local cargando = false
local function cargarApps()
  if apps or cargando then return end
  cargando = true
  noctalia.runAsync("python3 " .. IROKAI_HOME .. "/share/apps.py", function(r)
    cargando = false
    local lista = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(lista) == "table" then
      apps = lista
      for _, a in ipairs(apps) do porId[a.id] = a end
    else
      apps = {}
    end
    render()
  end)
end

local aperturas = 0
local entrada = nil   -- { t0 = ms }: las tarjetas aparecen en cascada al abrir (solo dura ~0,3 s)
-- (declarada antes de cargarFijadas: si no, allí era otra variable, vacía, y la cascada se quedaba congelada con
-- solo un par de apps a la vista)
local function cargarFijadas()
  noctalia.runAsync(IROKAI .. " dock lista", function(r)
    fijadas = {}
    for l in (r.stdout or ""):gmatch("[^\n]+") do fijadas[#fijadas + 1] = l end
    if entrada then entrada.t0 = noctalia.nowMs(); noctalia.setUpdateInterval(16) end   -- arranca la cascada ya con todo
    render()
  end)
end
local function estaFijada(id) for _, x in ipairs(fijadas) do if x == id then return true end end return false end

local function dock(accion, id)
  noctalia.runAsync(IROKAI .. " dock " .. accion .. " " .. shq(id), function() cargarFijadas() end)
end

local function abrir(app)
  if not app then return end
  local cmd = noctalia.commandExists("uwsm") and ("uwsm app -- " .. shq(app.id .. ".desktop")) or ("gio launch " .. shq(app.ruta))
  noctalia.runAsync(cmd .. " >/dev/null 2>&1 &")
  panel.close()
end

local iconos = {}   -- caché: buscar iconos es lo más caro
local function icono(app, lado)
  local clave = app.icono ~= "" and app.icono or app.id
  if iconos[clave] == nil then
    local ok, r = pcall(function() return noctalia.appIconPath(clave) end)
    iconos[clave] = (ok and type(r) == "string" and r ~= "" and noctalia.fileExists(r)) and r or false
  end
  local ok, p = true, iconos[clave]
  if p then
    return ui.image({ path = p, width = lado, height = lado, fit = "contain" })
  end
  return ui.column({ width = lado, height = lado, radius = 8, fill = (C.tono(AP, "primary") .. "/0.28"), align = "center" }, {
    ui.glyph({ name = "apps", size = math.floor(lado * 0.6), color = C.tono(AP, "primary") }) })
end

-- ── resultados de la búsqueda ──
local function resultados()
  if not apps then return {} end
  if consulta == "" then
    -- sin texto: primero las fijadas, luego todas
    local out, puestas = {}, {}
    for _, id in ipairs(fijadas) do if porId[id] then out[#out + 1] = porId[id]; puestas[id] = true end end
    for _, a in ipairs(apps) do if not puestas[a.id] then out[#out + 1] = a end end
    return out
  end
  local puntuadas = {}
  for _, a in ipairs(apps) do
    local s = noctalia.fuzzyScore(consulta, a.nombre)
    local s2 = noctalia.fuzzyScore(consulta, a.claves .. " " .. a.desc)
    local p = (s and s * 2 or nil) or s2
    if p then puntuadas[#puntuadas + 1] = { a = a, p = p } end
  end
  table.sort(puntuadas, function(x, y) return x.p > y.p end)
  local out = {}
  for i = 1, math.min(#puntuadas, 40) do out[i] = puntuadas[i].a end
  return out
end

-- ── cuadrícula (como los lanzadores modernos) ──
local COLS, ANCHO, ALTO = 6, 108, 108

local function tarjetaApp(app, i, elegida)
  local fija = estaFijada(app.id)
  local op = 1
  if entrada and noctalia.nowMs() - entrada.t0 > 36 * 18 + 140 then entrada = nil end   -- si update() no llegó, se ven ya
  if entrada then   -- cada tarjeta entra 18 ms después de la anterior, en 120 ms (cúbica de salida)
    local t = math.max(0, math.min(1, (noctalia.nowMs() - entrada.t0 - (i - 1) * 18) / 120))
    op = 1 - (1 - t) ^ 3
  end
  return ui.column({ key = "a" .. app.id, gap = C.hueco(AP, 8), align = "center", justify = "center", width = ANCHO, height = ALTO, radius = 18,
      opacity = op, fill = elegida and (C.tono(AP, "primary") .. "/0.30") or (fija and "surface_container/0.6" or nil),
      border = elegida and (C.tono(AP, "primary") .. "/0.7") or nil, borderWidth = elegida and 1 or 0,
      tooltip = app.desc ~= "" and app.desc or app.nombre, onClick = function() abrir(app) end }, {
    icono(app, 48),
    ui.label({ text = app.nombre, fontSize = C.fs(AP, 11), fontWeight = elegida and "bold" or nil, color = "on_surface", maxLines = 1,
      maxWidth = ANCHO - 12, textAlign = "center" }),
  })
end

local function vistaApps()
  local lista = resultados()
  if sel > #lista then sel = math.max(1, #lista) end
  local filas = {}
  if not apps then
    filas[1] = ui.label({ text = "Cargando apps…", fontSize = C.fs(AP, 12), color = "on_surface_variant" })
  elseif #lista == 0 then
    filas[1] = ui.label({ text = "Ninguna app coincide con «" .. consulta .. "»", fontSize = C.fs(AP, 12), color = "on_surface_variant" })
  else
    local fila = {}
    local limite = (entrada and 36) or #lista      -- durante la entrada solo las que se ven
    for i, a in ipairs(lista) do
      if i > limite then break end
      fila[#fila + 1] = tarjetaApp(a, i, i == sel)
      if #fila == COLS or i == #lista or i == limite then
        filas[#filas + 1] = ui.row({ key = "f" .. i, gap = C.hueco(AP, 6), align = "start" }, fila); fila = {}
      end
    end
  end
  return ui.scroll({ key = "lista", flexGrow = 1, gap = C.hueco(AP, 6) }, filas)
end

local function vistaDock()
  local filas = {
    ui.label({ text = "Apps fijadas abajo, en orden. Para añadir más, búscalas y pulsa 📌.", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
  }
  for i, id in ipairs(fijadas) do
    local a = porId[id] or { id = id, nombre = id, desc = "", icono = id }
    filas[#filas + 1] = ui.row({ key = "d" .. id, gap = C.hueco(AP, 10), align = "center", padding = C.hueco(AP, 6), radius = 10, fill = "surface_container/0.4" }, {
      ui.label({ text = tostring(i), fontSize = C.fs(AP, 11), color = "on_surface_variant", width = 16 }),
      icono(a, 26),
      ui.label({ text = a.nombre, fontSize = C.fs(AP, 13), color = "on_surface", flexGrow = 1 }),
      ui.button({ glyph = "chevron-up", variant = "ghost", controlSize = "sm", enabled = i > 1, tooltip = "Mover a la izquierda", onClick = function() dock("subir", id) end }),
      ui.button({ glyph = "chevron-down", variant = "ghost", controlSize = "sm", enabled = i < #fijadas, tooltip = "Mover a la derecha", onClick = function() dock("bajar", id) end }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", tooltip = "Quitar del dock", onClick = function() dock("quitar", id) end }),
    })
  end
  if #fijadas == 0 then filas[#filas + 1] = ui.label({ text = "El dock está vacío.", fontSize = C.fs(AP, 12), color = "on_surface_variant" }) end
  return ui.scroll({ key = "dock", flexGrow = 1, gap = C.hueco(AP, 4) }, filas)
end

render = function()
  AP = C.ap()
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 10), align = "stretch", padding = C.hueco(AP, 4) }, {
    ui.row({ key = "cab", gap = C.hueco(AP, 8), align = "center" }, {
      ui.glyph({ name = "search", size = 18, color = C.tono(AP, "primary") }),
      ui.input({ key = "q" .. aperturas, value = consulta, placeholder = "Buscar apps…  (Enter abre · flechas eligen)", focus = true,
        flexGrow = 1, onChange = function(v) consulta = v or ""; sel = 1; pestana = "apps"; render() end,
        onSubmit = function() abrir(resultados()[sel]) end }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = function() panel.close() end }),
    }),
    ui.row({ key = "tabs", gap = C.hueco(AP, 6) }, {
      ui.button({ text = "Apps", glyph = "apps", controlSize = "sm", variant = pestana == "apps" and "primary" or "ghost",
        onClick = function() pestana = "apps"; render() end }),
      ui.button({ text = "Dock (" .. #fijadas .. ")", glyph = "layout-bottombar", controlSize = "sm", variant = pestana == "dock" and "primary" or "ghost",
        onClick = function() pestana = "dock"; render() end }),
      ui.spacer({ flexGrow = 1 }),
      pestana == "apps" and resultados()[sel] and (function()
        local a = resultados()[sel]; local fija = estaFijada(a.id)
        return ui.button({ text = (fija and "Quitar del dock: " or "Fijar en el dock: ") .. a.nombre, glyph = fija and "pinned-off" or "pin",
          controlSize = "sm", variant = "ghost", onClick = function() dock(fija and "quitar" or "poner", a.id) end })
      end)() or ui.spacer({}),
    }),
    pestana == "dock" and vistaDock() or vistaApps(),
  }))
end

function onKey(chord, pressed)
  if not pressed then return end
  if chord == "Down" then sel = sel + COLS; render()
  elseif chord == "Up" then sel = math.max(1, sel - COLS); render()
  elseif chord == "Right" then sel = sel + 1; render()
  elseif chord == "Left" then sel = math.max(1, sel - 1); render()
  elseif chord == "Return" then abrir(resultados()[sel])
  elseif chord == "Escape" then panel.close() end
end

function update()
  if entrada then
    if noctalia.nowMs() - entrada.t0 > 36 * 18 + 140 then entrada = nil; noctalia.setUpdateInterval(1000) end
    render()
  end
end

function onOpen()
  aperturas = aperturas + 1   -- caja de búsqueda nueva: si no, conservaba lo escrito la vez anterior
  consulta, sel, pestana = "", 1, "apps"
  -- Sin entrada en cascada: dependía de update() a 16 ms, que en este panel no llega a ejecutarse, y las apps se
  -- quedaban invisibles (solo salían 2). Aparecen todas de golpe, que además gasta menos.
  entrada = nil
  cargarApps()
  cargarFijadas()
  render()
end
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
