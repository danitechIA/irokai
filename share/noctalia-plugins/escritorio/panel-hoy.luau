--!nonstrict
-- 色界 Irokai Escritorio · panel «Hoy» (Super+O): todo de un vistazo, como los paneles de resumen de los
-- escritorios modernos. Hora y día, tiempo, calendario del mes, estado del sistema y la música.
-- No pide nada nuevo: usa los datos que ya recoge el servicio del plugin (clima, sis, musica).
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render

local KANJI_DIA = { "日", "月", "火", "水", "木", "金", "土" }

local function abrir(id) return function() panel.close(); noctalia.runAsync("noctalia msg panel-open irokai/escritorio:" .. id) end end

local function tarjeta(clave, tono, kids, onClick)
  return ui.column({ key = clave, gap = C.hueco(AP, 10), align = "stretch", padding = C.hueco(AP, 14), radius = 18, flexGrow = 1,
      fill = tono .. "/0.12", border = tono .. "/0.35", borderWidth = 1, onClick = onClick }, kids)
end

local function sello(texto, tam, tono, glifo)
  return ui.row({ width = tam, height = tam, radius = math.floor(tam * 0.28), align = "center", justify = "center", fill = tono }, {
    glifo and ui.glyph({ name = glifo, size = math.floor(tam * 0.6), color = "on_" .. tono })
      or ui.label({ text = texto, fontSize = math.floor(tam * 0.52), fontWeight = "bold", color = "on_" .. tono }),
  })
end

-- ── cabecera: día en kanji + hora grande + tiempo ahora ──
local function cabecera(t)
  local w = C.estado("clima")
  local clima = {}
  if type(w) == "table" and not w.error and w.temp then
    local desc, icono = C.clima(w.codigo, w.dia)
    clima = {
      ui.spacer({ flexGrow = 1 }),
      ui.column({ gap = C.hueco(AP, 2), align = "end" }, {
        ui.label({ text = C.temp(w.temp, w.unidad), fontSize = C.fs(AP, 30), fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = desc, fontSize = C.fs(AP, 11), color = "on_surface_variant", maxLines = 1 }),
      }),
      sello(nil, 54, C.tono(AP, "secondary"), icono),
    }
  end
  local kids = {
    sello(KANJI_DIA[t.wday], 64, C.tono(AP, "primary")),
    ui.column({ gap = C.hueco(AP, 2), align = "start", onClick = abrir("panel-reloj") }, {   -- la hora → Reloj; el resto → Tiempo
      ui.row({ gap = C.hueco(AP, 4), align = "end" }, {
        ui.label({ text = os.date("%H:%M"), fontSize = C.fs(AP, 40), fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = string.format(":%02d", t.sec), fontSize = C.fs(AP, 18), fontWeight = "bold", color = C.tono(AP, "primary") }),
      }),
      ui.label({ text = string.format("%s, %d de %s", C.DIAS[t.wday], t.day, C.MESES[t.month]), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
    }),
  }
  for _, k in ipairs(clima) do kids[#kids + 1] = k end
  return ui.row({ key = "cab", gap = C.hueco(AP, 14), align = "center", padding = C.hueco(AP, 16), radius = 22, fill = (C.tono(AP, "primary") .. "/0.20"), border = (C.tono(AP, "primary") .. "/0.5"), borderWidth = 1,
    onClick = abrir("panel-tiempo") }, kids)
end

-- ── calendario compacto del mes ──
local function calendario(t)
  local primero = tonumber(os.date("%w", os.time({ year = t.year, month = t.month, day = 1, hour = 12 })))
  local dias = tonumber(os.date("%d", os.time({ year = t.year, month = t.month + 1, day = 0, hour = 12 })))
  local hueco = (primero + 6) % 7          -- semana empezando en lunes
  local filas = { ui.row({ gap = C.hueco(AP, 4) }, (function()
    local c = {}
    for _, d in ipairs({ "L", "M", "X", "J", "V", "S", "D" }) do
      c[#c + 1] = ui.row({ width = 28, align = "center", justify = "center" }, {
        ui.label({ text = d, fontSize = C.fs(AP, 10), fontWeight = "bold", color = C.tono(AP, "tertiary") }) })
    end
    return c
  end)()) }
  local fila, n = {}, 0
  for _ = 1, hueco do fila[#fila + 1] = ui.row({ width = 28, height = 24 }, {}); n = n + 1 end   -- hueco transparente
  for d = 1, dias do
    local hoy = d == t.day
    fila[#fila + 1] = ui.row({ width = 28, height = 24, radius = 8, align = "center", justify = "center", fill = hoy and C.tono(AP, "tertiary") or nil }, {
      ui.label({ text = tostring(d), fontSize = C.fs(AP, 11), fontWeight = hoy and "bold" or nil, color = hoy and ("on_" .. C.tono(AP, "tertiary")) or "on_surface" }) })
    n = n + 1
    if n % 7 == 0 then filas[#filas + 1] = ui.row({ gap = C.hueco(AP, 4) }, fila); fila = {} end
  end
  if #fila > 0 then filas[#filas + 1] = ui.row({ gap = C.hueco(AP, 4) }, fila) end
  return tarjeta("cal", C.tono(AP, "tertiary"), {
    ui.label({ text = C.MESES[t.month]:gsub("^%l", string.upper) .. " " .. t.year, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
    ui.column({ gap = C.hueco(AP, 3), align = "start" }, filas),
  }, abrir("panel-reloj"))
end

-- ── sistema ──
local function sistema()
  local s = C.estado("sis")
  local kids = { ui.label({ text = "Sistema", fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }) }
  if type(s) == "table" then
    local function linea(nombre, pct)
      return ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
        ui.label({ text = nombre, fontSize = C.fs(AP, 11), fontWeight = "bold", color = "on_surface_variant", width = 40 }),
        C.barra("b" .. nombre, (pct or 0) / 100, 120, C.colorCarga(pct), 6),
        ui.label({ text = C.pct(pct), fontSize = C.fs(AP, 12), fontWeight = "bold", color = C.colorCarga(pct) }),
      })
    end
    kids[#kids + 1] = linea("CPU", s.cpu)
    kids[#kids + 1] = linea("GPU", s.gpu)
    kids[#kids + 1] = linea("RAM", s.ram and s.ram.pct)
    if s.hayNvidia then kids[#kids + 1] = ui.label({ text = s.nvidiaActiva and "NVIDIA activa" or "NVIDIA dormida", fontSize = C.fs(AP, 10), color = "on_surface_variant" }) end
  end
  return tarjeta("sis", C.tono(AP, "secondary"), kids, abrir("panel-sistema"))
end

-- ── música (solo si suena algo) ──
local function musica()
  local m = C.estado("musica")
  if type(m) ~= "table" or not m.hay then return nil end
  local function orden(a)
    noctalia.runAsync("noctalia msg media " .. a)
    noctalia.state.set("orden", { accion = "musica", t = noctalia.nowMs() })
  end
  local arte = (m.arte ~= "" and noctalia.fileExists(m.arte)) and ui.image({ key = "arte", path = m.arte, width = 56, height = 56, radius = 12, fit = "cover" })
    or sello(nil, 56, C.tono(AP, "primary"), "music")
  return ui.row({ key = "mus", gap = C.hueco(AP, 14), align = "center", padding = C.hueco(AP, 14), radius = 18, fill = (C.tono(AP, "primary") .. "/0.12"), border = (C.tono(AP, "primary") .. "/0.35"), borderWidth = 1 }, {
    arte,
    ui.column({ gap = C.hueco(AP, 2), align = "start", flexGrow = 1 }, {
      ui.label({ text = C.cortar(m.titulo, 300, 14), fontSize = C.fs(AP, 14), fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = C.cortar(m.artista, 300, 12), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
    }),
    ui.button({ glyph = "player-skip-back", variant = "ghost", controlSize = "sm", onClick = function() orden("previous") end }),
    ui.button({ glyph = m.sonando and "player-pause" or "player-play", variant = "primary", controlSize = "sm", onClick = function() orden("toggle") end }),
    ui.button({ glyph = "player-skip-forward", variant = "ghost", controlSize = "sm", onClick = function() orden("next") end }),
  })
end

render = function()
  AP = C.ap()
  local t = os.date("*t")
  local kids = { cabecera(t), ui.row({ key = "medio", gap = C.hueco(AP, 12), align = "stretch" }, { calendario(t), sistema() }) }
  local m = musica()
  if m then kids[#kids + 1] = m end
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 12), align = "stretch", padding = C.hueco(AP, 4) }, kids))
end

function onKey(tecla, pulsada) if pulsada and tecla == "Escape" then panel.close() end end
function onOpen()
  pcall(function() panel.setWantsSecondTicks(true) end)
  render()
end
function update() render() end
noctalia.setUpdateInterval(1000)   -- una vez por segundo (la hora), como el panel del reloj
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)
