--!nonstrict
-- 色界 Irokai Escritorio · widget «Tiempo» (datos del servicio del tiempo de Noctalia). Ajuste «diseno»:
--   moderno (por defecto): 23° grande · icono · ciudad, máx/mín · los próximos días siempre a la vista
--   clasico:  ☀ 23°  Barcelona · Casi despejado
--   1 clic:    + sensación, humedad, viento, próximos días y botón «Sincronizar»
--   2.º clic:  panel con previsión por horas y 7 días
local C = require("./comun.luau")
local PANEL = "irokai/escritorio:panel-tiempo"
local render
local D = C.desplegable(PANEL, function() render() end)

local function sincronizar() noctalia.state.set("orden", { accion = "clima", t = noctalia.nowMs() }) end

local function dato(glyph, texto)
  return ui.row({ gap = 4, align = "center" }, {
    ui.glyph({ name = glyph, size = 13, color = C.tinta2() }),
    ui.label({ text = texto, fontSize = 11, color = C.tinta2() }),
  })
end

render = function()
  D.caducar()
  local w = C.estado("clima")
  local kids = {}
  local diseno, acc = C.cfg("diseno", "moderno"), C.cfg("acento", "primary")

  if type(w) ~= "table" then
    kids[1] = ui.label({ text = "Cargando el tiempo…", fontSize = 12, color = C.tinta2() })
  elseif w.error then
    kids[1] = ui.label({ text = w.error, fontSize = 12, color = "error" })
    kids[2] = ui.button({ text = "Sincronizar", glyph = "refresh", controlSize = "sm", variant = "ghost", onClick = sincronizar })
  else
    local desc, icono = C.clima(w.codigo, w.dia)
    local hoy = (w.dias or {})[1] or {}
    if diseno == "moderno" then
      kids[#kids + 1] = ui.row({ key = "actualM", gap = 14, align = "center" }, {
        ui.label({ text = C.temp(w.temp, "°"), fontSize = 52, fontWeight = "bold", color = C.tinta() }),
        ui.column({ gap = 2, align = "start" }, {
          ui.glyph({ name = icono, size = 30, color = acc }),
          ui.label({ text = desc, fontSize = 12, fontWeight = "bold", color = C.tinta() }),
        }),
      })
      kids[#kids + 1] = ui.row({ key = "lugar", gap = 8, align = "center" }, {
        ui.glyph({ name = "map-pin", size = 12, color = acc }),
        ui.label({ text = C.mayus(w.ciudad or ""), fontSize = 11, fontWeight = "bold", color = acc }),
        ui.label({ text = string.format("↑ %s  ↓ %s", C.temp(hoy.max, "°"), C.temp(hoy.min, "°")), fontSize = 11, color = C.tinta2() }),
      })
      local cols = {}
      for i = 2, math.min(#(w.dias or {}), 1 + math.min(C.cfg("dias", 4), D.abierto and 7 or 4)) do
        local d = w.dias[i]
        local _, ic = C.clima(d.codigo, true)
        cols[#cols + 1] = ui.column({ key = "m" .. i, gap = 3, align = "center", width = 50, padding = 6, radius = 12, fill = acc .. "/0.10" }, {
          ui.label({ text = C.DIAS_CORTO[C.diaSemana(d.fecha)], fontSize = 10, fontWeight = "bold", color = C.tinta2() }),
          ui.glyph({ name = ic, size = 18, color = acc }),
          ui.label({ text = C.temp(d.max, "°"), fontSize = 12, fontWeight = "bold", color = C.tinta() }),
        })
      end
      if #cols > 0 then kids[#kids + 1] = ui.row({ key = "diasM", gap = 6 }, cols) end
    else
    kids[#kids + 1] = ui.row({ key = "actual", gap = 12, align = "center" }, {
      ui.row({ width = 46, height = 46, radius = 14, align = "center", justify = "center", fill = acc }, {   -- icono en sello del color del fondo
        ui.glyph({ name = icono, size = 28, color = "on_" .. acc }) }),
      ui.label({ text = C.temp(w.temp, "°"), fontSize = 34, fontWeight = "bold", color = C.tinta() }),
      ui.column({ gap = 0, align = "start" }, {
        ui.label({ text = C.mayus(w.ciudad), fontSize = 11, fontWeight = "bold", color = acc }),
        ui.label({ text = desc, fontSize = 12, color = C.tinta2() }),
      }),
    })
    end

    if D.abierto then
      kids[#kids + 1] = ui.separator({ key = "sep" })
      kids[#kids + 1] = ui.row({ key = "det", gap = 12, align = "center" }, {
        dato("temperature", "Sensación " .. C.temp(w.sensacion, "°")),
        dato("droplet", string.format("%d%%", w.humedad or 0)),
        dato("wind", string.format("%d km/h", math.floor((w.viento or 0) + 0.5))),
      })
      local cols = {}
      for i = 2, diseno == "moderno" and 0 or math.min(#(w.dias or {}), 1 + C.cfg("dias", 4)) do   -- el moderno ya los enseña
        local d = w.dias[i]
        local _, ic = C.clima(d.codigo, true)
        cols[#cols + 1] = ui.column({ key = "d" .. i, gap = 3, align = "center", width = 62 }, {
          ui.label({ text = C.DIAS_CORTO[C.diaSemana(d.fecha)], fontSize = 11, color = C.tinta2() }),
          ui.glyph({ name = ic, size = 20, color = acc }),
          ui.label({ text = C.temp(d.max, "°"), fontSize = 12, fontWeight = "bold", color = C.tinta() }),
          ui.label({ text = C.temp(d.min, "°"), fontSize = 11, color = C.tinta2() }),
        })
      end
      if #cols > 0 then kids[#kids + 1] = ui.row({ key = "dias", gap = 4 }, cols) end
      kids[#kids + 1] = ui.row({ key = "sinc", gap = 8, align = "center" }, {
        ui.label({ text = C.estado("clima_sincronizando") and "Sincronizando…" or ("Sincronizado " .. (w.actualizado or "–")), fontSize = 10, color = C.tinta2() }),
        ui.box({ flexGrow = 1 }),
        ui.button({ text = "Sincronizar", glyph = "refresh", controlSize = "sm", variant = "ghost", onClick = sincronizar }),
      })
      kids[#kids + 1] = ui.label({ key = "pista", text = "clic otra vez → previsión completa", fontSize = 10, color = C.tinta2("0.7") })
    end
  end

  if D.abierto then kids[#kids + 1] = C.botonAjustes("tiempo") end   -- ⚙ → Super+M → Widgets
  desktopWidget.render(ui.column(C.raiz({ tipo = "tiempo", key = "raiz", gap = 8, align = "stretch", padding = 16 }, nil, D.clic), kids))
end

pcall(function() noctalia.state.watch("clima", function() render() end) end)
function update() render() end
pcall(function() noctalia.state.watch("tema", function() render() end) end)   -- colores nuevos al cambiar de fondo
render()
