--!nonstrict
-- 色界 Irokai Escritorio · panel «Reloj»: calendario del mes, temporizador y cronómetro
local C = require("./comun.luau")
local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
local TEMP_PID = (noctalia.getenv("HOME") or "") .. "/.cache/irokai/.temporizador-pid"   -- el aviso de fondo, para poder pararlo
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render   -- se define abajo; los botones la usan antes

local mesOff = 0                 -- meses desplazados desde el actual
local crono = { corriendo = false, inicio = 0, acumulado = 0 }

local function primerDia(y, m) return tonumber(os.date("%w", os.time({ year = y, month = m, day = 1, hour = 12 }))) end
local function diasMes(y, m) return tonumber(os.date("%d", os.time({ year = y, month = m + 1, day = 0, hour = 12 }))) end

local function calendario()
  local hoy = os.date("*t")
  local y, m = hoy.year, hoy.month + mesOff
  while m > 12 do m = m - 12; y = y + 1 end
  while m < 1 do m = m + 12; y = y - 1 end
  local filas = {
    ui.row({ key = "nav", gap = C.hueco(AP, 6), align = "center" }, {
      ui.button({ glyph = "chevron-left", variant = "ghost", controlSize = "sm", onClick = function() mesOff = mesOff - 1 ; render() end }),
      ui.label({ text = string.format("%s %d", C.MESES[m]:gsub("^%l", string.upper), y), fontSize = C.fs(AP, 15), fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
      mesOff ~= 0 and ui.button({ text = "Hoy", variant = "ghost", controlSize = "sm", onClick = function() mesOff = 0 ; render() end }) or ui.spacer({}),   -- nil dejaba un hueco en la lista («ui tree node is not a table»)
      ui.button({ glyph = "chevron-right", variant = "ghost", controlSize = "sm", onClick = function() mesOff = mesOff + 1 ; render() end }),
    }),
  }
  local cab = {}
  for _, d in ipairs({ "L", "M", "X", "J", "V", "S", "D" }) do
    cab[#cab + 1] = ui.button({ text = d, width = 44, height = 22, variant = "ghost", controlSize = "sm", enabled = false })
  end
  filas[#filas + 1] = ui.row({ key = "cab", gap = C.hueco(AP, 4) }, cab)
  local hueco = (primerDia(y, m) + 6) % 7    -- lunes primero
  local total = diasMes(y, m)
  local dia, semana = 1, 0
  while dia <= total do
    local celdas = {}
    for col = 0, 6 do
      if (semana == 0 and col < hueco) or dia > total then
        celdas[#celdas + 1] = ui.button({ text = " ", width = 44, height = 30, variant = "ghost", controlSize = "sm", enabled = false })
      else
        local esHoy = mesOff == 0 and dia == hoy.day
        celdas[#celdas + 1] = ui.button({ key = "d" .. dia, text = tostring(dia), width = 44, height = 30, controlSize = "sm",
          variant = esHoy and "primary" or "ghost" })
        dia = dia + 1
      end
    end
    filas[#filas + 1] = ui.row({ key = "s" .. semana, gap = C.hueco(AP, 4) }, celdas)
    semana = semana + 1
  end
  return ui.column({ key = "cal", gap = C.hueco(AP, 4), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, filas)
end

local function temporizador()
  local t = C.estado("temporizador")
  local activo = type(t) == "table" and t.fin and t.fin > noctalia.nowMs()
  local kids = {
    ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
      ui.glyph({ name = "hourglass", size = 18, color = C.tono(AP, "tertiary") }),
      ui.label({ text = "Temporizador", fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
    }),
  }
  if activo then
    local r = math.floor((t.fin - noctalia.nowMs()) / 1000)
    kids[#kids + 1] = ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
      ui.label({ text = string.format("%d:%02d", math.floor(r / 60), r % 60), fontSize = C.fs(AP, 30), fontWeight = "bold", color = C.tono(AP, "tertiary"), flexGrow = 1 }),
      ui.button({ text = "Cancelar", variant = "ghost", controlSize = "sm", onClick = function()   -- para también el aviso de fondo (antes salía igual aunque cancelaras)
        noctalia.runAsync("p=$(cat " .. shq(TEMP_PID) .. " 2>/dev/null) && pkill -P \"$p\"; kill \"$p\" 2>/dev/null; rm -f " .. shq(TEMP_PID))
        noctalia.state.set("temporizador", {}); render() end }),
    })
    kids[#kids + 1] = C.barra("tb", 1 - r / (t.total or 1), 370, C.tono(AP, "tertiary"), 6)
  else
    local botones = {}
    for _, mins in ipairs({ 1, 5, 10, 15, 25, 30, 45, 60 }) do
      botones[#botones + 1] = ui.button({ text = mins == 60 and "1 h" or (mins .. " min"), controlSize = "sm", variant = "outline",
        onClick = function()
          noctalia.state.set("temporizador", { fin = noctalia.nowMs() + mins * 60000, total = mins * 60 })
          render()
          -- aviso al terminar, de verdad independiente del panel: aparte (setsid; si no, Noctalia lo mataba al cerrar el
          -- panel y el aviso no llegaba nunca) y con su número de proceso guardado para que «Cancelar» lo pare
          noctalia.runAsync("setsid -f sh -c " .. shq(string.format("echo $$ > %s; sleep %d && notify-send -a Irokai -u critical -i alarm '⏰ Temporizador' '¡Han pasado %d min!' && (pw-play /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || true); rm -f %s", TEMP_PID, mins * 60, mins, TEMP_PID)) .. " >/dev/null 2>&1")
        end })
    end
    local a, b = {}, {}
    for i, x in ipairs(botones) do if i <= 4 then a[#a + 1] = x else b[#b + 1] = x end end
    kids[#kids + 1] = ui.row({ gap = C.hueco(AP, 6) }, a)
    kids[#kids + 1] = ui.row({ gap = C.hueco(AP, 6) }, b)
  end
  return ui.column({ key = "tmp", gap = C.hueco(AP, 8), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, kids)
end

local function cronometro()
  local ms = crono.acumulado + (crono.corriendo and (noctalia.nowMs() - crono.inicio) or 0)
  local s = math.floor(ms / 1000)
  return ui.column({ key = "crono", gap = C.hueco(AP, 8), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, {
    ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
      ui.glyph({ name = "stopwatch", size = 18, color = C.tono(AP, "secondary") }),
      ui.label({ text = "Cronómetro", fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
      ui.label({ text = string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60), fontSize = C.fs(AP, 22), fontWeight = "bold", color = C.tono(AP, "secondary") }),
    }),
    ui.row({ gap = C.hueco(AP, 6) }, {
      ui.button({ text = crono.corriendo and "Pausa" or "Iniciar", glyph = crono.corriendo and "player-pause" or "player-play",
        controlSize = "sm", variant = "primary", onClick = function()
          if crono.corriendo then crono.acumulado = crono.acumulado + noctalia.nowMs() - crono.inicio; crono.corriendo = false
          else crono.inicio = noctalia.nowMs(); crono.corriendo = true end
          render()
        end }),
      ui.button({ text = "Reiniciar", glyph = "refresh", controlSize = "sm", variant = "ghost",
        onClick = function() crono = { corriendo = false, inicio = 0, acumulado = 0 }; render() end }),
    }),
  })
end

render = function()
  AP = C.ap()
  local ahora = os.time()
  local wd = tonumber(os.date("%w", ahora)) + 1
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 12), align = "stretch", padding = C.hueco(AP, 4) }, {
    -- cabecera: kanji del día de la semana (日月火水木金土) en el color del fondo + hora grande
    ui.row({ key = "cab", gap = C.hueco(AP, 14), align = "center", padding = C.hueco(AP, 14), radius = 20, fill = (C.tono(AP, "primary") .. "/0.20"), border = (C.tono(AP, "primary") .. "/0.5"), borderWidth = 1 }, {
      ui.row({ width = 64, height = 64, radius = 18, align = "center", justify = "center", fill = C.tono(AP, "primary") }, {
        ui.label({ text = ({ "日", "月", "火", "水", "木", "金", "土" })[wd], fontSize = C.fs(AP, 34), fontWeight = "bold", color = ("on_" .. C.tono(AP, "primary")) }),
      }),
      ui.column({ gap = C.hueco(AP, 2), align = "start", flexGrow = 1 }, {
        ui.row({ gap = C.hueco(AP, 4), align = "end" }, {
          ui.label({ text = os.date("%H:%M", ahora), fontSize = C.fs(AP, 36), fontWeight = "bold", color = "on_surface" }),
          ui.label({ text = os.date(":%S", ahora), fontSize = C.fs(AP, 18), fontWeight = "bold", color = C.tono(AP, "primary") }),
        }),
        ui.label({ text = string.format("%s, %d de %s de %s", C.DIAS[wd], tonumber(os.date("%d", ahora)), C.MESES[tonumber(os.date("%m", ahora))], os.date("%Y", ahora)), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = function() panel.close() end }),
    }),
    calendario(),
    temporizador(),
    cronometro(),
  }))
end

function onOpen()
  mesOff = 0
  pcall(function() panel.setWantsSecondTicks(true) end)
  render()
end
function update() render() end
noctalia.setUpdateInterval(1000)
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
