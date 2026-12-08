--!nonstrict
-- 色界 Irokai Escritorio · avisos ligeros de Irokai («irokai» → panel-open … "título|texto|icono").
-- Una notificación de Noctalia se vuelve a enviar en cada fotograma mientras está en pantalla
-- (la integrada trabaja todo ese rato). Este panel se dibuja UNA vez.
local titulo, texto, icono = "", "", "info-circle"

local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local function render()
  AP = C.ap()
  panel.render(ui.row({ flexGrow = 1, gap = C.hueco(AP, 14), align = "center", padding = C.hueco(AP, 8), radius = 18, fill = (C.tono(AP, "primary") .. "/0.18"), border = (C.tono(AP, "primary") .. "/0.5"), borderWidth = 1 }, {
    ui.row({ width = 46, height = 46, radius = 14, align = "center", justify = "center", fill = C.tono(AP, "primary") }, {   -- sello del color del fondo
      ui.glyph({ name = icono, size = 24, color = ("on_" .. C.tono(AP, "primary")) }) }),
    ui.column({ gap = C.hueco(AP, 2), align = "start", flexGrow = 1 }, {
      ui.label({ text = titulo, fontSize = C.fs(AP, 15), fontWeight = "bold", color = "on_surface" }),
      texto ~= "" and ui.label({ text = texto, fontSize = C.fs(AP, 12), color = "on_surface_variant", maxLines = 1 }) or ui.box({}),
    }),
  }))
end

function onOpen(contexto)
  local t, x, i = tostring(contexto or ""):match("^([^|]*)|?([^|]*)|?([^|]*)$")
  titulo, texto = t or "", x or ""
  icono = (i and i ~= "") and i or "info-circle"
  render()
end
-- lo cierra «irokai» (noctalia msg panel-close) a los 1,2 s
