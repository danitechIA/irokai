--!nonstrict
-- 色界 Irokai Escritorio · «Rueda» (Super+K): acciones rápidas alrededor del sello de Irokai.
-- Ocho botones en anillo (3 arriba · 1 + sello + 1 · 3 abajo). Número 1-8 o clic. Esc cierra.
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render
local HOME = noctalia.getenv("HOME") or ""
local IROKAI = HOME .. "/.local/bin/irokai"
local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

local sobre, sucio = nil, false
local function hover(clave)
  return function(estado)
    local nuevo = (estado == true or estado == "true") and clave or (sobre == clave and nil or sobre)
    if nuevo ~= sobre then sobre = nuevo; sucio = true end
  end
end

local function ejecutar(cmd, cerrar)
  if cerrar ~= false then   -- en su propia sesión: si no, Noctalia mataba la app a los ~3 s al cerrar el panel
    panel.close(); noctalia.runAsync("setsid -f sh -c " .. shq(cmd .. " >/dev/null 2>&1") .. " >/dev/null 2>&1"); return
  end
  noctalia.runAsync(cmd .. " >/dev/null 2>&1")
end
local function irokai(args, cerrar) ejecutar(shq(IROKAI) .. " " .. args, cerrar) end

local ACCIONES = {
  { "juego",  "device-gamepad-2", "Juego",       function() irokai("modo juego") end },
  { "tema",   "moon",             "Claro/oscuro", function() ejecutar("noctalia msg theme-mode-toggle") end },
  { "ahorro", "battery-eco",      "Ahorro",      function() irokai("modo ahorro") end },
  { "cap",    "screenshot",       "Captura",     function() ejecutar("sleep 0.35; noctalia msg screenshot-region") end },   -- espera a que se vaya la rueda
  { "grab",   "player-record",    "Grabar",      function() irokai("grabar") end },
  { "anim",   "movie",            "Animado",     function() irokai("animado siguiente") end },
  { "azar",   "arrows-shuffle",   "Aleatorio",   function() irokai("fondo aleatorio") end },
  { "pant",   "device-desktop",   "Pantallas",   function() ejecutar("noctalia msg panel-open irokai/escritorio:panel-centro ajustes") end },
}
local TONOS = { "primary", "secondary", "tertiary", "primary", "secondary", "tertiary", "primary", "secondary" }

local function boton(i)
  local a = ACCIONES[i]; local t = C.tono(AP, TONOS[i]); local h = sobre == a[1]
  return ui.column({ key = a[1], gap = C.hueco(AP, 4), align = "center", width = 96, onClick = a[4], onHover = hover(a[1]), tooltip = a[3] .. " · " .. i }, {
    ui.row({ width = 64, height = 64, radius = 32, align = "center", justify = "center",
        fill = h and t or (t .. "/0.25"), border = t .. "/0.6", borderWidth = 1 }, {
      ui.glyph({ name = a[2], size = 26, color = h and ("on_" .. t) or t }) }),
    ui.label({ text = a[3], fontSize = C.fs(AP, 11), fontWeight = "bold", color = h and t or "on_surface", maxLines = 1 }),
  })
end

render = function()
  AP = C.ap()
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 6), align = "center", justify = "center", padding = C.hueco(AP, 8) }, {
    ui.row({ key = "arriba", gap = C.hueco(AP, 8), align = "end" }, { boton(1), boton(2), boton(3) }),
    ui.row({ key = "medio", gap = C.hueco(AP, 26), align = "center" }, {
      boton(4),
      ui.row({ width = 92, height = 92, radius = 46, align = "center", justify = "center", fill = C.tono(AP, "primary"), border = ("on_" .. C.tono(AP, "primary") .. "/0.25"), borderWidth = 2 }, {
        ui.label({ text = "色", fontSize = C.fs(AP, 46), fontWeight = "bold", color = ("on_" .. C.tono(AP, "primary")) }) }),
      boton(5),
    }),
    ui.row({ key = "abajo", gap = C.hueco(AP, 8), align = "start" }, { boton(6), boton(7), boton(8) }),
  }))
end

function update() if sucio then sucio = false; pcall(render) end end
function onKey(tecla, pulsada)
  if not pulsada then return end
  if tecla == "Escape" then panel.close(); return end
  local n = tonumber(tecla)
  if n and ACCIONES[n] then ACCIONES[n][4]() end
end
function onOpen() sobre = nil; render(); noctalia.setUpdateInterval(60) end
function onClose() sobre = nil; noctalia.setUpdateInterval(1000) end
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)
