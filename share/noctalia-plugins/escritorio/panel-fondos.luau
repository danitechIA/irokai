--!nonstrict
-- 色界 Irokai Escritorio · selector de fondos en carrusel (Super + mantener N)
--   ← →  o rueda: cambiar de fondo   ·   ↑ ↓: categoría   ·   Tab o puntos de color: filtrar por color
--   Enter o clic en el central: ponerlo   ·   F: favorito ♥   ·   Supr: ocultar (no se borra)
--   Esc: cerrar. Los fondos de los lados son clicables (te mueves a ellos).
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render

local HOME = noctalia.getenv("HOME") or ""
local IROKAI_HOME = (noctalia.pluginDir and noctalia.pluginDir() or ""):gsub("/share/noctalia%-plugins/escritorio/?$", "")
local IROKAI = HOME .. "/.local/bin/irokai"

local todos, cats = nil, {}
local lista, idx, cat = {}, 1, "todas"
local cargando = false
pregenerado = false

local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

-- filtro por color (punto de colores encima del carrusel): se combina con la categoría
local color = nil
local COLORES = { { "rojo", "#e53935" }, { "naranja", "#fb8c00" }, { "amarillo", "#fdd835" }, { "verde", "#43a047" },
  { "cian", "#00acc1" }, { "azul", "#1e88e5" }, { "morado", "#8e24aa" }, { "rosa", "#ec407a" }, { "oscuro", "#212121" }, { "claro", "#eeeeee" } }

-- orden del selector (botón junto a los colores; se recuerda): categoría · más nuevos · por color · favoritos primero
local ORDEN_F = HOME .. "/.local/state/irokai/.selector-orden"
local ORDENES = { { "categoria", "Categoría", "folders" }, { "nuevos", "Más nuevos", "clock" }, { "color", "Por color", "palette" }, { "favoritos", "♥ primero", "heart" } }
local orden = ((noctalia.readFile(ORDEN_F) or "categoria"):gsub("%s+", ""))
local RANGO_COLOR = {}
for i, c in ipairs(COLORES) do RANGO_COLOR[c[1]] = i end
local function ordenar()
  local pos = {}
  for i, f in ipairs(lista) do pos[f] = i end   -- desempate estable: el orden de la lista (categoría y nombre)
  local clave
  if orden == "nuevos" then clave = function(f) return -(f.t or 0) end
  elseif orden == "color" then clave = function(f) return RANGO_COLOR[f.k] or 99 end
  elseif orden == "favoritos" then clave = function(f) return f.f and 0 or 1 end
  else return end
  table.sort(lista, function(a, b) local x, y = clave(a), clave(b); if x ~= y then return x < y end; return pos[a] < pos[b] end)
end

local function filtrar()
  lista = {}
  for _, f in ipairs(todos or {}) do
    if (cat == "todas" or f.c == cat or (cat == "favoritos" and f.f)) and (not color or f.k == color) then lista[#lista + 1] = f end
  end
  ordenar()
  if idx > #lista then idx = math.max(1, #lista) end
end

local function cargar()
  if cargando then return end
  cargando = true
  local actual = (noctalia.readFile(HOME .. "/.local/state/irokai/fondo") or ""):gsub("%s+$", "")
  local walls = HOME .. "/Imágenes/Wallpapers"
  local conf = noctalia.readFile(HOME .. "/.config/irokai/irokai.conf") or ""
  local w = conf:match('WALLPAPERS="([^"]+)"'); if w then walls = w:gsub("%$HOME", HOME) end
  noctalia.runAsync("python3 " .. shq(IROKAI_HOME .. "/share/fondos_lista.py") .. " " .. shq(walls) .. " "
      .. shq(HOME .. "/.cache/irokai/miniaturas") .. " " .. shq(actual), function(r)
    cargando = false
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) ~= "table" or type(d.fondos) ~= "table" then todos = {}; render(); return end
    todos = d.fondos
    local vistos = {}
    cats = { "todas" }
    for _, f in ipairs(todos) do if f.f then cats[2] = "favoritos"; break end end
    for _, f in ipairs(todos) do if not vistos[f.c] then vistos[f.c] = true; cats[#cats + 1] = f.c end end
    cat = "todas"; filtrar()
    -- d.actual es la posición en el orden de fondos_lista.py; filtrar() reordena (más nuevos, color, favoritos):
    -- se busca el fondo actual en la lista ya ordenada (si no, se abría sobre otro y Enter ponía uno distinto)
    local actualRuta = todos[(d.actual or 0) + 1] and todos[(d.actual or 0) + 1].o
    idx = 1
    for i, f in ipairs(lista) do if f.o == actualRuta then idx = i; break end end
    render()
    if not pregenerado then   -- una vez por sesión: crea en segundo plano las tarjetas que falten
      pregenerado = true
      noctalia.runAsync("(python3 " .. shq(IROKAI_HOME .. "/share/fondos_lista.py") .. " " .. shq(walls) .. " " .. shq(HOME .. "/.cache/irokai/miniaturas")
          .. " '' > /tmp/irokai-fondos.$$.json; for s in tarjetas colores_fondos; do nice -n 19 ionice -c3 python3 "
          .. shq(IROKAI_HOME .. "/share/") .. "$s.py /tmp/irokai-fondos.$$.json; done; rm -f /tmp/irokai-fondos.$$.json) >/dev/null 2>&1 &")
    end
  end)
end

local anim = nil                      -- { t0 = ms }: la central «entra» (crece y se ilumina) al moverte. Declarada ANTES de mover(): si no, mover() escribía una global y el panel se quedaba a 60 Hz
local function mover(n)
  if #lista == 0 then return end
  idx = ((idx - 1 + n) % #lista) + 1
  anim = { t0 = noctalia.nowMs() }; noctalia.setUpdateInterval(16)
  render()
end

local function cambiarCat(n)
  local i = 1
  for k, c in ipairs(cats) do if c == cat then i = k end end
  cat = cats[((i - 1 + n) % #cats) + 1]
  if color then   -- la categoría nueva no tiene fondos de ese color: fuera el filtro (si no, «No hay fondos aquí»)
    local hay = false
    for _, f in ipairs(todos or {}) do if (cat == "todas" or f.c == cat or (cat == "favoritos" and f.f)) and f.k == color then hay = true; break end end
    if not hay then color = nil end
  end
  idx = 1; filtrar(); render()
end

local function aplicar()
  local f = lista[idx]
  if not f then return end
  noctalia.runAsync(shq(IROKAI) .. (f.v and " animado " or " fondo ") .. shq(f.o) .. " >/dev/null 2>&1")
  panel.close()
end

-- ♥ y ocultar: se marca en el momento (sin recargar la lista) y se guarda con irokai fondo favorito|ocultar
local function favorito()
  local f = lista[idx]
  if not f or f.v then return end
  f.f = not f.f
  if f.f and cats[2] ~= "favoritos" then table.insert(cats, 2, "favoritos") end
  noctalia.runAsync(shq(IROKAI) .. " fondo favorito " .. shq(f.o) .. (f.f and " si" or " no") .. " >/dev/null 2>&1")
  if cat == "favoritos" and not f.f then filtrar() end
  render()
end
local function ocultar()
  local f = lista[idx]
  if not f or f.v then return end
  noctalia.runAsync("IROKAI_NO_SALTAR=1 " .. shq(IROKAI) .. " fondo ocultar " .. shq(f.o) .. " >/dev/null 2>&1")
  for i, x in ipairs(todos) do if x == f then table.remove(todos, i); break end end
  filtrar(); render()
end

-- ── Tarjetas inclinadas (paralelogramos, como el carrusel del vídeo de referencia) ──
-- Noctalia no inclina elementos: cada tarjeta se genera UNA vez como PNG ya inclinado (esquinas
-- transparentes) y se guarda en la caché. Las siguientes veces solo se lee del disco.
local TARJ = HOME .. "/.cache/irokai/tarjetas"
local INCL = 14                       -- grados de inclinación
local TAM = { c = { 560, 320 }, l = { 150, 300 }, ll = { 104, 260 }, h = { 132, 114 } }   -- central · lateral · lejana · hexágono
local pedidas = {}
local refrescar = 0                   -- redibujar unas veces más tras crear una tarjeta (la imagen carga async)

local function ruta(f, tipo) return TARJ .. "/" .. tipo .. "/" .. (f.m or f.o):gsub("[/ ]", "_"):gsub("%.%w+$", "") .. ".png" end
-- Cola de miniaturas: como mucho 3 a la vez. Antes se pedían ~50 de golpe (panal + página siguiente), algunas órdenes se
-- perdían sin respuesta y su marca de «pedida» se quedaba para siempre: huecos vacíos hasta reiniciar Noctalia.
-- Una petición sin respuesta en 20 s se da por perdida y se puede volver a pedir.
local cola, enMarcha = {}, 0
local function siguiente()
  while enMarcha < 3 and #cola > 0 do
    local t = table.remove(cola, 1)
    enMarcha = enMarcha + 1
    noctalia.runAsync(t.cmd, function()
      enMarcha = math.max(0, enMarcha - 1); pedidas[t.r] = nil; refrescar = 3; noctalia.setUpdateInterval(100); render(); siguiente()
    end)
  end
end
local function pedir(f, tipo)
  local r = ruta(f, tipo)
  if noctalia.fileExists(r) then return r end
  local p = pedidas[r]
  if p and noctalia.nowMs() - p < 20000 then return nil end
  pedidas[r] = noctalia.nowMs()
  local w, h = TAM[tipo][1], TAM[tipo][2]
  -- la central sale del original (más nítida), salvo en los animados: de un vídeo se usa su fotograma
  local src = (tipo == "c" and not f.v and f.o ~= "" and noctalia.fileExists(f.o)) and (f.o .. "[0]") or f.m
  -- fondo recién añadido (p. ej. los de Irokai tras actualizar): aún sin miniatura → del original (un vídeo no: hueco)
  if (src or "") == "" then src = (not f.v and (f.o or "") ~= "") and (f.o .. "[0]") or nil end
  if not src then return nil end
  local forma = string.format("-alpha set -background none -shear -%dx0", INCL)
  if tipo == "h" then   -- hexágono de lados planos arriba y abajo (vista «panal»)
    forma = string.format("-alpha set \\( +clone -alpha transparent -fill white -draw %s \\) -compose DstIn -composite",
      shq(string.format("polygon %d,0 %d,0 %d,%d %d,%d %d,%d 0,%d", w // 4, w - w // 4, w - 1, h // 2, w - w // 4, h - 1, w // 4, h - 1, h // 2)))
  end
  cola[#cola + 1] = { r = r, cmd = string.format("mkdir -p %s && nice magick -define jpeg:size=%dx%d %s -resize %dx%d^ -gravity center -extent %dx%d %s -strip %s && mv -f %s %s",
      shq(TARJ .. "/" .. tipo), w * 2, h * 2, shq(src), w, h, w, h, forma, shq(r .. ".tmp.png"), shq(r .. ".tmp.png"), shq(r)) }
  if tipo == "c" then table.insert(cola, 1, table.remove(cola)) end   -- la central, la primera
  siguiente()
  return nil
end

local function tarjeta(f, tipo, clave, opac, escala, onClick)
  local w, h = TAM[tipo][1], TAM[tipo][2]
  local ancho = math.floor((w + h * math.tan(math.rad(INCL))) * (escala or 1)); local alto = math.floor(h * (escala or 1))
  local r = f and pedir(f, tipo)
  local hijo = r and ui.image({ key = clave .. "i", path = r, width = ancho, height = alto, fit = "stretch" })
      or ui.box({ key = clave .. "b", width = ancho, height = alto, radius = 6, fill = "surface_container/0.55" })
  return ui.column({ key = clave, gap = C.hueco(AP, 0), align = "center", opacity = opac, onClick = onClick }, { hijo })
end

local function vecino(d) return #lista > 0 and lista[((idx - 1 + d) % #lista) + 1] or nil end

-- ── Vista «panal» (hexágonos, como el selector del vídeo de referencia 1) ──
local VISTA_F = HOME .. "/.local/state/irokai/.selector-vista"
local vista = ((noctalia.readFile(VISTA_F) or "carrusel"):gsub("%s+", ""))
local HCOLS, HFILAS = 9, 3
local function panal()
  local w, h = TAM.h[1], TAM.h[2]
  local porPagina = HCOLS * HFILAS
  local inicio = math.floor((idx - 1) / porPagina) * porPagina   -- página que contiene la elegida
  local filas = {}
  for fi = 0, HFILAS - 1 do
    local celdas = {}
    if fi % 2 == 1 then celdas[1] = ui.box({ width = w // 2 }) end   -- filas alternas desplazadas: encajan como un panal
    for co = 1, HCOLS do
      local i = inicio + fi * HCOLS + co
      local f = lista[i]
      if f then
        local r = pedir(f, "h")
        local elegida = i == idx
        celdas[#celdas + 1] = ui.column({ key = "h" .. i, width = w, height = h, align = "center", justify = "center",
            opacity = elegida and 1 or 0.72, onClick = function() if idx == i then aplicar() else idx = i; render() end end }, {
          (r and noctalia.fileExists(r)) and ui.image({ key = "hi" .. i, path = r,   -- r = nil mientras se genera la miniatura (fondos nuevos)
           width = elegida and w or w - 14, height = elegida and h or h - 12, fit = "stretch" })
            or ui.box({ width = w - 14, height = h - 12, radius = 10, fill = "surface_container/0.55" }),
        })
      end
    end
    filas[#filas + 1] = ui.row({ key = "hf" .. fi, gap = C.hueco(AP, 6), align = "center" }, celdas)
  end
  -- adelanta la página siguiente
  for i = inicio + porPagina + 1, math.min(#lista, inicio + porPagina * 2) do pedir(lista[i], "h") end
  return ui.column({ key = "panal", gap = C.hueco(AP, 4), align = "center", flexGrow = 1, justify = "center" }, filas)
end
local function cambiarOrden()
  local i = 1
  for k, o in ipairs(ORDENES) do if o[1] == orden then i = k end end
  orden = ORDENES[i % #ORDENES + 1][1]
  noctalia.runAsync("printf %s " .. orden .. " > " .. shq(ORDEN_F))
  idx = 1; filtrar(); render()
end
local function cambiarVista()
  vista = vista == "panal" and "carrusel" or "panal"
  noctalia.runAsync("printf %s " .. vista .. " > " .. shq(VISTA_F))
  render()
end

render = function()
  AP = C.ap()
  local kids = {}
  local chips = {}
  for _, c in ipairs(cats) do
    chips[#chips + 1] = ui.button({ text = c == "todas" and "Todas" or c == "favoritos" and "♥ Favoritos" or C.mayus(c), controlSize = "sm",
      variant = c == cat and "primary" or "ghost", onClick = function() cat = c; idx = 1; filtrar(); if #lista == 0 and color then color = nil; filtrar() end; render() end })
  end
  kids[#kids + 1] = ui.row({ key = "cats", gap = C.hueco(AP, 4), align = "center", justify = "center" }, chips)
  -- Colores: «Todos» siempre a la vista para quitar el filtro; cada punto dice cuántos fondos de ese color hay en la
  -- categoría elegida y, si no hay ninguno, sale apagado y no se puede elegir (antes llevaba a «No hay fondos aquí»).
  local cuenta = {}
  for _, f in ipairs(todos or {}) do
    if cat == "todas" or f.c == cat or (cat == "favoritos" and f.f) then cuenta[f.k or ""] = (cuenta[f.k or ""] or 0) + 1 end
  end
  local puntos = { ui.button({ key = "col-todos", text = "Todos los colores", glyph = "palette", controlSize = "sm",
    variant = color == nil and "primary" or "ghost", onClick = function() color = nil; idx = 1; filtrar(); render() end }) }
  for _, c in ipairs(COLORES) do
    local activo, n = color == c[1], cuenta[c[1]] or 0
    puntos[#puntos + 1] = ui.row({ key = "col-" .. c[1], width = activo and 26 or 20, height = activo and 26 or 20, radius = 13,
        align = "center", justify = "center", fill = c[2], opacity = (n > 0 or activo) and 1 or 0.18,
        border = activo and "on_surface" or "outline/0.4", borderWidth = activo and 2 or 1,
        tooltip = C.mayus(c[1]) .. " · " .. n .. (n == 1 and " fondo" or " fondos"),
        onClick = function() if n == 0 and not activo then return end; color = activo and nil or c[1]; idx = 1; filtrar(); render() end }, {})
  end
  puntos[#puntos + 1] = ui.box({ width = 18 })
  local oa = ORDENES[1]
  for _, o in ipairs(ORDENES) do if o[1] == orden then oa = o end end
  puntos[#puntos + 1] = ui.button({ key = "orden", text = "Orden: " .. oa[2], glyph = oa[3], controlSize = "sm", variant = "ghost",
    tooltip = "Cambiar el orden (O)", onClick = cambiarOrden })
  puntos[#puntos + 1] = ui.button({ text = vista == "panal" and "Carrusel" or "Panal", glyph = vista == "panal" and "carousel-horizontal" or "hexagons",
    controlSize = "sm", variant = "ghost", onClick = cambiarVista })
  kids[#kids + 1] = ui.row({ key = "colores", gap = C.hueco(AP, 10), align = "center", justify = "center" }, puntos)

  if not todos then
    kids[#kids + 1] = ui.label({ text = "Cargando fondos…", fontSize = C.fs(AP, 13), color = "on_surface_variant" })
  elseif #lista == 0 then
    local fav = cat == "favoritos"
    kids[#kids + 1] = ui.column({ key = "vacio", gap = C.hueco(AP, 8), align = "center", justify = "center", flexGrow = 1 }, {
      ui.glyph({ name = fav and "heart" or "photo-off", size = 40, color = "primary/0.6" }),
      ui.label({ text = fav and "Aún no tienes favoritos" or "No hay fondos aquí", fontSize = C.fs(AP, 16), fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = fav and "Pulsa ♥ (o F) en un fondo que te guste y saldrá aquí" or "Prueba otra categoría o quita el filtro de color",
        fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      ui.row({ gap = 8, align = "center" }, {
        color and ui.button({ text = "Quitar el color", glyph = "x", controlSize = "sm", variant = "primary", onClick = function() color = nil; idx = 1; filtrar(); render() end }) or ui.spacer({}),
        cat ~= "todas" and ui.button({ text = "Ver todos los fondos", glyph = "photo", controlSize = "sm", variant = "ghost", onClick = function() cat = "todas"; color = nil; idx = 1; filtrar(); render() end }) or ui.spacer({}),
      }),
    })
  else
    local f = lista[idx]
    if vista == "panal" then
      local ok, res = pcall(panal)   -- si algo falla, se ve el error en vez de romper el panel
      kids[#kids + 1] = ok and res or ui.label({ text = "Panal: " .. tostring(res), fontSize = C.fs(AP, 12), color = "error" })
    else
    -- entrada de la central: 140 ms, de 0,9× y apagada a tamaño completo (cúbica de salida)
    local k = 1
    if anim then
      local t = math.min(1, (noctalia.nowMs() - anim.t0) / 140)
      k = 1 - (1 - t) ^ 3
      if t >= 1 then anim = nil; noctalia.setUpdateInterval(1000) end
    end
    kids[#kids + 1] = ui.row({ key = "carrusel", gap = C.hueco(AP, 10), align = "center", justify = "center", flexGrow = 1 }, {
      tarjeta(vecino(-2), "ll", "m2", 0.45, 1, function() mover(-2) end),
      tarjeta(vecino(-1), "l",  "m1", 0.75, 1, function() mover(-1) end),
      tarjeta(f, "c", "c0", 0.55 + 0.45 * k, 0.9 + 0.1 * k, aplicar),
      tarjeta(vecino(1),  "l",  "p1", 0.75, 1, function() mover(1) end),
      tarjeta(vecino(2),  "ll", "p2", 0.45, 1, function() mover(2) end),
    })
    -- adelanta las de al lado para que moverse sea instantáneo
    for _, d in ipairs({ -3, 3 }) do local v = vecino(d); if v then pedir(v, "l") end end
    for _, d in ipairs({ -1, 1 }) do local v = vecino(d); if v then pedir(v, "c") end end
    end
    kids[#kids + 1] = ui.column({ key = "info", gap = C.hueco(AP, 2), align = "center" }, {
      ui.row({ key = "acc", gap = C.hueco(AP, 6), align = "center", justify = "center" }, {
        ui.label({ text = f.n, fontSize = C.fs(AP, 15), fontWeight = "bold", color = "on_surface" }),
        not f.v and ui.button({ key = "fav", glyph = f.f and "heart-filled" or "heart", controlSize = "sm", variant = f.f and "primary" or "ghost",
          tooltip = f.f and "Quitar de favoritos (F)" or "Favorito (F)", onClick = favorito }) or nil,
        not f.v and ui.button({ key = "ocu", glyph = "eye-off", controlSize = "sm", variant = "ghost",
          tooltip = "Ocultar: no vuelve a salir, no se borra (Supr)", onClick = ocultar }) or nil,
      }),
      #(f.p or {}) > 0 and ui.row({ key = "pal", gap = 4, align = "center", justify = "center" }, (function()
        local t = {}
        for i, h in ipairs(f.p) do t[#t + 1] = ui.box({ key = "pc" .. i, width = 22, height = 10, radius = 5, fill = h }) end
        return t
      end)()) or ui.box({ height = 10 }),
      ui.label({ text = C.mayus(f.c) .. "  ·  " .. idx .. " / " .. #lista .. "   ·   " .. (vista == "panal" and "flechas: moverse" or "← →  ·  ↑ ↓ categoría") .. "  ·  Tab color  ·  Enter poner  ·  Esc", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
    })
  end
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 12), align = "stretch", padding = C.hueco(AP, 6) }, kids))
end

function update()
  if anim then render(); return end
  if refrescar > 0 then refrescar = refrescar - 1; render(); if refrescar == 0 then noctalia.setUpdateInterval(1000) end end
end

function onKey(tecla, pulsada)
  if not pulsada then return end
  if tecla == "Right" then mover(1)
  elseif tecla == "Left" then mover(-1)
  elseif tecla == "Down" then if vista == "panal" then idx = math.min(#lista, idx + HCOLS); render() else cambiarCat(1) end
  elseif tecla == "Up" then if vista == "panal" then idx = math.max(1, idx - HCOLS); render() else cambiarCat(-1) end
  elseif tecla == "Tab" then   -- siguiente color del filtro (y vuelta a «todos»)
    local i = 0
    for k, c in ipairs(COLORES) do if c[1] == color then i = k end end
    color = COLORES[i + 1] and COLORES[i + 1][1] or nil; idx = 1; filtrar(); render()
  elseif tecla == "Return" or tecla == "Space" then aplicar()
  elseif tecla == "F" or tecla == "f" then favorito()
  elseif tecla == "Delete" then ocultar()
  elseif tecla == "O" or tecla == "o" then cambiarOrden()
  elseif tecla == "V" or tecla == "v" then cambiarVista()
  elseif tecla == "Escape" then panel.close() end
end

function onScroll(eje, pasos)
  if (pasos or 0) ~= 0 then mover(pasos > 0 and 1 or -1) end
end

function onOpen()
  todos = nil; color = nil; render(); cargar()
end
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
