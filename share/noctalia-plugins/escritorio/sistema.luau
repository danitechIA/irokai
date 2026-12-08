--!nonstrict
-- 色界 Irokai Escritorio · widget «Sistema». Ajuste «diseno»:
--   moderno (por defecto): casillas CPU · GPU · RAM con el % grande y la gráfica del último minuto + red
--   clasico:   CPU / GPU / RAM con barra fina + red
--   1 clic:    + gráficas del último minuto, temperaturas, disco y tiempo encendido
--   2.º clic:  monitor completo con procesos («Finalizar», como el administrador de tareas)
local C = require("./comun.luau")
local PANEL = "irokai/escritorio:panel-sistema"
local render
local D = C.desplegable(PANEL, function() render() end)
local ANCHO = 250

local function fila(clave, nombre, pct, detalle, historial)
  local color = C.colorCarga(pct)
  local kids = {
    ui.row({ gap = 8, align = "center", width = ANCHO }, {
      ui.label({ text = nombre, fontSize = 11, fontWeight = "bold", color = C.tinta(), width = 40 }),
      C.barra(clave .. "-b", (pct or 0) / 100, ANCHO - 100, color, 6),
      ui.box({ flexGrow = 1 }),
      ui.label({ text = C.pct(pct), fontSize = 13, fontWeight = "bold", color = color }),
    }),
  }
  if D.abierto then
    if detalle then kids[#kids + 1] = ui.label({ text = detalle, fontSize = 10, color = C.tinta2() }) end
    if historial and C.cfg("graficas", true) then
      kids[#kids + 1] = ui.graph({ key = clave .. "-g", values = historial, color = color, fillOpacity = 0.2, lineWidth = 1.5, height = 22, width = ANCHO })
    end
  end
  return ui.column({ key = clave, gap = 3, align = "start" }, kids)
end

-- casilla del diseño moderno: nombre, % grande en el color de la carga y la gráfica del último minuto
local function casilla(clave, nombre, pct, historial, ancho, acc)
  local color = (pct or 0) >= 70 and C.colorCarga(pct) or acc
  return ui.column({ key = clave, gap = 2, align = "start", width = ancho, padding = 10, radius = 14, fill = acc .. "/0.10" }, {
    ui.label({ text = nombre, fontSize = 10, fontWeight = "bold", color = C.tinta2() }),
    ui.label({ text = C.pct(pct), fontSize = 22, fontWeight = "bold", color = color }),
    (historial and C.cfg("graficas", true)) and ui.graph({ key = clave .. "-g", values = historial, color = color, fillOpacity = 0.25, lineWidth = 1.5, height = 18, width = ancho - 20 })
      or C.barra(clave .. "-b", (pct or 0) / 100, ancho - 20, color, 4),
  })
end

local function moderno(s, acc)
  local r, h = s.ram or {}, s.hist or {}
  local gpu = C.cfg("mostrar_gpu", true)
  local ancho = math.floor((ANCHO - 8 * (gpu and 2 or 1)) / (gpu and 3 or 2))   -- el ancho del widget, repartido
  local cas = { casilla("cpu", "CPU", s.cpu, h.cpu, ancho, acc) }
  if gpu then cas[#cas + 1] = casilla("gpu", s.nvidia and "NVIDIA" or "GPU", s.nvidia and s.nvidia.uso or s.gpu, s.nvidia and h.nv or h.gpu, ancho, acc) end
  cas[#cas + 1] = casilla("ram", "RAM", r.pct, h.ram, ancho, acc)
  local kids = { ui.row({ key = "cas", gap = 8, align = "start" }, cas) }
  local pie = {}
  if C.cfg("mostrar_red", true) then
    pie = { ui.glyph({ name = "arrow-down", size = 12, color = acc }), ui.label({ text = C.velocidad(s.rx), fontSize = 11, color = C.tinta() }),
      ui.glyph({ name = "arrow-up", size = 12, color = acc }), ui.label({ text = C.velocidad(s.tx), fontSize = 11, color = C.tinta() }) }
  end
  pie[#pie + 1] = ui.box({ flexGrow = 1 })
  if s.cpuTemp then pie[#pie + 1] = ui.label({ text = string.format("%d°C", math.floor(s.cpuTemp)), fontSize = 11, fontWeight = "bold", color = C.colorTemp(s.cpuTemp) }) end
  if s.hayNvidia and not s.nvidia then pie[#pie + 1] = ui.label({ text = s.nvidiaActiva and "NVIDIA activa" or "NVIDIA dormida", fontSize = 10, color = s.nvidiaActiva and "tertiary" or C.tinta2() }) end
  kids[#kids + 1] = ui.row({ key = "pie", gap = 5, align = "center", width = ANCHO }, pie)
  if D.abierto then
    if C.cfg("mostrar_disco", true) and type(s.disco) == "table" and s.disco[1] then
      local d = s.disco[1]
      kids[#kids + 1] = fila("disco", "DISCO", d.total > 0 and d.usado / d.total * 100 or 0, string.format("%s libres de %s", C.gb(d.total - d.usado), C.gb(d.total)), nil)
    end
    kids[#kids + 1] = ui.label({ key = "up", text = "Encendido " .. C.uptime() .. " · clic otra vez → procesos", fontSize = 10, color = C.tinta2("0.8") })
  end
  return kids
end

render = function()
  D.caducar()
  local s = C.estado("sis")
  local kids = {}
  local diseno, acc = C.cfg("diseno", "moderno"), C.cfg("acento", "primary")
  if type(s) ~= "table" then
    kids[1] = ui.label({ text = "Cargando…", fontSize = 12, color = C.tinta2() })
  elseif diseno == "moderno" then
    kids = moderno(s, acc)
  else
    local r = s.ram or {}
    kids[#kids + 1] = fila("cpu", "CPU", s.cpu,
      string.format("%.1f GHz%s", s.freq or 0, s.cpuTemp and string.format(" · %d°C", math.floor(s.cpuTemp)) or ""), s.hist and s.hist.cpu)
    if C.cfg("mostrar_gpu", true) then
      kids[#kids + 1] = fila("gpu", "GPU", s.gpu, s.gpuMarca == "Intel" and (s.nvidia and "Intel · % de su potencia real" or "Intel integrada · % de su potencia real")
        or s.gpuMarca or "sin lectura en este equipo", s.hist and s.hist.gpu)
      if s.nvidia then
        kids[#kids + 1] = fila("nv", "NVIDIA", s.nvidia.uso, string.format("%s · %d°C · %.1f W", s.nvidia.nombre, s.nvidia.temp or 0, s.nvidia.watts or 0), s.hist and s.hist.nv)
      elseif s.hayNvidia then
        kids[#kids + 1] = ui.row({ key = "nv", gap = 8, align = "center", width = ANCHO }, {
          ui.label({ text = "NVIDIA", fontSize = 11, fontWeight = "bold", color = C.tinta2(), width = 40 }),
          ui.box({ flexGrow = 1 }),
          ui.label({ text = s.nvidiaActiva and "activa" or "dormida", fontSize = 11, color = s.nvidiaActiva and "tertiary" or C.tinta2() }),
        })
      end
    end
    kids[#kids + 1] = fila("ram", "RAM", r.pct, string.format("%.1f de %.0f GB", r.usada or 0, r.total or 0), s.hist and s.hist.ram)
    if C.cfg("mostrar_red", true) then
      kids[#kids + 1] = ui.row({ key = "red", gap = 8, align = "center", width = ANCHO }, {
        ui.label({ text = "RED", fontSize = 11, fontWeight = "bold", color = C.tinta2(), width = 40 }),
        ui.glyph({ name = "arrow-down", size = 12, color = acc }),
        ui.label({ text = C.velocidad(s.rx), fontSize = 11, color = C.tinta() }),
        ui.box({ flexGrow = 1 }),
        ui.glyph({ name = "arrow-up", size = 12, color = "tertiary" }),
        ui.label({ text = C.velocidad(s.tx), fontSize = 11, color = C.tinta() }),
      })
    end
    if D.abierto then
      if C.cfg("mostrar_disco", true) and type(s.disco) == "table" and s.disco[1] then
        local d = s.disco[1]
        local p = d.total > 0 and d.usado / d.total * 100 or 0
        kids[#kids + 1] = fila("disco", "DISCO", p, string.format("%s libres de %s", C.gb(d.total - d.usado), C.gb(d.total)), nil)
      end
      kids[#kids + 1] = ui.separator({ key = "sep" })
      kids[#kids + 1] = ui.label({ key = "up", text = "Encendido " .. C.uptime() .. " · clic otra vez → procesos", fontSize = 10, color = C.tinta2("0.8") })
    end
  end
  if D.abierto then kids[#kids + 1] = C.botonAjustes("sistema") end   -- ⚙ → Super+M → Widgets
  desktopWidget.render(ui.column(C.raiz({ tipo = "sistema", key = "raiz", gap = 8, align = "start", padding = 16 }, nil, D.clic), kids))
end

pcall(function() noctalia.state.watch("sis", function() render() end) end)
function update() render() end
pcall(function() noctalia.state.watch("tema", function() render() end) end)   -- colores nuevos al cambiar de fondo
render()
