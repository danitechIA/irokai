--!nonstrict
-- 色界 Irokai Escritorio · panel «Monitor del sistema» (pestañas Rendimiento / Procesos)
local C = require("./comun.luau")
local AP = C.ap()     -- aspecto de Apariencia → «Paneles de Irokai» (se relee al dibujar)
local render   -- se define abajo; los botones la usan antes

local pestana = "rendimiento"
local armado = nil   -- pid pendiente de confirmar para finalizar

-- Frecuencia de la pantalla (independiente de modos): opciones según lo que admite el monitor
local HOME = noctalia.getenv("HOME") or ""
local hzOpc, hzVal = { "Máxima" }, { "max" }
local function hzActual()
  local v = (noctalia.readFile(HOME .. "/.local/state/irokai/.hz") or "max"):gsub("%s+", "")
  for i, x in ipairs(hzVal) do if x == v then return i end end
  return 1
end
local function cargarHz()
  noctalia.runAsync("hyprctl monitors -j", function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    if type(d) ~= "table" or not d[1] then return end
    local m, vistos, lista = d[1], {}, {}
    for _, x in ipairs(m.availableModes or {}) do
      local w, h, hz = x:match("^(%d+)x(%d+)@([%d.]+)")
      if tonumber(w) == m.width and tonumber(h) == m.height then
        local n = math.floor(tonumber(hz) + 0.5)
        if not vistos[n] then vistos[n] = true; lista[#lista + 1] = n end
      end
    end
    table.sort(lista)
    hzOpc, hzVal = { "Máxima" }, { "max" }
    for _, n in ipairs(lista) do hzOpc[#hzOpc + 1] = n .. " Hz"; hzVal[#hzVal + 1] = tostring(n) end
    render()
  end)
end
local IROKAI_BIN = HOME .. "/.local/bin/irokai"

local function marcarVisto()
  pcall(function() noctalia.state.set("panel_sis_visto", noctalia.nowMs()) end)
end

local function tarjetaGrafica(clave, glyph, titulo, valor, detalle, historial, color)
  -- tarjeta teñida de su color de la paleta del fondo: icono en círculo, valor grande y gráfica rellena
  return ui.column({ key = clave, gap = C.hueco(AP, 6), align = "stretch", fill = color .. "/0.12", border = color .. "/0.35", borderWidth = 1, radius = 16, padding = C.hueco(AP, 12) }, {
    ui.row({ gap = C.hueco(AP, 10), align = "center" }, {
      ui.row({ width = 32, height = 32, radius = 16, align = "center", justify = "center", fill = color .. "/0.28" }, {
        ui.glyph({ name = glyph, size = 17, color = color }) }),
      ui.column({ gap = C.hueco(AP, 0), align = "start", flexGrow = 1 }, {
        ui.label({ text = titulo, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = detalle, fontSize = C.fs(AP, 10), color = "on_surface_variant", maxLines = 1 }),
      }),
      ui.label({ text = valor, fontSize = C.fs(AP, 22), fontWeight = "bold", color = color }),
    }),
    ui.graph({ key = clave .. "-g", values = historial or {}, color = color, fillOpacity = 0.35, lineWidth = 2, height = 52 }),
  })
end

local function rendimiento(s)
  local kids = {}
  kids[#kids + 1] = tarjetaGrafica("cpu", "cpu", "CPU", C.pct(s.cpu),
    string.format("%s · %.2f GHz%s · %d hilos", s.cpuNombre or "", s.freq or 0,
      s.cpuTemp and string.format(" · %d°C", math.floor(s.cpuTemp)) or "", #(s.nucleos or {})),
    s.hist.cpu, C.colorCarga(s.cpu))

  -- núcleos en rejilla
  local filas, fila = {}, {}
  for i, v in ipairs(s.nucleos or {}) do
    fila[#fila + 1] = ui.column({ key = "n" .. i, gap = C.hueco(AP, 2), align = "stretch", flexGrow = 1 }, {
      ui.label({ text = string.format("%d · %d%%", i - 1, v), fontSize = C.fs(AP, 9), color = "on_surface_variant" }),
      C.barra("nb" .. i, v / 100, 70, C.colorCarga(v), 4),
    })
    if #fila == 6 then filas[#filas + 1] = ui.row({ key = "fn" .. i, gap = C.hueco(AP, 8) }, fila); fila = {} end
  end
  if #fila > 0 then filas[#filas + 1] = ui.row({ key = "fnx", gap = C.hueco(AP, 8) }, fila) end
  kids[#kids + 1] = ui.column({ key = "nucleos", gap = C.hueco(AP, 4), align = "stretch" }, filas)

  kids[#kids + 1] = tarjetaGrafica("gpu", "device-desktop-analytics", s.gpuMarca and ("GPU " .. s.gpuMarca) or "GPU",
    s.gpuMarca and C.pct(s.gpu) or "—",
    s.gpuMarca == "Intel" and string.format("Integrada · %d MHz · dibuja el escritorio y la pantalla", s.intel and s.intel.freq or 0)
      or s.gpuMarca == "AMD" and "Dibuja el escritorio y la pantalla" or "Este equipo no da el uso de su gráfica",
    s.hist.gpu, C.colorCarga(s.gpu))
  if s.nvidia then
    kids[#kids + 1] = tarjetaGrafica("nv", "device-desktop-analytics", "NVIDIA", C.pct(s.nvidia.uso),
      string.format("%s · %d°C · VRAM %.1f / %.0f GB · %.1f W", s.nvidia.nombre, s.nvidia.temp or 0, s.nvidia.vramUsada or 0, s.nvidia.vramTotal or 0, s.nvidia.watts or 0),
      s.hist.nv, C.colorCarga(s.nvidia.uso))
  elseif s.hayNvidia then
    kids[#kids + 1] = ui.column({ key = "nv", gap = C.hueco(AP, 4), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, {
      ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
        ui.glyph({ name = "device-desktop-analytics", size = 18, color = "on_surface_variant" }),
        ui.label({ text = "NVIDIA", fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
        ui.box({ flexGrow = 1 }),
        ui.label({ text = s.nvidiaActiva and "activa" or "dormida (ahorrando batería)", fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      }),
    })
  end

  local r = s.ram or {}
  kids[#kids + 1] = tarjetaGrafica("ram", "server", "Memoria", C.pct(r.pct),
    string.format("En uso %.1f GB · Caché %.1f GB · Total %.0f GB · Swap %.1f / %.0f GB",
      r.usada or 0, r.cache or 0, r.total or 0, r.swapUsada or 0, r.swapTotal or 0), s.hist.ram, C.colorCarga(r.pct))

  kids[#kids + 1] = tarjetaGrafica("red", "network", "Red", C.velocidad(s.rx),
    "Bajada " .. C.velocidad(s.rx) .. " · Subida " .. C.velocidad(s.tx), C.normalizar(s.hist.rx), C.tono(AP, "secondary"))

  for i, d in ipairs(s.disco or {}) do
    local p = d.total > 0 and d.usado / d.total * 100 or 0
    kids[#kids + 1] = ui.column({ key = "disco" .. i, gap = C.hueco(AP, 4), align = "stretch", fill = C.bloqueFondo(AP), border = C.bloqueBorde(AP), borderWidth = 1, radius = 12, padding = C.hueco(AP, 10) }, {
      ui.row({ gap = C.hueco(AP, 8), align = "center" }, {
        ui.glyph({ name = "database", size = 18, color = C.colorCarga(p) }),
        ui.label({ text = "Disco " .. d.punto, fontSize = C.fs(AP, 13), fontWeight = "bold", color = "on_surface" }),
        ui.box({ flexGrow = 1 }),
        ui.label({ text = string.format("%s de %s", C.gb(d.usado), C.gb(d.total)), fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      }),
      C.barra("db" .. i, p / 100, 500, C.colorCarga(p), 6),
    })
  end
  return ui.scroll({ key = "rend", flexGrow = 1, gap = C.hueco(AP, 10) }, kids)
end

local function procesos()
  local lista = C.estado("procs")
  local orden = C.estado("procs_orden") or "cpu"
  local kids = {
    ui.row({ key = "orden", gap = C.hueco(AP, 6), align = "center" }, {
      ui.label({ text = "Ordenar por", fontSize = C.fs(AP, 11), color = "on_surface_variant" }),
      ui.button({ text = "CPU", controlSize = "sm", variant = orden == "cpu" and "primary" or "ghost",
        onClick = function() noctalia.state.set("procs_orden", "cpu"); noctalia.state.set("orden", { accion = "procs", t = noctalia.nowMs() }) end }),
      ui.button({ text = "Memoria", controlSize = "sm", variant = orden == "ram" and "primary" or "ghost",
        onClick = function() noctalia.state.set("procs_orden", "ram"); noctalia.state.set("orden", { accion = "procs", t = noctalia.nowMs() }) end }),
    }),
    ui.row({ key = "titulos", gap = C.hueco(AP, 8), align = "center" }, {
      ui.label({ text = "Proceso", fontSize = C.fs(AP, 11), fontWeight = "bold", color = "on_surface_variant", flexGrow = 1 }),
      ui.label({ text = "CPU", fontSize = C.fs(AP, 11), fontWeight = "bold", color = "on_surface_variant", width = 50 }),
      ui.label({ text = "Memoria", fontSize = C.fs(AP, 11), fontWeight = "bold", color = "on_surface_variant", width = 74 }),
      ui.box({ minWidth = 84 }),
    }),
  }
  if type(lista) ~= "table" or #lista == 0 then
    kids[#kids + 1] = ui.label({ text = "Cargando procesos…", fontSize = C.fs(AP, 12), color = "on_surface_variant" })
  else
    local filas = {}
    for _, p in ipairs(lista) do
      local confirmar = armado == p.pid
      filas[#filas + 1] = ui.row({ key = "p" .. p.pid, gap = C.hueco(AP, 8), align = "center", fill = "surface_container/0.55", radius = 8, padding = C.hueco(AP, 6) }, {
        ui.label({ text = p.nombre, fontSize = C.fs(AP, 12), color = "on_surface", flexGrow = 1 }),
        ui.label({ text = string.format("%.1f%%", p.cpu), fontSize = C.fs(AP, 12), color = C.colorCarga(p.cpu), width = 50 }),
        ui.label({ text = p.ram >= 1024 and string.format("%.1f GB", p.ram / 1024) or string.format("%.0f MB", p.ram), fontSize = C.fs(AP, 12), color = "on_surface", width = 74 }),
        ui.button({ text = confirmar and "¿Seguro?" or "Finalizar", controlSize = "sm", minWidth = 84,
          variant = confirmar and "destructive" or "ghost",
          tooltip = "Cierra el programa (como «Finalizar tarea» en Windows)",
          onClick = function()
            if armado == p.pid then
              noctalia.runAsync("kill " .. p.pid)
              noctalia.notify("Irokai", "Proceso «" .. p.nombre .. "» finalizado")
              armado = nil
            else
              armado = p.pid
            end
            render()
          end }),
      })
    end
    kids[#kids + 1] = ui.scroll({ key = "plist", flexGrow = 1, gap = C.hueco(AP, 4) }, filas)
  end
  return ui.column({ key = "procs", flexGrow = 1, gap = C.hueco(AP, 8), align = "stretch" }, kids)
end

render = function()
  AP = C.ap()
  local s = C.estado("sis")
  local cuerpo
  if type(s) ~= "table" or not s.hist then
    cuerpo = ui.label({ text = "Cargando…", fontSize = C.fs(AP, 12), color = "on_surface_variant" })
  elseif pestana == "procesos" then
    cuerpo = procesos()
  else
    cuerpo = rendimiento(s)
  end
  panel.render(ui.column({ flexGrow = 1, gap = C.hueco(AP, 12), align = "stretch", padding = C.hueco(AP, 4) }, {
    ui.row({ key = "cab", gap = C.hueco(AP, 8), align = "center" }, {
      ui.glyph({ name = "activity", size = 22, color = C.tono(AP, "primary") }),
      ui.label({ text = "Monitor del sistema", fontSize = C.fs(AP, 17), fontWeight = "bold", color = "on_surface" }),
      ui.box({ flexGrow = 1 }),
      ui.button({ glyph = "settings", variant = "ghost", controlSize = "sm", tooltip = "Ajustes de Irokai Escritorio",
        onClick = function() noctalia.runAsync("noctalia msg settings-open-plugin irokai/escritorio"); panel.close() end }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", tooltip = "Cerrar", onClick = function() panel.close() end }),
    }),
    ui.row({ key = "tabs", gap = C.hueco(AP, 6) }, {
      ui.button({ text = "Rendimiento", glyph = "chart-line", controlSize = "sm", variant = pestana == "rendimiento" and "primary" or "ghost",
        onClick = function() pestana = "rendimiento"; render() end }),
      ui.button({ text = "Procesos", glyph = "list", controlSize = "sm", variant = pestana == "procesos" and "primary" or "ghost",
        onClick = function() pestana = "procesos"; marcarVisto(); noctalia.state.set("orden", { accion = "procs", t = noctalia.nowMs() }); render() end }),
      ui.spacer({ flexGrow = 1 }),
      ui.glyph({ name = "device-desktop", size = 16, color = "on_surface_variant" }),
      ui.label({ text = "Pantalla", fontSize = C.fs(AP, 12), color = "on_surface_variant" }),
      ui.select({ key = "hz", options = hzOpc, selectedIndex = hzActual() - 1, controlSize = "sm", width = 120,   -- el índice de ui.select empieza en 0
        onChange = function(i) local v = hzVal[(i or 0) + 1]; if v then noctalia.runAsync(IROKAI_BIN .. " hz " .. v .. " >/dev/null 2>&1") end end }),
    }),
    cuerpo,
  }))
end

pcall(function() noctalia.state.watch("sis", function() render() end) end)
pcall(function() noctalia.state.watch("procs", function() if pestana == "procesos" then render() end end) end)

function onOpen()
  armado = nil; marcarVisto(); cargarHz()
  pcall(function() panel.setWantsSecondTicks(true) end)
  render()
end
function update() marcarVisto(); render() end
noctalia.setUpdateInterval(1000)
pcall(function() noctalia.state.watch("tema", function() pcall(render) end) end)   -- colores nuevos al cambiar de fondo
