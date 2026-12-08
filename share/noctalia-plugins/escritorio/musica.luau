--!nonstrict
-- 色界 Irokai Escritorio · widget «Música» (Spotify, navegador, mpv… vía MPRIS)
-- Mismo ancho que «Sistema» para que encajen en la pantalla. Ajuste «diseno»:
--   moderno (por defecto): carátula grande · título destacado · barra con tiempos · ⏮ (⏯) ⏭ centrados
--   clasico:  carátula · título · artista · barra fina · ⏮ ⏯ ⏭
--   1 clic:    + carátula grande, álbum, reproductor y tiempos
--   2.º clic:  panel del reproductor de Noctalia (letras si está el plugin de letras)
local C = require("./comun.luau")
local render
local PANEL_LETRAS = "tranzem/media-lyrics:panel"
local ANCHO = 250

-- las letras: el servicio enciende su plugin solo al pedirlas (gasta CPU mientras está activo) y luego se abre
local function abrirPanel()
  noctalia.state.set("letras", noctalia.nowMs())
  noctalia.runAsync("noctalia msg plugins list | grep -q 'tranzem/media-lyrics .*enabled' || sleep 0.8; "
    .. "noctalia msg panel-toggle " .. PANEL_LETRAS .. " >/dev/null 2>&1 || noctalia msg panel-toggle control-center media")
end
local D = C.desplegable("", function() render() end)
D.clic = function()   -- igual que C.desplegable, pero con un panel que puede no existir
  if D.abierto then D.abierto = false; abrirPanel() else D.abierto = true; D.desde = noctalia.nowMs() end
  render()
end

local function orden(a)
  noctalia.runAsync("noctalia msg media " .. a)
  noctalia.state.set("orden", { accion = "musica", t = noctalia.nowMs() })
end

local function mmss(s) s = math.max(0, math.floor(s or 0)); return string.format("%d:%02d", math.floor(s / 60), s % 60) end

render = function()
  D.caducar()
  local m = C.estado("musica")
  local kids = {}
  local diseno, acc = C.cfg("diseno", "moderno"), C.cfg("acento", "primary")
  if type(m) ~= "table" or not m.hay then
    kids[#kids + 1] = ui.row({ key = "nada", gap = 10, align = "center", width = ANCHO }, {
      ui.row({ width = 36, height = 36, radius = 12, align = "center", justify = "center", fill = acc .. "/0.28" }, {
        ui.glyph({ name = "music", size = 19, color = acc }) }),
      ui.column({ gap = 0, align = "start" }, {
        ui.label({ text = "M Ú S I C A", fontSize = 11, fontWeight = "bold", color = acc }),
        ui.label({ text = "Nada sonando", fontSize = 12, color = C.tinta2() }),
      }),
    })
  else
    -- posición interpolada entre muestras
    local pos = m.pos or 0
    if m.sonando and m.t then pos = pos + (noctalia.nowMs() - m.t) / 1000 end
    if m.dur and m.dur > 0 then pos = math.min(pos, m.dur) end
    local moderno = diseno == "moderno"
    local lado = D.abierto and 96 or (moderno and 68 or 46)
    local caratula = (m.arte ~= "" and noctalia.fileExists(m.arte))
      and ui.image({ key = "arte", path = m.arte, width = lado, height = lado, radius = moderno and 16 or 10, fit = "cover" })
      or ui.column({ key = "arteph", width = lado, height = lado, radius = moderno and 16 or 10, fill = acc .. "/0.28", align = "center", justify = "center" }, {
        ui.glyph({ name = "disc", size = math.floor(lado / 2), color = acc }) })
    local texto = ANCHO - lado - 12
    local ft = moderno and 15 or 13
    local info = {
      ui.row({ gap = 5, align = "center" }, {
        m.sonando and ui.glyph({ name = "wave-sine", size = 12, color = acc }) or ui.glyph({ name = "player-pause", size = 11, color = C.tinta2() }),
        ui.label({ text = C.mayus(m.app ~= "" and m.app or "Música"), fontSize = 10, fontWeight = "bold", color = acc }),
      }),
      ui.label({ text = C.cortar(m.titulo, texto, ft), fontSize = ft, fontWeight = "bold", color = C.tinta() }),
      ui.label({ text = C.cortar(m.artista, texto, moderno and 12 or 11), fontSize = moderno and 12 or 11, color = C.tinta2() }),
    }
    if D.abierto and m.album ~= "" then
      info[#info + 1] = ui.label({ text = C.cortar(m.album, texto, 10), fontSize = 10, color = C.tinta2("0.8") })
    end
    kids[#kids + 1] = ui.row({ key = "cab", gap = 12, align = "center", width = ANCHO }, {
      caratula, ui.column({ key = "info", gap = 1, align = "start" }, info),
    })
    local avance = (m.dur and m.dur > 0) and pos / m.dur or 0
    if moderno then
      kids[#kids + 1] = ui.column({ key = "progM", gap = 4, align = "start" }, {
        C.barra("prog", avance, ANCHO, acc, 5),
        ui.row({ gap = 0, align = "center", width = ANCHO }, {
          ui.label({ text = mmss(pos), fontSize = 10, color = C.tinta2() }),
          ui.box({ flexGrow = 1 }),
          ui.label({ text = "-" .. mmss((m.dur or 0) - pos), fontSize = 10, color = C.tinta2() }),
        }),
      })
      kids[#kids + 1] = ui.row({ key = "ctlM", gap = 18, align = "center", justify = "center", width = ANCHO }, {
        ui.button({ glyph = "player-skip-back", glyphSize = 16, variant = "ghost", controlSize = "sm", onClick = function() orden("previous") end }),
        ui.button({ glyph = m.sonando and "player-pause" or "player-play", glyphSize = 20, variant = "primary", controlSize = "md",
          onClick = function() orden("toggle") end }),
        ui.button({ glyph = "player-skip-forward", glyphSize = 16, variant = "ghost", controlSize = "sm", onClick = function() orden("next") end }),
      })
    else
    kids[#kids + 1] = C.barra("prog", avance, ANCHO, acc, 4)
    kids[#kids + 1] = ui.row({ key = "ctl", gap = 4, align = "center", width = ANCHO }, {
      ui.label({ text = mmss(pos), fontSize = 10, color = C.tinta2(), width = 34 }),
      ui.box({ flexGrow = 1 }),
      ui.button({ glyph = "player-skip-back", glyphSize = 14, variant = "ghost", controlSize = "sm", onClick = function() orden("previous") end }),
      ui.button({ glyph = m.sonando and "player-pause" or "player-play", glyphSize = 15, variant = "primary", controlSize = "sm",
        onClick = function() orden("toggle") end }),
      ui.button({ glyph = "player-skip-forward", glyphSize = 14, variant = "ghost", controlSize = "sm", onClick = function() orden("next") end }),
      ui.box({ flexGrow = 1 }),
      ui.label({ text = mmss(m.dur), fontSize = 10, color = C.tinta2(), width = 34 }),
    })
    end
    if D.abierto then
      kids[#kids + 1] = ui.label({ key = "pista", text = "clic otra vez → reproductor y letras", fontSize = 10, color = C.tinta2("0.7") })
    end
  end
  if D.abierto then kids[#kids + 1] = C.botonAjustes("musica") end   -- ⚙ → Super+M → Widgets
  desktopWidget.render(ui.column(C.raiz({ tipo = "musica", key = "raiz", gap = diseno == "moderno" and 10 or 8, align = "start", padding = diseno == "moderno" and 18 or 16 }, nil, D.clic), kids))
end

local firma = ""
pcall(function() noctalia.state.watch("musica", function(m)
  -- solo redibujar si cambia algo visible (canción, pausa, carátula); el avance lo hacen los ticks
  local f = type(m) == "table" and table.concat({ tostring(m.hay), m.titulo or "", tostring(m.sonando), m.arte or "" }, "|") or ""
  if f ~= firma then firma = f; render() end
end) end)
function update()
  local m = C.estado("musica")
  local suena = type(m) == "table" and m.sonando == true
  pcall(function() desktopWidget.setWantsSecondTicks(suena) end)   -- la barra solo avanza si suena algo
  render()
end
pcall(function() noctalia.state.watch("tema", function() render() end) end)   -- colores nuevos al cambiar de fondo
render()
