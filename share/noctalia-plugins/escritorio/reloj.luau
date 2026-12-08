--!nonstrict
-- 色界 Irokai Escritorio · widget «Reloj». Ajuste «diseno»:
--   moderno (por defecto): fecha arriba · hora grande con los minutos en color · línea del día · kanji + tiempo
--   clasico:   J U E V E S  ·  16:29  ·  15 oct          minimal: solo la hora y la fecha, sin adornos
--   dia:       V I E R N E S (letra Michroma, grande) · 06 FEB 2026 · - 13:13 -   (sin caja; kanji opcional)
--   1 clic:     + segundos, fecha completa, semana, progreso del día, otra zona horaria
--   2.º clic:   panel con calendario, temporizador y cronómetro
local C = require("./comun.luau")
local PANEL = "irokai/escritorio:panel-reloj"
local render
local D = C.desplegable(PANEL, function() render() end)

-- hora de otra ciudad (ajuste «zona_extra»: desfase en horas respecto a UTC, p. ej. 9 = Tokio)
local function horaExtra(desfase)
  -- os.time() ya es UTC; «!» formatea en UTC (antes se mezclaba con la hora local y salían 2 h de más)
  return os.date("!%H:%M", os.time() + math.floor(desfase * 3600))
end

render = function()
  D.caducar()
  local tam = C.cfg("tamano", 64)
  local h12 = C.cfg("formato_12h", false)
  local t = os.date("*t")
  local hora = os.date(h12 and "%I:%M" or "%H:%M")
  if h12 then hora = hora:gsub("^0", "") end

  local diseno, acc = C.cfg("diseno", "moderno"), C.cfg("acento", "primary")
  local kids
  if diseno == "moderno" then
    local hh, mm = hora:match("^(%d+):(%d+)$")
    local w = C.estado("clima")
    local ancho = math.floor(tam * 2.75)
    kids = {
      ui.label({ key = "fechaM", text = C.mayus(C.DIAS[t.wday] .. " " .. t.day .. " " .. C.MESES_CORTO[t.month]), fontSize = 11, fontWeight = "bold", color = acc }),
      ui.row({ key = "fh", gap = 0, align = "end" }, C.compacto({
        ui.label({ key = "hh", text = hh or hora, fontSize = math.floor(tam * 1.15), fontWeight = "bold", color = C.tinta() }),
        ui.label({ key = "dp", text = ":", fontSize = math.floor(tam * 1.15), fontWeight = "bold", color = acc .. "/0.7" }),
        ui.label({ key = "mm", text = mm or "", fontSize = math.floor(tam * 1.15), fontWeight = "bold", color = acc }),
        (D.abierto and C.cfg("segundos", true)) and ui.label({ key = "seg", text = string.format(" %02d", t.sec), fontSize = math.floor(tam * 0.3), color = C.tinta2() }) or nil,
        h12 and ui.label({ key = "ampm", text = " " .. os.date("%p"), fontSize = math.floor(tam * 0.22), color = C.tinta2() }) or nil,
      })),
      C.barra("dia", (t.hour * 3600 + t.min * 60) / 86400, ancho, acc, 3),   -- cuánto queda del día
      ui.row({ key = "pie", gap = 8, align = "center" }, {
        ui.row({ width = 22, height = 22, radius = 11, align = "center", justify = "center", fill = acc .. "/0.22" }, {
          ui.label({ text = C.KANJI[t.wday], fontSize = 12, fontWeight = "bold", color = acc }) }),
        ui.label({ text = (type(w) == "table" and w.temp and not w.error) and string.format("%s · %s", w.ciudad or "", C.temp(w.temp, "°"))
          or string.format("Semana %d", math.floor((t.yday - ((t.wday + 5) % 7 + 1) + 10) / 7)), fontSize = 12, color = C.tinta2() }),
      }),
    }
  elseif diseno == "dia" then
    -- «Día»: el día en letras grandes y espaciadas (letra Irokai Display, propia y OFL; hay más para elegir), la fecha y la hora debajo; sin caja.
    -- Inspirado en los relojes de Conky/KDE con la letra Anurati (esa no es libre: no se puede incluir)
    local IDIOMA_EN = C.cfg("idioma_dia", "es") == "en"
    local DIAS_EN = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
    local MESES_EN = { "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec" }
    local nombre = (IDIOMA_EN and DIAS_EN or C.DIAS)[t.wday]
    -- colores: «Color de las letras» y «del texto pequeño» (el antiguo «tinta_dia = acento» sigue valiendo)
    local viejo = C.cfg("tinta_dia", "blanco") == "acento" and C.cfg("texto", "auto") == "auto"
    local col = viejo and acc or C.tinta()
    local sub = viejo and acc or (C.cfg("texto2", "auto") == "auto" and C.tinta() or C.tinta2())
    local peso = C.cfg("peso_dia", "fino") == "negrita" and "bold" or "normal"
    local function espaciar(x, n) return (C.mayus(x):gsub("([^\128-\191][\128-\191]*)", "%1" .. string.rep(" ", n))):gsub("%s+$", "") end
    local fecha = string.format("%02d %s %d", t.day, C.mayus((IDIOMA_EN and MESES_EN or C.MESES_CORTO)[t.month]), t.year)
    kids = {
      ui.row({ key = "nom", gap = math.floor(tam * 0.25), align = "center", justify = "center" }, C.compacto({
        C.cfg("kanji_dia", false) and ui.label({ key = "kj", text = C.KANJI[t.wday], fontSize = math.floor(tam * 0.7), fontWeight = "bold", color = acc }) or nil,
        ui.label({ key = "dia", text = espaciar(nombre, 1), fontFamily = C.cfg("letra_dia", "Irokai Display"), fontSize = tam, fontWeight = "normal", color = col }),
      })),
      C.cfg("fecha_dia", true) and ui.label({ key = "fecha", text = espaciar(fecha, 1), fontSize = math.max(14, math.floor(tam * 0.28)), fontWeight = peso, color = sub }) or nil,
      C.cfg("hora_dia", true) and ui.label({ key = "hora", text = "-  " .. espaciar(hora .. (h12 and (" " .. os.date("%p")) or ""), 1) .. "  -", fontSize = math.max(14, math.floor(tam * 0.28)), fontWeight = peso, color = sub }) or nil,
    }
    -- sombra suave detrás (para fondos claros); apagada de serie. La tarjeta de Noctalia es el ajuste «Fondo»
    local sombra = C.cfg("sombra_dia", false)
    local caja = ui.column({ key = "caja", gap = math.floor(tam * 0.18), align = "center", padding = sombra and math.floor(tam * 0.3) or 0,
      radius = math.floor(tam * 0.5), fill = sombra and "surface/0.5" or nil }, C.compacto(kids))
    desktopWidget.render(ui.column(C.raiz({ tipo = "reloj", key = "raiz", align = "center", padding = 6 }, nil, D.clic), C.compacto({ caja, D.abierto and C.botonAjustes("reloj") or nil })))
    return
  elseif diseno == "minimal" then
    kids = {
      ui.label({ key = "hora", text = hora, fontSize = tam, fontWeight = "bold", color = C.tinta() }),
      ui.label({ key = "fecha", text = string.format("%s, %d de %s", C.DIAS[t.wday], t.day, C.MESES[t.month]), fontSize = 13, color = C.tinta2() }),
    }
  else kids = {
    ui.row({ key = "dia", gap = 8, align = "center" }, {   -- kanji del día en un sello del color del fondo (como el panel)
      ui.row({ width = 22, height = 22, radius = 7, align = "center", justify = "center", fill = acc }, {
        ui.label({ text = C.KANJI[t.wday], fontSize = 13, fontWeight = "bold", color = "on_" .. acc }) }),
      ui.label({ text = C.espaciado(C.DIAS[t.wday]), fontSize = 11, fontWeight = "bold", color = acc }),
    }),
    ui.row({ key = "fh", gap = 6, align = "end" }, C.compacto({
      ui.label({ key = "hora", text = hora, fontSize = tam, fontWeight = "bold", color = C.tinta() }),
      (D.abierto and C.cfg("segundos", true)) and ui.label({ key = "seg", text = string.format("%02d", t.sec), fontSize = math.floor(tam * 0.3), color = acc }) or nil,
      h12 and ui.label({ key = "ampm", text = os.date("%p"), fontSize = math.floor(tam * 0.22), color = C.tinta2() }) or nil,
    })),
    ui.label({ key = "fecha", text = string.format("%d %s %d", t.day, C.MESES_CORTO[t.month], t.year), fontSize = 13, color = C.tinta2() }),
  } end

  -- temporizador en marcha: siempre visible
  local tmp = C.estado("temporizador")
  if type(tmp) == "table" and tmp.fin then
    local r = math.floor((tmp.fin - noctalia.nowMs()) / 1000)
    if r > 0 then
      kids[#kids + 1] = ui.row({ key = "tmp", gap = 6, align = "center" }, {
        ui.glyph({ name = "hourglass-high", size = 13, color = "tertiary" }),
        ui.label({ text = string.format("%d:%02d", math.floor(r / 60), r % 60), fontSize = 12, fontWeight = "bold", color = "tertiary" }),
      })
    end
  end

  if D.abierto then
    local semana = math.floor((t.yday - ((t.wday + 5) % 7 + 1) + 10) / 7)
    local ancho = math.floor(tam * 2.9)
    kids[#kids + 1] = ui.separator({ key = "sep" })
    kids[#kids + 1] = ui.label({ key = "larga", text = string.format("%s, %d de %s · semana %d", C.DIAS[t.wday], t.day, C.MESES[t.month], semana), fontSize = 12, color = C.tinta() })
    kids[#kids + 1] = ui.row({ key = "pd", gap = 8, align = "center" }, {
      C.barra("diab", (t.hour * 3600 + t.min * 60 + t.sec) / 86400, ancho - 48, acc, 4),
      ui.label({ text = string.format("%d%%", math.floor((t.hour * 60 + t.min) / 14.4)), fontSize = 10, color = C.tinta2() }),
    })
    local extra = C.cfg("ciudad_extra", "")
    if extra ~= "" then   -- otra ciudad elegida por el usuario: su hora
      kids[#kids + 1] = ui.row({ key = "zx", gap = 6, align = "center" }, {
        ui.glyph({ name = "world", size = 13, color = C.tinta2() }),
        ui.label({ text = extra .. "  " .. horaExtra(C.cfg("zona_extra", 9)), fontSize = 12, color = C.tinta2() }),
      })
    else                  -- por defecto: la ciudad en la que está el sistema (la del tiempo)
      local w = C.estado("clima")
      local ciudad = type(w) == "table" and w.ciudad or nil
      if ciudad and ciudad ~= "" then
        kids[#kids + 1] = ui.row({ key = "zx", gap = 6, align = "center" }, {
          ui.glyph({ name = "map-pin", size = 13, color = C.tinta2() }),
          ui.label({ text = ciudad, fontSize = 12, color = C.tinta2() }),
        })
      end
    end
    kids[#kids + 1] = ui.label({ key = "pista", text = "clic otra vez → calendario y temporizador", fontSize = 10, color = C.tinta2("0.7") })
  end

  if D.abierto then kids[#kids + 1] = C.botonAjustes("reloj") end   -- ⚙ → Super+M → Widgets
  desktopWidget.render(ui.column(C.raiz({ tipo = "reloj", key = "raiz", gap = diseno == "moderno" and 6 or 3, align = "start", padding = diseno == "moderno" and 20 or 18 }, nil, D.clic), kids))
end

pcall(function() noctalia.state.watch("temporizador", function() render() end) end)
local ultimoMin = -1
function update()
  local tmp = C.estado("temporizador")
  local corre = type(tmp) == "table" and tmp.fin and tmp.fin > noctalia.nowMs()
  pcall(function() desktopWidget.setWantsSecondTicks(D.abierto or corre or false) end)
  -- plegado y sin temporizador: solo se redibuja cuando cambia el minuto
  local m = os.date("*t").min
  if D.abierto or corre or m ~= ultimoMin then ultimoMin = m; render() end
end
pcall(function() noctalia.state.watch("tema", function() render() end) end)   -- colores nuevos al cambiar de fondo
render()
pcall(function() noctalia.state.watch("clima", function() pcall(render) end) end)   -- ciudad del sistema
