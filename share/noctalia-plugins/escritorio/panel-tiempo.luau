--!nonstrict
-- 色界 Irokai Escritorio · panel «Tiempo»: ahora, próximas 24 h y 7 días
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local IROKAI = (noctalia.getenv("HOME") or "") .. "/.local/bin/irokai"
local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
-- Ciudad: la automática (por la IP) a veces sale de otra ciudad del proveedor de internet; aquí se cambia sin terminal
local ciudadNueva, guardando, ciudadError = nil, false, nil
local aperturas = 0   -- la caja de la ciudad empieza vacía cada vez que se abre
local render
-- «irokai tiempo» recarga la configuración de Noctalia, y al recargar mataba la orden lanzada desde aquí (se quedaba a
-- medias): va aparte (setsid) y deja salida y código en un archivo que se lee al acabar. Si no encuentra la ciudad, lo dice.
local function ponerCiudad(valor)
  guardando = true; ciudadError = nil; render()
  local f = (noctalia.getenv("HOME") or "") .. "/.cache/irokai/.tiempo-tarea"
  local cmd = shq(IROKAI) .. " tiempo " .. (valor == "auto" and "auto" or ("ciudad " .. shq(valor)))
  noctalia.runAsync("rm -f " .. shq(f) .. "; setsid -f sh -c " .. shq(cmd .. " > " .. f .. " 2>&1; echo \"##$?\" >> " .. f) .. " >/dev/null 2>&1")
  local n = 0
  local function mirar()
    n = n + 1
    local t = noctalia.readFile(f) or ""
    local c = t:match("##(%d+)%s*$")
    if c or n >= 50 then
      guardando = false
      if c == "0" then ciudadNueva = nil
      else ciudadError = "⚠ No la encuentro" end   -- corto: un texto largo sacaba de la fila los botones Guardar y Auto
      render()
    else noctalia.runAsync("sleep 0.3", mirar) end
  end
  noctalia.runAsync("sleep 0.3", mirar)
end

local function caja(clave, kids)
  return ui.column({ key = clave, gap = C.hueco(AP, 8), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, kids)
end

render = function()
  AP = C.ap()
  local w = C.estado("clima")
  local cuerpo = {}
  local recargar = function() noctalia.state.set("orden", { accion = "clima", t = noctalia.nowMs() }) end

  if type(w) ~= "table" or w.error then
    cuerpo[1] = ui.label({ text = type(w) == "table" and w.error or "Cargando…", fontSize = C.fs(AP, 13), color = "on_surface_variant" })
  else
    local u = w.unidad
    local desc, icono = C.clima(w.codigo, w.dia)
    local hoy = w.dias and w.dias[1] or {}
    local function dato(icono2, texto, tono)   -- dato como «píldora» del color de la paleta
      return ui.row({ gap = C.hueco(AP, 5), align = "center", paddingH = C.hueco(AP, 10), paddingV = C.hueco(AP, 5), radius = 12, fill = tono .. "/0.22" }, {
        ui.glyph({ name = icono2, size = 14, color = tono }), ui.label({ text = texto, fontSize = C.fs(AP, 12), color = "on_surface" }) })
    end
    cuerpo[#cuerpo + 1] = ui.column({ key = "ahora", gap = C.hueco(AP, 12), align = "stretch", radius = 20, padding = C.hueco(AP, 14),
        fill = (C.tono(AP, "primary") .. "/0.20"), border = (C.tono(AP, "primary") .. "/0.5"), borderWidth = 1 }, {
      ui.row({ gap = C.hueco(AP, 16), align = "center" }, {
        ui.row({ width = 84, height = 84, radius = 22, align = "center", justify = "center", fill = C.tono(AP, "primary") }, {
          ui.glyph({ name = icono, size = 54, color = ("on_" .. C.tono(AP, "primary")) }) }),
        ui.column({ gap = C.hueco(AP, 0), align = "start", flexGrow = 1 }, {
          ui.label({ text = C.temp(w.temp, u), fontSize = C.fs(AP, 44), fontWeight = "bold", color = "on_surface" }),
          ui.label({ text = desc .. " · Sensación " .. C.temp(w.sensacion, "°"), fontSize = C.fs(AP, 13), color = "on_surface_variant" }),
          ui.label({ text = string.format("Máx %s · Mín %s", C.temp(hoy.max, "°"), C.temp(hoy.min, "°")), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
        }),
      }),
      ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
        dato("droplet", string.format("Humedad %d%%", w.humedad or 0), C.tono(AP, "secondary")),
        dato("wind", string.format("Viento %d km/h", math.floor((w.viento or 0) + 0.5)), C.tono(AP, "secondary")),
        dato("sun-high", string.format("UV %.0f", hoy.uv or 0), C.tono(AP, "tertiary")),
      }),
      ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
        dato("sunrise", "Amanece " .. (hoy.sale or "–"), C.tono(AP, "tertiary")),
        dato("sunset", "Anochece " .. (hoy.pone or "–"), C.tono(AP, "tertiary")),
      }),
    })

    -- próximas horas: gráfica de temperatura + iconos cada 3 h
    local temps, minT, maxT = {}, math.huge, -math.huge
    for _, h in ipairs(w.horas or {}) do
      if h.temp then   -- una hora sin temperatura (dato que falta) daba un error en cada cambio del tiempo
        if h.temp < minT then minT = h.temp end
        if h.temp > maxT then maxT = h.temp end
      end
    end
    for i, h in ipairs(w.horas or {}) do temps[i] = (h.temp and maxT > minT) and (h.temp - minT) / (maxT - minT) * 0.8 + 0.1 or 0.5 end
    local marcas = {}
    for i = 1, #(w.horas or {}), 3 do
      local h = w.horas[i]
      local _, ic = C.clima(h.codigo, h.dia)
      marcas[#marcas + 1] = ui.column({ key = "h" .. i, gap = C.hueco(AP, 2), align = "center", flexGrow = 1 }, {
        ui.label({ text = h.hora .. "h", fontSize = C.fs(AP, 10), color = "on_surface_variant" }),
        ui.glyph({ name = ic, size = 16, color = C.tono(AP, "primary") }),
        ui.label({ text = C.temp(h.temp, "°"), fontSize = C.fs(AP, 11), color = "on_surface" }),
        ui.label({ text = (h.lluvia or 0) >= 20 and string.format("%d%%", h.lluvia) or " ", fontSize = C.fs(AP, 9), color = C.tono(AP, "secondary") }),
      })
    end
    cuerpo[#cuerpo + 1] = caja("horas", {
      ui.label({ text = "Próximas 24 horas", fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
      ui.graph({ key = "gt", values = temps, color = C.tono(AP, "primary"), fillOpacity = 0.18, lineWidth = 2, height = 40 }),
      ui.row({ gap = C.hueco(AP, 2) }, marcas),
    })

    local filas = {}
    for i, d in ipairs(w.dias or {}) do
      local dsc, ic = C.clima(d.codigo, true)
      filas[#filas + 1] = ui.row({ key = "d" .. i, gap = C.hueco(AP, 10), align = "center" }, {
        ui.label({ text = i == 1 and "Hoy" or C.DIAS[C.diaSemana(d.fecha)], fontSize = C.fs(AP, 13), color = "on_surface", width = 86 }),
        ui.glyph({ name = ic, size = 18, color = C.tono(AP, "primary") }),
        ui.label({ text = dsc, fontSize = C.fs(AP, 12), color = "on_surface_variant", flexGrow = 1 }),
        ui.label({ text = (d.lluvia or 0) >= 10 and string.format("%d%%", d.lluvia) or "", fontSize = C.fs(AP, 11), color = C.tono(AP, "secondary"), width = 36 }),
        ui.label({ text = C.temp(d.min, "°"), fontSize = C.fs(AP, 13), color = "on_surface_variant", width = 34 }),
        ui.label({ text = C.temp(d.max, "°"), fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface", width = 34 }),
      })
    end
    cuerpo[#cuerpo + 1] = caja("dias", filas)
  end

  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 12), align = "stretch", padding = C.hueco(AP, 4) }, {
    ui.row({ key = "cab", gap = C.hueco(AP, 8), align = "center" }, {
      ui.glyph({ name = "map-pin", size = 20, color = C.tono(AP, "primary") }),
      ui.column({ gap = C.hueco(AP, 0), align = "start", flexGrow = 1 }, {
        ui.label({ text = type(w) == "table" and (w.ciudad or "") or "Tiempo", fontSize = C.fs(AP, 17), fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = type(w) == "table" and w.actualizado and ("Sincronizado a las " .. w.actualizado .. " · vía Noctalia") or "", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
      }),
      ui.button({ text = "Sincronizar", glyph = "refresh", variant = "outline", controlSize = "sm", tooltip = "Descargar ya el tiempo actual", onClick = recargar }),
      ui.button({ glyph = "settings", variant = "ghost", controlSize = "sm", tooltip = "Ciudad, ubicación automática, °C/°F",
        onClick = function() noctalia.runAsync("noctalia msg settings-open-plugin irokai/escritorio"); panel.close() end }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = function() panel.close() end }),
    }),
    ui.row({ key = "ciudad", gap = C.hueco(AP, 6), align = "center" }, {
      ui.label({ text = guardando and "Cambiando de ciudad…" or (ciudadError or "¿No es tu ciudad?"), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      ui.input({ key = "ciu" .. aperturas, value = ciudadNueva or "", placeholder = "Escribe tu ciudad…", controlSize = "sm", width = 170,
        onChange = function(v) ciudadNueva = v end }),
      ui.button({ text = "Guardar", glyph = "check", controlSize = "sm", variant = "outline",
        onClick = function() if ciudadNueva and ciudadNueva ~= "" and not guardando then ponerCiudad(ciudadNueva) end end }),
      ui.button({ text = "Auto", controlSize = "sm", variant = "ghost", tooltip = "Según tu conexión a internet",
        onClick = function() if not guardando then ponerCiudad("auto") end end }),
    }),
    ui.scroll({ key = "cuerpo", flexGrow = 1, gap = C.hueco(AP, 10) }, cuerpo),
  }))
end

pcall(function() noctalia.state.watch("clima", function() render() end) end)
function onOpen() aperturas = aperturas + 1; ciudadNueva = nil; ciudadError = nil; render() end
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
