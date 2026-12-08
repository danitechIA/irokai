--!nonstrict
-- 色界 Irokai Escritorio · servicio
-- Recoge los datos UNA vez y los comparte con widgets y paneles por noctalia.state:
--   "sis"    → CPU, núcleos, temperatura, RAM, swap, GPU NVIDIA/Intel, red, disco + historiales
--   "procs"  → procesos que más consumen (solo mientras el panel del sistema está abierto)
--   "clima"  → tiempo actual, por horas y por días (Open-Meteo, sin cuenta ni clave)
-- Ligero a propósito: lee /proc y /sys directamente (sin lanzar procesos) y NO despierta
-- la NVIDIA si está en reposo (consultarla la encendería y gastaría batería).

local HIST = 60          -- segundos de historial para las gráficas
local prevCpu, prevCores, prevNet, prevNetT = nil, {}, nil, 0
local freqCache, freqPidiendo = nil, nil   -- { v = GHz media, t = ms }; ms en que se pidió (nil = nada en curso)
local hist = { cpu = {}, ram = {}, gpu = {}, nv = {}, rx = {}, tx = {} }
local gpuNv = nil        -- último dato de nvidia-smi
local disco = nil
local tick = 0
local rutas = {}         -- sensores encontrados al arrancar

local function shq(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

local function leer(p)
  local ok, s = pcall(noctalia.readFile, p)
  if ok and type(s) == "string" then return s end
  return nil
end
local function num(s) return tonumber(s and (s:gsub("%s+$", "")) or nil) end

local function empujar(t, v)
  t[#t + 1] = v
  if #t > HIST then table.remove(t, 1) end
end

-- ── sensores (se buscan por nombre: el número de hwmon cambia entre arranques) ──
local function buscarSensores()
  for _, h in ipairs(noctalia.listDir("/sys/class/hwmon") or {}) do
    local base = "/sys/class/hwmon/" .. h
    local nombre = (leer(base .. "/name") or ""):gsub("%s+$", "")
    if nombre == "coretemp" or nombre == "k10temp" or nombre == "zenpower" then
      rutas.cpuTemp = base .. (nombre == "coretemp" and "/temp1_input" or "/temp1_input")
    end
  end
  for _, c in ipairs(noctalia.listDir("/sys/class/drm") or {}) do
    if c:match("^card%d+$") then
      local base = "/sys/class/drm/" .. c
      local vend = (leer(base .. "/device/vendor") or ""):gsub("%s+$", "")
      if vend == "0x10de" then
        rutas.nvPower = base .. "/device/power/runtime_status"
      elseif vend == "0x1002" and not rutas.amdBusy and leer(base .. "/device/gpu_busy_percent") then
        rutas.amdBusy = base .. "/device/gpu_busy_percent"      -- AMD: el kernel da el uso directamente
      elseif vend == "0x8086" and leer(base .. "/gt_cur_freq_mhz") then
        rutas.intelCur, rutas.intelMax = base .. "/gt_cur_freq_mhz", base .. "/gt_max_freq_mhz"
        if leer(base .. "/gt/gt0/rps_act_freq_mhz") then rutas.intelAct = base .. "/gt/gt0/rps_act_freq_mhz" end
        rutas.intelMaxF = num(leer(base .. "/gt/gt0/rps_RP0_freq_mhz")) or num(leer(base .. "/gt_RP0_freq_mhz"))
      end
    end
  end
  local cpuinfo = leer("/proc/cpuinfo") or ""
  rutas.cpuNombre = (cpuinfo:match("model name%s*:%s*([^\n]+)") or "CPU"):gsub("%(R%)", ""):gsub("%(TM%)", ""):gsub("%s+CPU", ""):gsub("%s+@.*", ""):gsub("11th Gen ", "")
end

-- ── CPU (+ por núcleo) ──
local function leerCpu()
  local s = leer("/proc/stat"); if not s then return nil end
  local total, cores = nil, {}
  for nombre, resto in s:gmatch("(cpu%d*)%s+([^\n]+)") do
    local v = {}
    for n in resto:gmatch("%d+") do v[#v + 1] = tonumber(n) end
    local idle = (v[4] or 0) + (v[5] or 0)
    local sum = 0
    for i = 1, math.min(#v, 8) do sum = sum + v[i] end
    if nombre == "cpu" then total = { sum, idle } else cores[#cores + 1] = { sum, idle } end
  end
  local function pct(a, b)
    if not a or not b then return 0 end
    local dt, di = a[1] - b[1], a[2] - b[2]
    if dt <= 0 then return 0 end
    return math.clamp((dt - di) / dt * 100, 0, 100)
  end
  local uso = pct(total, prevCpu)
  local nucleos = {}
  for i, c in ipairs(cores) do nucleos[i] = math.floor(pct(c, prevCores[i]) + 0.5) end
  prevCpu, prevCores = total, cores
  -- frecuencia media de todos los núcleos (la del núcleo 0 sola baila mucho), cada 5 s y en un proceso aparte:
  -- leer scaling_cur_freq hace que el kernel pregunte a cada núcleo (~1 ms por archivo, más con la CPU ocupada). Leído
  -- aquí dentro, con muchos núcleos la pasada superaba los 25 ms de CPU que Noctalia da a cada llamada y tras 3 seguidas
  -- desactivaba el servicio («dejó de responder»): los widgets se quedaban sin datos.
  if (not freqPidiendo or noctalia.nowMs() - freqPidiendo > 10000) and (not freqCache or noctalia.nowMs() - freqCache.t > 5000) then
    freqPidiendo = noctalia.nowMs()
    noctalia.runAsync("cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null", function(r)
      freqPidiendo = nil
      local suma, n = 0, 0
      for v in (r.stdout or ""):gmatch("%d+") do suma = suma + tonumber(v); n = n + 1 end
      freqCache = { v = n > 0 and suma / n / 1e6 or 0, t = noctalia.nowMs() }
    end)
  end
  return uso, nucleos, freqCache and freqCache.v or 0
end

-- ── RAM ──
local function leerRam()
  local s = leer("/proc/meminfo") or ""
  local function kb(k) return tonumber(s:match(k .. ":%s*(%d+)")) or 0 end
  local total, disp = kb("MemTotal"), kb("MemAvailable")
  local st, sf = kb("SwapTotal"), kb("SwapFree")
  return {
    total = total / 1048576, usada = (total - disp) / 1048576,
    pct = total > 0 and (total - disp) / total * 100 or 0,
    cache = (kb("Cached") + kb("Buffers")) / 1048576,
    swapTotal = st / 1048576, swapUsada = (st - sf) / 1048576,
  }
end

-- ── red (suma de interfaces reales) ──
local function leerRed()
  local s = leer("/proc/net/dev") or ""
  local rx, tx = 0, 0
  for iface, resto in s:gmatch("%s*([%w%-%._]+):%s*([^\n]+)") do
    if iface ~= "lo" and not iface:match("^tailscale") and not iface:match("^docker") and not iface:match("^veth") then
      local v = {}
      for n in resto:gmatch("%d+") do v[#v + 1] = tonumber(n) end
      rx, tx = rx + (v[1] or 0), tx + (v[9] or 0)
    end
  end
  local ahora = noctalia.nowMs()
  local brx, btx = 0, 0
  if prevNet and ahora > prevNetT then
    local dt = (ahora - prevNetT) / 1000
    brx, btx = math.max(0, (rx - prevNet[1]) / dt), math.max(0, (tx - prevNet[2]) / dt)
  end
  prevNet, prevNetT = { rx, tx }, ahora
  return brx, btx
end

-- ── GPU ──
local function nvidiaActiva()
  if not rutas.nvPower then return false end
  return (leer(rutas.nvPower) or ""):match("^active") ~= nil
end

local function pedirNvidia()
  -- nvidia-smi DESPIERTA la gráfica: solo se consulta con el monitor completo abierto y si ya estaba activa
  local visto = noctalia.state.get("panel_sis_visto")
  local panelAbierto = type(visto) == "number" and noctalia.nowMs() - visto < 4000
  -- con el escritorio en la NVIDIA ya está siempre despierta: consultarla no gasta nada extra
  local escritorioNv = (leer(noctalia.expandPath("~/.local/state/irokai/gpu-escritorio")) or ""):match("^nvidia") ~= nil
  if not (panelAbierto or escritorioNv) or not nvidiaActiva() or not noctalia.commandExists("nvidia-smi") then gpuNv = nil; return end
  noctalia.runAsync("nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw --format=csv,noheader,nounits", function(r)
    if r.exitCode ~= 0 then gpuNv = nil; return end
    local n, u, t, mu, mt, p = r.stdout:match("([^,]+),%s*([%d.]+),%s*([%d.]+),%s*([%d.]+),%s*([%d.]+),%s*([%d.]+)")
    if n then
      gpuNv = { nombre = n:gsub("NVIDIA GeForce ", ""):gsub(" Laptop GPU", ""), uso = tonumber(u), temp = tonumber(t),
        vramUsada = tonumber(mu) / 1024, vramTotal = tonumber(mt) / 1024, watts = tonumber(p) }
    end
  end)
end

-- Uso REAL de la Intel = frecuencia a la que trabaja respecto a su máximo, muestreada 10 veces por
-- segundo (0 cuando duerme). La «residencia RC6» contaba como ocupada cualquier rato despierta aunque
-- fuera a la frecuencia mínima, e inflaba la cifra (p. ej. 23 % cuando la carga real era 13 %).
local frecSuma, frecN = 0, 0
local function muestrearIntel()
  if not rutas.intelAct then return end
  local f = num(leer(rutas.intelAct))
  if f then frecSuma = frecSuma + f; frecN = frecN + 1 end
end
local function intelUso()
  if not rutas.intelCur then return nil end
  local c = num(leer(rutas.intelCur))
  local maxf = rutas.intelMaxF or num(leer(rutas.intelMax)) or 1
  local uso = 0
  if frecN > 0 then uso = math.clamp(frecSuma / frecN / maxf * 100, 0, 100) end
  frecSuma, frecN = 0, 0
  -- si está el medidor exacto (irokai-gpu.service: contadores del motor 3D con intel_gpu_top), manda él
  local real = noctalia.expandPath("~/.cache/irokai/gpu-intel")
  local info = noctalia.fileInfo and noctalia.fileInfo(real)
  if info and info.mtime and (os.time() - info.mtime) <= 3 then
    local v = num(leer(real)); if v then uso = math.clamp(v, 0, 100) end
  end
  return uso, c
end

-- ── disco ──
local function pedirDisco()
  noctalia.runAsync("df -B1 --output=size,used,target / /home 2>/dev/null | tail -n +2", function(r)
    if r.exitCode ~= 0 then return end
    local lista, vistos = {}, {}
    for size, used, target in r.stdout:gmatch("(%d+)%s+(%d+)%s+(%S+)") do
      local clave = size .. used
      if not vistos[clave] then
        vistos[clave] = true
        lista[#lista + 1] = { punto = target, total = tonumber(size) / 1e9, usado = tonumber(used) / 1e9 }
      end
    end
    disco = lista
  end)
end

-- ── procesos (solo si el panel está abierto) ──
local function pedirProcesos()
  local abierto = noctalia.state.get("panel_sis_visto")
  if type(abierto) ~= "number" or noctalia.nowMs() - abierto > 4000 then return end
  local orden = noctalia.state.get("procs_orden") == "ram" and "-rss" or "-%cpu"
  noctalia.runAsync("ps -eo pid=,%cpu=,rss=,comm= --sort=" .. orden .. " | head -12", function(r)
    if r.exitCode ~= 0 then return end
    local lista = {}
    for pid, cpu, rss, comm in r.stdout:gmatch("%s*(%d+)%s+([%d.]+)%s+(%d+)%s+([^\n]+)") do
      lista[#lista + 1] = { pid = tonumber(pid), cpu = tonumber(cpu), ram = tonumber(rss) / 1024, nombre = comm }
    end
    noctalia.state.set("procs", lista)
  end)
end

-- ── tiempo ──
-- Lo descarga Noctalia (su servicio del tiempo); aquí solo se LEE su caché y se adapta.
-- Así Irokai no hace peticiones propias a ninguna API. Ciudad / ubicación automática y
-- «Sincronizar» se aplican a Noctalia con «irokai tiempo …».
local function cfg(k, def)
  local ok, v = pcall(noctalia.getConfig, k)
  if ok and v ~= nil then return v end
  return def
end
local IROKAI = "~/.local/bin/irokai"
local lugarAplicado = nil
local climaMtime = -1

local function aplicarLugar()
  local ciudad = tostring(cfg("ciudad", ""))
  local auto = cfg("ubicacion_auto", true) or ciudad == ""
  local clave = auto and "auto" or ("ciudad:" .. ciudad)
  if lugarAplicado == nil then lugarAplicado = clave; return end   -- al arrancar se respeta lo que ya hay
  if clave == lugarAplicado then return end
  lugarAplicado = clave
  noctalia.state.set("clima_sincronizando", true)
  -- aparte (setsid): «irokai tiempo» recarga Noctalia y la recarga mataba la orden a medias
  noctalia.runAsync("setsid -f " .. (auto and (IROKAI .. " tiempo auto") or (IROKAI .. " tiempo ciudad " .. shq(ciudad))) .. " >/dev/null 2>&1")
end

local function leerClima(forzar)
  local ruta = noctalia.expandPath("~/.cache/noctalia/weather.json")
  local info = noctalia.fileInfo and noctalia.fileInfo(ruta) or nil
  local mt = info and (info.mtime or info.modified) or 0
  if not forzar and mt == climaMtime and mt ~= 0 then return end
  climaMtime = mt
  local txt = leer(ruta)
  local d = txt and noctalia.json.decode(txt)
  local w = d and d.snapshot
  if type(w) ~= "table" or type(w.current) ~= "table" then
    noctalia.state.set("clima", { error = "Sin datos del tiempo todavía. Pulsa Sincronizar." })
    noctalia.state.set("clima_sincronizando", false)   -- si no, con la red caída se quedaba «Sincronizando…» para siempre
    return
  end
  local F = cfg("fahrenheit", false)
  local function t(c) if c == nil then return nil end return F and (c * 9 / 5 + 32) or c end
  local c = w.current
  local ahora = (c.time_iso or ""):sub(1, 13)
  local horas = {}
  for _, h in ipairs(w.forecast_hours or {}) do
    if (h.time_iso or "") >= ahora and #horas < 24 then
      horas[#horas + 1] = { hora = h.time_iso:sub(12, 13), temp = t(h.temperature_c), codigo = h.weather_code,
        lluvia = h.precipitation_probability_percent or 0, dia = h.is_day == true }
    end
  end
  local dias, lluviaDia = {}, {}
  for _, h in ipairs(w.forecast_hours or {}) do
    local f = (h.time_iso or ""):sub(1, 10)
    lluviaDia[f] = math.max(lluviaDia[f] or 0, h.precipitation_probability_percent or 0)
  end
  for _, dd in ipairs(w.forecast_days or {}) do
    dias[#dias + 1] = { fecha = dd.date_iso, codigo = dd.weather_code, max = t(dd.temperature_max_c), min = t(dd.temperature_min_c),
      lluvia = lluviaDia[dd.date_iso] or 0, sale = (dd.sunrise_iso or ""):sub(12, 16), pone = (dd.sunset_iso or ""):sub(12, 16), uv = 0 }
  end
  if dias[1] then dias[1].uv = c.uv_index or 0 end
  noctalia.state.set("clima_sincronizando", false)
  noctalia.state.set("clima", {
    ciudad = ((w.location_name or ""):match("^[^,]+") or w.location_name or ""), unidad = F and "°F" or "°C",
    temp = t(c.temperature_c), sensacion = t(c.apparent_temperature_c), humedad = c.relative_humidity_percent,
    viento = c.wind_speed_kmh, codigo = c.weather_code, dia = c.is_day == true,
    horas = horas, dias = dias, actualizado = w.fetched_at and os.date("%H:%M", w.fetched_at) or "–",
  })
end

local function pedirClima(forzar)
  if forzar then
    noctalia.state.set("clima_sincronizando", true)
    noctalia.runAsync(IROKAI .. " tiempo sincronizar", function() leerClima(true) end)
    return
  end
  aplicarLugar()
  leerClima(false)
end

-- ── música (MPRIS a través de Noctalia; Spotify, navegador, mpv…) ──
local caratulas = {}   -- url remota → archivo local
local function variante(v) if type(v) == "table" then return v.data end return nil end
local hayMusica = false   -- sin reproductor: se pregunta cada 6 s en vez de cada 2 (menos procesos «busctl»)
-- El plugin de letras (tranzem/media-lyrics) pregunta por la música cada 150 ms (~5 % de un núcleo mientras
-- suena algo, medido). Irokai solo lo enciende cuando se piden las letras (2.º clic en el widget de música,
-- estado «letras») y lo apaga tras 30 s de silencio. Al arrancar se apaga si nadie las ha pedido.
local letras = { activo = nil, pedidas = false, sinMusicaDesde = noctalia.nowMs() }
local function letrasPoner(si)
  if letras.activo == si then return end
  letras.activo = si
  noctalia.runAsync("noctalia msg plugins " .. (si and "enable" or "disable") .. " tranzem/media-lyrics >/dev/null 2>&1")
end
local function letrasSegun(hay)
  if hay then
    letras.sinMusicaDesde = nil
    letrasPoner(letras.pedidas)
  else
    letras.sinMusicaDesde = letras.sinMusicaDesde or noctalia.nowMs()
    if noctalia.nowMs() - letras.sinMusicaDesde > 30000 then letras.pedidas = false; letrasPoner(false) end
  end
end
pcall(function() noctalia.state.watch("letras", function() letras.pedidas = true; letrasPoner(true) end) end)
local function pedirMusica()
  noctalia.runAsync({ "busctl", "--user", "--json=short", "call", "dev.noctalia.Mpris", "/dev/noctalia/Mpris",
    "dev.noctalia.Mpris", "GetActivePlayer" }, function(r)
    local d = r.exitCode == 0 and noctalia.json.decode(r.stdout or "") or nil
    local b = d and d.data
    if type(b) ~= "table" or b[1] ~= true or type(b[2]) ~= "table" then
      hayMusica = false; letrasSegun(false)
      noctalia.state.set("musica", { hay = false }); return
    end
    hayMusica = true; letrasSegun(true)
    local f = b[2]
    local arte = variante(f.art_url) or ""
    if arte:match("^file://") then arte = arte:gsub("^file://", "")
    elseif arte:match("^https?://") then
      local local_ = caratulas[arte]
      if not local_ then
        local dir = noctalia.pluginDataDir()
        local nombre = dir .. "/caratula-" .. tostring(#arte) .. "-" .. arte:sub(-16):gsub("[^%w]", "") .. ".jpg"
        caratulas[arte] = nombre
        if not noctalia.fileExists(nombre) then
          noctalia.runAsync("mkdir -p " .. shq(dir) .. " && curl -fsS --max-time 10 -o " .. shq(nombre) .. " " .. shq(arte))
        end
        local_ = nombre
      end
      arte = noctalia.fileExists(local_) and local_ or ""
    end
    local artistas = variante(f.artists)
    if type(artistas) == "table" then artistas = table.concat(artistas, ", ") end
    noctalia.state.set("musica", {
      hay = true, titulo = variante(f.title) or "", artista = artistas or "", album = variante(f.album) or "",
      app = variante(f.identity) or "", arte = arte,
      sonando = variante(f.playback_status) == "Playing",
      pos = (tonumber(variante(f.position_us)) or 0) / 1e6, dur = (tonumber(variante(f.length_us)) or 0) / 1e6,
      t = noctalia.nowMs(),
    })
  end)
end

-- órdenes de los paneles
noctalia.state.watch("orden", function(v)
  if type(v) ~= "table" then return end
  if v.accion == "clima" then pedirClima(true) end
  if v.accion == "procs" then pedirProcesos() end
  if v.accion == "musica" then pedirMusica() end
end)

-- ── bucle principal (1 s) ──
local ultimoPesado = 0
local ultimoLatido = 0
-- Reposo: con los widgets ocultos (ventanas encima, p. ej. un juego a pantalla completa) nadie ve los datos.
-- irokai.lua lo avisa («…:servicio all reposo|activo»); en reposo se trabaja cada 3 s y sin gráficas ni NVIDIA.
-- (Un tester jugando: con la CPU a tope cada pasada tardaba más de 25 ms y Noctalia desactivaba el servicio.)
local reposo = false
-- Freno: tras una pasada lenta, las 2 siguientes solo dan el latido (Noctalia desactiva tras 3 lentas seguidas)
local frenar = 0
local function panelSisAbierto()
  local v = noctalia.state.get("panel_sis_visto")
  return type(v) == "number" and noctalia.nowMs() - v < 4000
end
function update()
  muestrearIntel()
  local vigilando = vigilarPaleta and vigilarPaleta()
  local ahora0 = noctalia.nowMs()
  -- latido para «irokai _plugin-vivo» cada 10 s (por tiempo: en reposo hay menos pasadas)
  if ahora0 - ultimoLatido > 10000 then
    ultimoLatido = ahora0
    pcall(noctalia.writeFile, noctalia.expandPath("~/.cache/irokai/.latido-servicio"), "")
  end
  local enReposo = reposo and not panelSisAbierto()
  if ahora0 - ultimoPesado < (enReposo and 2900 or 900) then return end
  ultimoPesado = ahora0
  if frenar > 0 then frenar = frenar - 1; return end
  tick = tick + 1
  local t0 = noctalia.nowMs()
  local cpu, nucleos, freq = leerCpu()
  local ram = leerRam()
  local rx, tx = leerRed()
  if enReposo then   -- solo lo barato: el tiempo y la música (por si se abre un panel), sin gráficas
    if tick % 4 == 0 then pedirMusica() end
    if tick % 5 == 1 then pedirClima(false) end
    if noctalia.nowMs() - t0 > 12 then frenar = 2 end
    return
  end
  if tick % 2 == 1 then pedirNvidia() end
  if tick % 30 == 1 then pedirDisco() end
  if tick % 2 == 0 then pedirProcesos() end
  if (hayMusica and tick % 2 == 0) or tick % 6 == 0 then pedirMusica() end
  if tick % 5 == 1 then pedirClima(false) end

  -- Freno: Noctalia da 25 ms de CPU por llamada y desactiva el plugin tras 3 pasadas lentas seguidas.
  -- Si las lecturas ya han tardado (PC muy ocupado, p. ej. compilando), el reparto a los widgets espera
  -- al segundo siguiente: mejor un dato un segundo tarde que el plugin desactivado.
  if noctalia.nowMs() - t0 > 12 then frenar = 2; return end
  local temp = rutas.cpuTemp and num(leer(rutas.cpuTemp))
  local iUso, iFreq = intelUso()
  -- «GPU» = la Intel (la que dibuja el escritorio y la pantalla). La NVIDIA va aparte (s.nvidia).
  local amdUso = rutas.amdBusy and num(leer(rutas.amdBusy))
  local gpuUso = iUso or amdUso or (gpuNv and gpuNv.uso) or 0
  -- la marca que se enseña: solo la que de verdad se puede medir (sin lectura: «GPU», sin inventar «Intel»)
  local gpuMarca = (rutas.intelCur and "Intel") or (rutas.amdBusy and "AMD") or nil

  empujar(hist.cpu, (cpu or 0) / 100)
  empujar(hist.ram, ram.pct / 100)
  empujar(hist.gpu, gpuUso / 100)
  empujar(hist.nv, (gpuNv and gpuNv.uso or 0) / 100)
  empujar(hist.rx, rx)
  empujar(hist.tx, tx)

  noctalia.state.set("sis", {
    cpu = cpu or 0, nucleos = nucleos or {}, freq = freq, cpuTemp = temp and temp / 1000 or nil, cpuNombre = rutas.cpuNombre,
    ram = ram, rx = rx, tx = tx, disco = disco,
    nvidia = gpuNv, nvidiaReposo = rutas.nvPower ~= nil and not nvidiaActiva(),
    nvidiaActiva = nvidiaActiva(),
    hayNvidia = rutas.nvPower ~= nil,   -- sin NVIDIA (solo Intel/AMD) los paneles no enseñan su fila
    intel = iUso and { uso = iUso, freq = iFreq } or nil,
    gpu = gpuUso, gpuMarca = gpuMarca,
    hist = hist,
  })
  if noctalia.nowMs() - t0 > 15 then frenar = 2 end   -- enviar el historial también cuenta
end

buscarSensores()
pedirDisco()
noctalia.setUpdateInterval(1000)   -- 1 vez por segundo (antes 10): solo acelera mientras cambia el fondo
update()


-- Irokai avisa al cambiar de fondo («noctalia msg plugin irokai/escritorio:servicio all tema»):
-- widgets y paneles se redibujan con la paleta nueva a la vez que el resto del sistema.
vig = nil   -- { c0 = color previo, hasta = ms }
function onIpc(evento)
  if evento == "reposo" or evento == "activo" then
    reposo = evento == "reposo"
    if not reposo then ultimoPesado = 0 end   -- al volver al escritorio, datos al momento
    return
  end
  if evento == "tema" then
    local ok, c = pcall(noctalia.getColor, "primary")
    vig = { c0 = ok and c or "", hasta = noctalia.nowMs() + 1500 }
    noctalia.setUpdateInterval(16)          -- mirar la paleta cada fotograma mientras dura el cambio
  end
end
function vigilarPaleta()
  if not vig then return false end
  local ok, c = pcall(noctalia.getColor, "primary")
  local ahora = noctalia.nowMs()
  if (ok and c ~= vig.c0) or ahora > vig.hasta then
    vig = nil
    noctalia.state.set("tema", ahora)       -- widgets y paneles se repintan en este mismo fotograma
    pcall(noctalia.writeFile, noctalia.expandPath("~/.cache/irokai/.ui-cambio"), tostring(ahora))  -- terminal y bordes
    noctalia.setUpdateInterval(1000)
  end
  return true
end
