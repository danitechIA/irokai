--!nonstrict
-- 色界 Irokai Escritorio · utilidades compartidas por widgets y paneles

local M = {}

function M.cfg(k, def)
  local ok, v = pcall(noctalia.getConfig, k)
  if ok and v ~= nil then
    if type(def) == "number" then return tonumber(v) or def end
    return v
  end
  return def
end

function M.estado(k)
  local ok, v = pcall(noctalia.state.get, k)
  if ok then return v end
  return nil
end

function M.gb(x) x = x or 0; return string.format(x >= 100 and "%.0f GB" or "%.1f GB", x) end

function M.velocidad(b)
  b = b or 0
  if b >= 1048576 then return string.format("%.1f MB/s", b / 1048576) end
  if b >= 1024 then return string.format("%.0f KB/s", b / 1024) end
  return string.format("%.0f B/s", b)
end

function M.pct(x) return string.format("%d%%", math.floor((x or 0) + 0.5)) end

-- color según carga: normal → acento, alto → terciario, crítico → error
function M.colorCarga(p)
  p = p or 0
  if p >= 90 then return "error" end
  if p >= 70 then return "tertiary" end
  return "primary"
end

function M.colorTemp(t)
  if not t then return "on_surface_variant" end
  if t >= 90 then return "error" end
  if t >= 75 then return "tertiary" end
  return "on_surface_variant"
end

-- raíz del widget: Noctalia ya dibuja la tarjeta de fondo; aquí solo márgenes y doble clic
function M.raiz(props, alAbrir, clic)
  props.padding = props.padding or 16
  if clic then props.onClick = clic elseif alAbrir then props.onClick = M.dobleClic(alAbrir) end
  props.tipo = nil   -- (Noctalia no tiene clic derecho en los widgets: los ajustes salen con el botón ⚙ al desplegar)
  return props
end

-- color de las letras de cada widget (ajustes «texto» y «texto2»): auto = el de Noctalia; blanco/negro fijos; el resto, de la paleta.
-- a = transparencia opcional: solo con roles de la paleta (Noctalia no acepta «#hex/0.7»)
local function tinta(clave, auto, a)
  local v = M.cfg(clave, "auto")
  local c
  if v == "blanco" then return "#ffffff" elseif v == "negro" then return "#000000"
  elseif v == "acento" then c = M.cfg("acento", "primary")
  elseif v == "primary" or v == "secondary" or v == "tertiary" then c = v
  else c = auto end
  return a and (c .. "/" .. a) or c
end
function M.tinta(a) return tinta("texto", "on_surface", a) end
function M.tinta2(a) return tinta("texto2", "on_surface_variant", a) end

-- quita los nil de una lista de hijos: «{ a and x or nil, y }» deja un hueco y Noctalia rechaza todo el árbol
-- («ui tree node is not a table»: el widget se quedaba en blanco al quitar el kanji o la fecha)
function M.compacto(t)
  local m = 0
  for k in pairs(t) do if type(k) == "number" and k > m then m = k end end
  local o = {}
  for i = 1, m do if t[i] ~= nil then o[#o + 1] = t[i] end end
  return o
end

-- id de este widget en settings.toml (para abrir sus ajustes y no los de todos)
function M.idWidget()
  for _, f in ipairs({ function() return desktopWidget.instanceId end, function() return desktopWidget.instanceId() end,
      function() return desktopWidget.id end, function() return noctalia.instanceId end, function() return noctalia.instanceId() end }) do
    local ok, v = pcall(f)
    if ok and type(v) == "string" and v ~= "" then return v end
  end
  return "?"
end
-- botón ⚙ que sale al desplegar un widget (1 clic): abre sus ajustes en Super+M → Widgets
function M.botonAjustes(tipo)
  return ui.button({ key = "ajustes-w", text = "Ajustes", glyph = "settings", controlSize = "sm", variant = "ghost",
    onClick = function() M.abrirAjustes(tipo) end })
end
function M.abrirAjustes(tipo)
  noctalia.runAsync("noctalia msg panel-open irokai/escritorio:panel-centro widget:" .. M.idWidget():gsub("[^%w@._-]", "") .. ":" .. (tipo or "") .. " >/dev/null 2>&1")
end

-- doble clic (dos clics en menos de 450 ms) → abre el panel.
-- Se guarda un manejador por función: los widgets se redibujan cada segundo y no deben perder el primer clic.
local manejadores = {}
function M.dobleClic(fn)
  if manejadores[fn] then return manejadores[fn] end
  local ultimo = 0
  local h = function()
    local ahora = noctalia.nowMs()
    if ahora - ultimo < 450 then ultimo = 0; fn() else ultimo = ahora end
  end
  manejadores[fn] = h
  return h
end

-- Clic en el widget: 1.º lo despliega con más información; 2.º abre su panel (y lo repliega).
-- Si se deja desplegado, se repliega solo a los 25 s para no ocupar pantalla.
function M.desplegable(panel, render)
  local d = { abierto = false, desde = 0 }
  d.clic = function()
    if d.abierto then
      d.abierto = false
      noctalia.togglePanel(panel)
    else
      d.abierto = true
      d.desde = noctalia.nowMs()
    end
    render()
  end
  d.caducar = function()
    if d.abierto and noctalia.nowMs() - d.desde > 25000 then d.abierto = false end
  end
  return d
end

-- recorta un texto para que quepa en «ancho» píxeles (aprox. 0,55 em por carácter)
function M.cortar(t, ancho, fs)
  t = tostring(t or "")
  local max = math.floor(ancho / ((fs or 12) * 0.55))
  local chars, i = {}, 1
  while i <= #t do
    local b = string.byte(t, i)
    local n = (b >= 0xF0 and 4) or (b >= 0xE0 and 3) or (b >= 0xC0 and 2) or 1
    chars[#chars + 1] = string.sub(t, i, i + n - 1)
    i = i + n
  end
  if #chars <= max then return t end
  return table.concat(chars, "", 1, math.max(1, max - 1)) .. "…"
end

function M.mayus(t)
  t = string.upper(t)
  for a, b in pairs({ ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ" }) do t = t:gsub(a, b) end
  return t
end

-- texto en mayúsculas espaciadas (estilo minimal)
function M.espaciado(t)
  local chars, i = {}, 1
  t = M.mayus(t)
  while i <= #t do
    local b = string.byte(t, i)
    local n = (b >= 0xF0 and 4) or (b >= 0xE0 and 3) or (b >= 0xC0 and 2) or 1
    chars[#chars + 1] = string.sub(t, i, i + n - 1)
    i = i + n
  end
  return table.concat(chars, " ")
end

-- normaliza historial de red a 0..1 respecto a su máximo
function M.normalizar(t)
  local m = 1
  for _, v in ipairs(t or {}) do if v > m then m = v end end
  local out = {}
  for i, v in ipairs(t or {}) do out[i] = v / m end
  return out
end

-- ── tiempo: códigos WMO de Open-Meteo ──
local WMO = {
  [0] = { "Despejado", "sun", "moon" },
  [1] = { "Casi despejado", "sun", "moon" },
  [2] = { "Parcialmente nublado", "cloud-sun", "moon-stars" },
  [3] = { "Nublado", "cloud", "cloud" },
  [45] = { "Niebla", "mist", "mist" }, [48] = { "Niebla helada", "mist", "mist" },
  [51] = { "Llovizna débil", "cloud-drizzle", "cloud-drizzle" }, [53] = { "Llovizna", "cloud-drizzle", "cloud-drizzle" },
  [55] = { "Llovizna intensa", "cloud-drizzle", "cloud-drizzle" },
  [61] = { "Lluvia débil", "cloud-rain", "cloud-rain" }, [63] = { "Lluvia", "cloud-rain", "cloud-rain" },
  [65] = { "Lluvia fuerte", "cloud-rain", "cloud-rain" },
  [66] = { "Lluvia helada", "cloud-snow", "cloud-snow" }, [67] = { "Lluvia helada", "cloud-snow", "cloud-snow" },
  [71] = { "Nieve débil", "snowflake", "snowflake" }, [73] = { "Nieve", "snowflake", "snowflake" },
  [75] = { "Nieve fuerte", "snowflake", "snowflake" }, [77] = { "Granizo fino", "snowflake", "snowflake" },
  [80] = { "Chubascos", "cloud-rain", "cloud-rain" }, [81] = { "Chubascos", "cloud-rain", "cloud-rain" },
  [82] = { "Chubascos fuertes", "cloud-storm", "cloud-storm" },
  [85] = { "Chubascos de nieve", "cloud-snow", "cloud-snow" }, [86] = { "Chubascos de nieve", "cloud-snow", "cloud-snow" },
  [95] = { "Tormenta", "cloud-storm", "cloud-storm" }, [96] = { "Tormenta con granizo", "cloud-storm", "cloud-storm" },
  [99] = { "Tormenta con granizo", "cloud-storm", "cloud-storm" },
}

function M.clima(codigo, esDia)
  local w = WMO[tonumber(codigo) or 0] or WMO[3]
  return w[1], (esDia == false) and w[3] or w[2]
end

M.DIAS = { "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado" }
M.DIAS_CORTO = { "Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb" }
M.KANJI = { "日", "月", "火", "水", "木", "金", "土" }   -- 日曜日, 月曜日…
M.MESES_CORTO = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" }
M.MESES = { "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre" }

-- "2026-10-15" → índice de día de la semana (1 = domingo)
function M.diaSemana(iso)
  local y, m, d = iso:match("(%d+)-(%d+)-(%d+)")
  local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  return tonumber(os.date("%w", t)) + 1
end

-- barra de progreso propia (ui.progress no siempre se dibuja en widgets de escritorio)
function M.barra(clave, pct, ancho, color, alto)
  alto = alto or 5
  pct = math.clamp(pct or 0, 0, 1)
  local lleno = math.max(alto, math.floor(ancho * pct))
  return ui.row({ key = clave, width = ancho, height = alto, fill = "on_surface/0.10", radius = alto }, {
    ui.box({ width = lleno, height = alto, radius = alto, fill = color or "primary" }),
  })
end

function M.uptime()
  local s = noctalia.readFile("/proc/uptime") or "0"
  local seg = math.floor(tonumber(s:match("^[%d.]+")) or 0)
  local d, h, m = math.floor(seg / 86400), math.floor(seg / 3600) % 24, math.floor(seg / 60) % 60
  if d > 0 then return string.format("%dd %dh", d, h) end
  return string.format("%dh %02dm", h, m)
end

function M.temp(v, unidad)
  if v == nil then return "–" end
  return string.format("%d%s", math.floor(v + 0.5), unidad or "°")
end

-- ── Aspecto de los paneles (Centro → Apariencia → «Paneles de Irokai»): ~/.config/irokai/apariencia.conf ──
-- Se lee al dibujar (un archivo de pocas líneas, sin procesos). Por defecto, el aspecto de siempre.
local AP_DEFECTO = { TARJETAS = "relleno", DENSIDAD = "normal", TEXTO = "normal", COLOR = "variado", KANJI = "true" }
local apRuta = (noctalia.getenv("HOME") or "") .. "/.config/irokai/apariencia.conf"
function M.ap()
  local d = table.clone(AP_DEFECTO)
  local t = noctalia.readFile(apRuta)
  if t then
    for k, v in string.gmatch(t, "([%u_]+)=(%S+)") do if d[k] ~= nil then d[k] = v end end
  end
  return d
end
local ESCALA_TEXTO = { pequeno = 0.9, normal = 1.0, grande = 1.15 }
local ESCALA_HUECO = { compacta = 0.7, normal = 1.0, amplia = 1.3 }
function M.fs(ap, n) return math.floor(n * (ESCALA_TEXTO[ap.TEXTO] or 1) + 0.5) end      -- tamaño de letra
function M.hueco(ap, n) return math.floor(n * (ESCALA_HUECO[ap.DENSIDAD] or 1) + 0.5) end  -- márgenes y separaciones
function M.tono(ap, t) return ap.COLOR ~= "variado" and ap.COLOR or t end                  -- un solo color o los tres
-- relleno y borde de una tarjeta según el estilo elegido (activo = seleccionada, h = ratón encima)
function M.tarjeta(ap, t, activo, h)
  if ap.TARJETAS == "plano" then
    return activo and (t .. "/0.25") or (h and (t .. "/0.14") or "surface_container/0.30"), activo and (t .. "/0.6") or "surface_container/0.0"
  elseif ap.TARJETAS == "borde" then
    return activo and (t .. "/0.18") or (h and (t .. "/0.10") or "surface/0.0"), (activo or h) and (t .. "/0.9") or (t .. "/0.45")
  end
  return activo and (t .. "/0.30") or (h and (t .. "/0.20") or "surface_container/0.55"), (activo or h) and (t .. "/0.85") or (t .. "/0.22")
end

-- bloque neutro de los paneles (calendario, discos, previsión…): relleno y borde según el estilo de tarjetas
function M.bloqueFondo(ap)
  return ap.TARJETAS == "borde" and "surface/0.0" or (ap.TARJETAS == "plano" and "surface_container/0.25" or "surface_container/0.5")
end
function M.bloqueBorde(ap) return ap.TARJETAS == "borde" and "outline/0.45" or "outline/0.0" end

return M
