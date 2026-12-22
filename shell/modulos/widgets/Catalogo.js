.pragma library
// Desktop widget catalogue. Each placed widget is {tipo, x, y, pantalla, variante, escala, fondo, opacidad, …options}.
// archivo: the QML that draws it (gets `datos` with its entry) · variantes: [id, name] (the first is the default)
// opciones: per-instance settings [key, type, name, default, extra]
// bar styles that are linear (round ones are always free-floating)
const lineales = ["barras", "espejo", "onda", "seda", "aurora", "picos"]
const redondos = ["anillo", "circular", "anillos", "esfera"]
const colores = [["acento", "Principal"], ["secundario", "Secundario"], ["terciario", "Terciario"], ["degradado", "Principal → terciario"],
                 ["primario-secundario", "Principal → secundario"], ["secundario-terciario", "Secundario → terciario"], ["arcoiris", "Arcoíris de la paleta"], ["doble", "Doble: principal | secundario"],
                 ["doble-terciario", "Doble: principal | terciario"], ["blanco", "Blanco"]]
const tintas = [["auto", "Según el fondo"], ["blanco", "Blanco"], ["acento", "Principal"], ["secundario", "Secundario"], ["terciario", "Terciario"], ["negro", "Negro"]]
const tipos = {
    dia:        { i: "󰥔", n: "Reloj «Día»", archivo: "Dia.qml",
                  opciones: [["letra", "op", "Letra", "Irokai Display", [["Irokai Display", "Irokai Display"], ["Irokai Display Bold", "Irokai Bold"], ["Michroma", "Michroma"],
                                ["Orbitron", "Orbitron"], ["Syncopate", "Syncopate"], ["Audiowide", "Audiowide"], ["Zen Dots", "Zen Dots"]]],
                             ["peso", "op", "Grosor de la fecha y la hora", "fino", [["fino", "Fino"], ["negrita", "Negrita"]]],
                             ["idioma", "op", "Idioma", "es", [["es", "Español"], ["en", "Inglés"]]],
                             ["fecha", "si", "Fecha", true], ["hora", "si", "Hora", true], ["kanji", "si", "Kanji del día", false],
                             ["sombra", "si", "Caja suave detrás (para fondos claros)", false], ["tamano", "num", "Tamaño", 64, [24, 200, 4]],
                             ["colorTexto", "op", "Color de las letras", "auto", tintas],
                             ["colorTexto2", "op", "Color del texto pequeño", "igual", [["igual", "Como las letras"]].concat(tintas)]] },
    reloj:      { i: "󰥔", n: "Reloj", archivo: "RelojW.qml", variantes: [["tarjeta", "Tarjeta"], ["moderno", "Moderno"], ["clasico", "Clásico"], ["minimal", "Mínimo"], ["analogico", "Analógico"], ["galleta", "Galleta"], ["vertical", "Vertical"], ["laminas", "Láminas que giran"]],
                  opciones: [["segundos", "si", "Segundos", false], ["ciudadExtra", "texto", "Otra ciudad (nombre)", ""],
                             ["zonaExtra", "num", "Su hora si no la conozco: UTC +", 9, [-12, 14, 1]]] },
    tiempo:     { i: "󰖐", n: "Tiempo", archivo: "TiempoW.qml", variantes: [["tarjeta", "Tarjeta"], ["horas", "Por horas"], ["minimal", "Mínimo"]],
                  opciones: [["dias", "num", "Días de previsión", 5, [0, 6, 1]], ["horas", "num", "Horas (estilo «Por horas»)", 6, [3, 12, 1]],
                             ["detalles", "si", "Viento, humedad y sensación", true], ["minimas", "si", "Mínimas de cada día", false],
                             ["sol", "si", "Salida y puesta de sol", false]] },
    sistema:    { i: "󰍛", n: "Sistema", archivo: "SistemaW.qml", variantes: [["anillos", "Anillos"], ["barras", "Barras"], ["grafica", "Gráficas"]],
                  opciones: [["temperatura", "si", "Temperatura", true], ["gpu", "si", "Gráfica (GPU)", false], ["red", "si", "Red (bajada y subida)", false], ["disco", "si", "Disco", false]] },
    musica:     { i: "󰝚", n: "Música", archivo: "MusicaW.qml", variantes: [["tarjeta", "Tarjeta"], ["vertical", "Vertical"], ["compacta", "Compacta"]],
                  opciones: [["soloConMusica", "si", "Ocultar sin música", true], ["caratulaFondo", "si", "Carátula desenfocada de fondo", true],
                             ["espectro", "si", "Espectro", true], ["progreso", "si", "Barra de progreso", true]] },
    // Music bars (mirror, classic, thin, thick, on any edge, inverted, in any colour)
    // and the round shapes (ring, circular waves, rings and the dot sphere). The 6th column: only for those styles.
    barras:     { i: "󰕾", n: "Barras de música", archivo: "Barras.qml",
                  variantes: [["barras", "Barras"], ["espejo", "Espejo"], ["onda", "Onda"], ["seda", "Seda"], ["aurora", "Aurora"], ["picos", "Picos"],
                              ["anillo", "Anillo"], ["circular", "Onda circular"], ["anillos", "Anillos"], ["esfera", "Esfera"]],
                  opciones: [["borde", "op", "Dónde", "libre", [["libre", "Libre"], ["abajo", "Abajo"], ["arriba", "Arriba"], ["izquierda", "Izquierda"], ["derecha", "Derecha"]], lineales],
                             ["largo", "num", "Largo en el borde (%)", 100, [20, 100, 5], lineales],
                             ["separacionBorde", "num", "Separación del borde", 0, [0, 300, 4], lineales],
                             ["bandas", "num", "Bandas", 48, [12, 128, 4]], ["alto", "num", "Alto", 160, [40, 500, 10]],
                             ["simetria", "si", "Graves en el centro (simétricas)", false, null, lineales],
                             ["invertir", "si", "Invertir (agudos al otro lado)", false, null, lineales],
                             ["hueco", "num", "Hueco entre barras (%)", 30, [0, 80, 5], ["barras", "espejo", "picos", "anillo"]],
                             ["redondas", "si", "Puntas redondas", true, null, ["barras", "espejo", "anillo"]],
                             ["suavidad", "num", "Suavidad del movimiento (ms)", 60, [0, 250, 10]],
                             ["color", "op", "Color", "acento", colores],
                             ["fondoCaja", "si", "Caja de cristal detrás", false],
                             ["caratula", "si", "Carátula en el centro", true, null, ["anillo", "circular", "anillos"]],
                             ["densidad", "op", "Puntos de la esfera", "media", [["ligera", "Pocos"], ["media", "Normal"], ["densa", "Muchos"]], ["esfera"]],
                             ["giro", "num", "Velocidad de giro", 30, [0, 100, 5], ["esfera"]],
                             ["movimiento", "op", "Movimiento", "giro", [["giro", "Girar"], ["aurora", "Aurora (se retuerce)"], ["latido", "Latir"]], ["esfera"]],
                             ["brillo", "num", "Brillo alrededor", 50, [0, 100, 5], ["esfera", "anillos", "circular"]],
                             ["fps", "op", "Fotogramas", "30", [["30", "30 (ligero)"], ["60", "60 (suave)"]], ["esfera"]],
                             ["soloConMusica", "si", "Ocultar cuando no suena nada", true]] },
    calendario: { i: "󰃭", n: "Calendario", archivo: "CalendarioW.qml",
                  opciones: [["semanas", "si", "Número de semana", false], ["eventos", "num", "Próximos eventos (de tus calendarios)", 3, [0, 8, 1]]] },
    notas:      { i: "󰎚", n: "Notas", archivo: "NotasW.qml", opciones: [["titulo", "texto", "Título", "Notas"]] },
    pomodoro:   { i: "󰔟", n: "Pomodoro", archivo: "PomodoroW.qml", opciones: [["trabajo", "num", "Minutos de trabajo", 25, [5, 90, 5]], ["descanso", "num", "Minutos de descanso", 5, [1, 30, 1]]] },
    cuenta:     { i: "󰔠", n: "Cuenta atrás o días desde", archivo: "CuentaW.qml",
                  opciones: [["modo", "op", "Contar", "hasta", [["hasta", "Lo que falta"], ["desde", "Los días desde"]]],
                             ["titulo", "texto", "Para qué", "Año nuevo"], ["fecha", "texto", "Fecha (AAAA-MM-DD; vacío: el próximo 1 de enero)", ""]] },
    kanji:      { i: "󰀄", n: "Kanji del día", archivo: "KanjiW.qml" },
    frase:      { i: "󰉾", n: "Frase del día", archivo: "FraseW.qml" },
    carpeta:    { i: "󰉋", n: "Carpeta", archivo: "CarpetaW.qml", variantes: [["rejilla", "Iconos"], ["lista", "Lista"]],
                  opciones: [["carpeta", "texto", "Carpeta (vacío: tu escritorio o las descargas)", ""], ["cuantos", "num", "Archivos a la vista", 8, [1, 30, 1]],
                             ["columnas", "num", "Columnas", 4, [2, 8, 1], ["rejilla"]], ["orden", "op", "Orden", "recientes", [["recientes", "Lo último primero"], ["nombre", "Por nombre"]]]] },
    buscador:   { i: "󰍉", n: "Buscador", archivo: "BuscadorW.qml",
                  opciones: [["ancho", "num", "Ancho", 460, [240, 900, 20]], ["pista", "texto", "Texto (vacío: el de serie)", ""]] },
    vistazo:    { i: "󰈈", n: "De un vistazo", archivo: "VistazoW.qml",
                  opciones: [["tamano", "num", "Tamaño", 30, [16, 72, 2]], ["alineacion", "op", "Alineación", "centro", [["izquierda", "Izquierda"], ["centro", "Centro"], ["derecha", "Derecha"]]],
                             ["musica", "si", "Decir lo que suena", true], ["fondo", "si", "Fondo de cristal", false]] },
    disco:      { i: "󰋊", n: "Disco", archivo: "DiscoW.qml", opciones: [["todos", "si", "Todos los discos (no solo el del sistema)", false]] },
    apps:       { i: "󰀻", n: "Apps", archivo: "AppsW.qml",
                  opciones: [["apps", "texto", "Apps, con comas (vacío: las fijadas del dock)", ""], ["columnas", "num", "Columnas", 4, [1, 8, 1]],
                             ["tamano", "num", "Tamaño de los iconos", 48, [24, 96, 4]], ["nombres", "si", "Nombres debajo", true]] },
    mundo:      { i: "󰇧", n: "Relojes del mundo", archivo: "MundoW.qml", opciones: [["ciudades", "texto", "Ciudades, con comas (o «Nombre Area/Ciudad», o «Nombre 5.5» con UTC fijo)", "Tokio, Nueva York, Londres"]] },
    tareas:     { i: "󰄲", n: "Tareas", archivo: "TareasW.qml", opciones: [["titulo", "texto", "Título", "Tareas"], ["ocultarHechas", "si", "Ocultar las hechas", false]] },
    habitos:    { i: "󰈸", n: "Hábitos", archivo: "HabitosW.qml", opciones: [["titulo", "texto", "Título", "Hábitos"], ["dias", "num", "Días a la vista", 7, [5, 14, 1]]] },
    bateria:    { i: "󰁹", n: "Batería", archivo: "BateriaW.qml", opciones: [["perifericos", "si", "Ratón, cascos, teclado…", true]] },
    luna:       { i: "󰽥", n: "Luna", archivo: "LunaW.qml", variantes: [["tarjeta", "Tarjeta"], ["grande", "Grande"], ["semana", "Siete noches"]] },
    progreso:   { i: "󰦖", n: "Progreso del año", archivo: "ProgresoW.qml", variantes: [["barras", "Barras"], ["puntos", "Un punto por día"]] },
    uso:        { i: "󰔛", n: "Tiempo de pantalla", archivo: "UsoW.qml", opciones: [["apps", "num", "Apps a la vista", 3, [0, 6, 1]]] },
    saludo:     { i: "󰖔", n: "Saludo", archivo: "SaludoW.qml",
                  opciones: [["nombre", "texto", "Nombre (vacío: el de tu cuenta)", ""], ["tamano", "num", "Tamaño", 40, [20, 96, 2]],
                             ["kanji", "si", "Kanji del momento del día", true], ["foto", "si", "Tu foto (~/.face)", true], ["fondo", "si", "Fondo de cristal", false]] },
    imagen:     { i: "󰋩", n: "Imagen o fotos", archivo: "ImagenW.qml", variantes: [["redonda", "Esquinas redondas"], ["panoramica", "Panorámica"], ["polaroid", "Polaroid"], ["circulo", "Círculo"]],
                  opciones: [["imagenRuta", "texto", "Imagen", ""], ["imagenCarpeta", "texto", "Carpeta (pase de fotos)", ""],
                             ["cada", "num", "Cambiar de foto cada (s)", 60, [5, 600, 5]], ["aleatorio", "si", "Orden aleatorio", false],
                             ["pie", "texto", "Pie de foto (polaroid)", ""]] },
    // "revista" style (no card, straight on the wallpaper)
    letra:      { i: "󰎈", n: "Letra de la canción", archivo: "LetraW.qml",
                  opciones: [["lineas", "num", "Líneas a la vista", 5, [1, 9, 1]], ["tamano", "num", "Tamaño", 22, [12, 56, 1]],
                             ["ancho", "num", "Ancho", 560, [200, 1400, 20]],
                             ["alineacion", "op", "Alineación", "centro", [["izquierda", "Izquierda"], ["centro", "Centro"], ["derecha", "Derecha"]]],
                             ["cursiva", "si", "Cursiva", true], ["colorTexto", "op", "Color de las líneas", "auto", tintas],
                             ["colorActual", "op", "Color de la línea que suena", "acento", tintas],
                             ["soloConMusica", "si", "Ocultar sin música o sin letra", true]] },
    fecha:      { i: "󰃶", n: "Fecha de revista", archivo: "FechaW.qml",
                  opciones: [["tamano", "num", "Tamaño", 110, [48, 260, 4]], ["idioma", "op", "Idioma", "es", [["es", "Español"], ["en", "Inglés"]]],
                             ["letra", "op", "Letra", "", [["", "La del escritorio"], ["Irokai Display", "Irokai Display"], ["Michroma", "Michroma"], ["Syncopate", "Syncopate"], ["Orbitron", "Orbitron"]]],
                             ["marco", "si", "Esquinas de encuadre", true], ["ano", "si", "Año", true], ["diaDelAno", "si", "Día del año", true],
                             ["colorTexto", "op", "Color de las letras", "auto", tintas], ["colorMarco", "op", "Color de las esquinas", "auto", tintas]] },
    poema:      { i: "󰗚", n: "Poema vertical (japonés)", archivo: "PoemaW.qml",
                  opciones: [["tamano", "num", "Tamaño", 72, [32, 160, 2]],
                             ["texto", "texto", "Tu poema: «título | verso» (vacío: uno distinto cada día)", ""],
                             ["sello", "texto", "Sello (hasta 4 caracteres; vacío: el del poema)", ""], ["verSello", "si", "Sello", true],
                             ["colorTexto", "op", "Color de las letras", "acento", tintas], ["colorSello", "op", "Color del sello", "terciario", tintas]] },
    orbita:     { i: "󰖙", n: "Reloj con órbita del sol", archivo: "OrbitaW.qml",
                  opciones: [["tamano", "num", "Tamaño", 130, [70, 260, 5]], ["idioma", "op", "Idioma", "es", [["es", "Español"], ["en", "Inglés"]]],
                             ["sol", "si", "Próximo amanecer o atardecer", true],
                             ["colorTexto", "op", "Color de las letras", "auto", tintas], ["colorOrbita", "op", "Color de la órbita", "acento", tintas]] }
}
// "Add widget" menu: groups (in order) and a one-line description per type
const grupos = [
    ["Hora y fecha", ["reloj", "dia", "vistazo", "orbita", "mundo", "fecha", "calendario", "cuenta", "progreso", "luna"]],
    ["Música", ["musica", "barras", "letra"]],
    ["Sistema", ["sistema", "disco", "bateria", "tiempo", "apps", "carpeta", "buscador", "uso"]],
    ["Organizarte", ["tareas", "habitos", "notas", "pomodoro"]],
    ["Decoración", ["saludo", "frase", "kanji", "poema", "imagen"]]]
const descripciones = {
    reloj: "La hora grande", dia: "Hora, fecha y el día de un vistazo", orbita: "La hora con el sol girando",
    mundo: "La hora en otras ciudades", fecha: "Fecha grande con letra de titular", calendario: "El mes con tus eventos",
    cuenta: "Días que faltan o pasados", musica: "Lo que suena y sus controles", barras: "El sonido en barras",
    letra: "La letra de la canción al ritmo", sistema: "CPU, memoria y temperatura", disco: "Espacio libre del disco", bateria: "Portátil, ratón, cascos…",
    tiempo: "Ahora y próximas horas", apps: "Tus apps a un clic", tareas: "Lista de cosas por hacer", notas: "Una nota rápida", habitos: "Lo de cada día y tu racha",
    carpeta: "Tus archivos en el escritorio", buscador: "Abre el lanzador para escribir", vistazo: "La fecha y lo que importa ahora",
    pomodoro: "Temporizador para concentrarte", saludo: "Buenos días con tu nombre", frase: "Una frase distinta cada día", kanji: "Un kanji nuevo cada día",
    poema: "Versos en vertical", luna: "La fase de esta noche", progreso: "Cuánto llevas de día, mes y año", uso: "Cuánto usas cada app hoy", imagen: "Una foto o una carpeta" }
// Widgets that keep something you wrote, in a file named after their uid. A new layout (a desktop, a pack) gives them back the
// file you were using instead of an empty one: "actuales" is the list being replaced, "guardados" {type: [uids]} the ones seen before
var conDatos = ["notas", "tareas", "habitos"]
// … and what you typed in their options (your name, the date you count to, your cities…): kept in guardados.tuyo {type: {option: value}} (not the to-do title: some desktops bring their own)
var personales = { saludo: ["nombre"], cuenta: ["modo", "titulo", "fecha"], carpeta: ["carpeta"], mundo: ["ciudades"], reloj: ["ciudadExtra", "zonaExtra"],
    apps: ["apps"], notas: ["titulo"], habitos: ["titulo"], pomodoro: ["trabajo", "descanso"] }
function faltaUid(w) { return !w.uid && (conDatos.indexOf(w.tipo) >= 0 || w.tipo in personales) }
function uidsQueFaltan(lista) {   // {position: uid} for the ones of yours (with something written) that have none
    const usados = lista.map(w => w.uid), r = {}
    lista.forEach((w, i) => {
        if (!faltaUid(w)) return
        const base = (w.tipo === "notas" ? "nota" : w.tipo) + i; let u = base
        for (let n = 2; usados.indexOf(u) >= 0; n++) u = base + "-" + n
        usados.push(u); r[i] = u
    })
    return r
}
function conservar(nuevos, actuales, guardados) {
    const g = {}
    for (const t of conDatos) {
        const l = actuales.filter(w => w.tipo === t && w.uid).map(w => w.uid).concat(guardados && Array.isArray(guardados[t]) ? guardados[t] : [])
        g[t] = l.filter((u, i) => typeof u === "string" && u && l.indexOf(u) === i).slice(0, 20)
    }
    const tuyo = Object.assign({}, guardados && guardados.tuyo), dado = {}
    for (const t in personales) {
        const w = actuales.find(x => x.tipo === t && x.uid); if (!w) continue       // (one that is there and blank means "you cleared it"; without an id it came from somebody else)
        const o = {}; for (const k of personales[t]) if (w[k] !== undefined) o[k] = w[k]
        if (Object.keys(o).length) tuyo[t] = o; else delete tuyo[t]
    }
    g.tuyo = tuyo
    const usados = nuevos.map(w => w.uid)
    const lista = nuevos.map(n => {
        const mio = !n.uid && !dado[n.tipo] && tuyo[n.tipo], w = mio ? Object.assign({}, mio, n) : n; dado[n.tipo] = true
        if (w.uid || !g[w.tipo]) return w
        const u = g[w.tipo].find(x => usados.indexOf(x) < 0); if (!u) return w
        usados.push(u); return Object.assign({}, w, { uid: u })
    })
    return { lista: lista, guardados: g }
}
function descripcion(t) { return descripciones[t] || "" }
// groups with the types that exist (any type missing from the groups goes to "Más")
function agrupados(filtro, tr) {   // tr: the translator (Idioma.t): the search sees both languages
    const f = (filtro || "").toLowerCase(), hay = Object.keys(tipos), vistos = []
    const ok = t => !f || [nombre(t), descripcion(t)].concat(tr ? [tr(nombre(t)), tr(descripcion(t))] : []).some(x => x.toLowerCase().indexOf(f) >= 0)
    const r = grupos.map(g => { const l = g[1].filter(t => hay.indexOf(t) >= 0); vistos.push(...l); return [g[0], l.filter(ok)] })
    r.push(["Más", hay.filter(t => vistos.indexOf(t) < 0 && ok(t))])
    return r.filter(g => g[1].length > 0)
}
function nombre(t) { return (tipos[t] || { n: t }).n }
function icono(t) { return (tipos[t] || { i: "󰕮" }).i }
function variantes(t) { return (tipos[t] || {}).variantes || [] }
// Glass background: every widget with a card has it
// plain text straight on the wallpaper, without a box ever
const sueltos = ["dia", "fecha", "saludo", "poema", "orbita", "letra", "vistazo"]
const conFondo = ["reloj", "tiempo", "sistema", "musica", "calendario", "notas", "pomodoro", "cuenta", "kanji", "frase", "disco", "bateria", "tareas", "habitos", "mundo", "apps", "carpeta", "luna", "progreso", "uso"]
const tonos = [["acento", "Principal"], ["secundario", "Secundario"], ["terciario", "Terciario"]]
function opciones(t) {
    return ((tipos[t] || {}).opciones || [])
        .concat(conFondo.indexOf(t) >= 0 ? [["fondo", "si", "Fondo de cristal", true], ["tono", "op", "Tono", "acento", tonos]] : [])
        .concat(t === "barras" ? [] : [["rotacion", "num", "Giro (grados)", 0, [-45, 45, 1]]])
}
function tono(d) { const i = tonos.findIndex(x => x[0] === (d && d.tono)); return i < 0 ? 0 : i }
function aplica(o, variante, t) {   // is that option shown for that style?
    const solo = o[5]; if (!solo || !solo.length) return true
    return solo.indexOf(variante || (variantes(t)[0] || [""])[0]) >= 0
}
function opcionesDe(d) { return opciones(d.tipo).filter(o => aplica(o, d.variante, d.tipo)) }
function redondo(d) { return d && d.tipo === "barras" && redondos.indexOf(d.variante) >= 0 }
function opcion(d, k) {   // value of an instance's option (or the default)
    if (d && d[k] !== undefined) return d[k]
    for (const o of opciones(d ? d.tipo : "")) if (o[0] === k) return o[3]
    return undefined
}

// Widget packs: a ready-made set placed in one go (replaces the free-floating widgets, keeps the ones on an edge
// like the music bars; the layer then moves them to quiet areas of the wallpaper). [id, name, description, icon, [widgets]]
const packs = [
    ["minimal", "Minimal", "Solo un reloj grande", "󰥔", [{ tipo: "reloj", x: 0.5, y: 0.3, escala: 1.4 }]],
    ["productivo", "Productivo", "Reloj, calendario, tareas y tiempo", "󰄲", [{ tipo: "reloj", x: 0.15, y: 0.2 }, { tipo: "calendario", x: 0.85, y: 0.25 },
        { tipo: "tareas", x: 0.85, y: 0.7 }, { tipo: "tiempo", x: 0.15, y: 0.7 }]],
    ["musica", "Música", "Carátula grande, la letra y barras abajo", "󰝚", [{ tipo: "musica", variante: "vertical", x: 0.15, y: 0.4 }, { tipo: "letra", x: 0.75, y: 0.4 },
        { tipo: "reloj", variante: "minimal", x: 0.85, y: 0.12 }, { tipo: "barras", borde: "abajo", simetria: true, color: "degradado" }]],
    ["concierto", "Concierto", "Un anillo con la carátula y luces abajo", "󰓃", [{ tipo: "barras", variante: "anillo", x: 0.5, y: 0.42, alto: 340, color: "degradado" },
        { tipo: "musica", variante: "compacta", x: 0.5, y: 0.78 }, { tipo: "reloj", variante: "minimal", x: 0.12, y: 0.14 }, { tipo: "barras", variante: "aurora", borde: "abajo", alto: 200 }]],
    ["sistema", "Monitor del sistema", "CPU, memoria, disco y batería", "󰍛", [{ tipo: "sistema", x: 0.85, y: 0.2 }, { tipo: "disco", x: 0.85, y: 0.55 }, { tipo: "bateria", x: 0.85, y: 0.8 }]],
    ["japones", "Japonés", "Kanji, poema vertical y fecha", "󰀄", [{ tipo: "kanji", x: 0.15, y: 0.3 }, { tipo: "poema", x: 0.88, y: 0.45 }, { tipo: "fecha", x: 0.18, y: 0.75 }]],
    ["cielo", "Cielo", "La luna, el sol girando y el tiempo", "󰽥", [{ tipo: "orbita", x: 0.5, y: 0.25 }, { tipo: "luna", x: 0.15, y: 0.7 }, { tipo: "tiempo", x: 0.85, y: 0.7 }]],
    ["ano", "Tu año", "El año en puntos, tiempo de pantalla y hábitos", "󰦖", [{ tipo: "progreso", variante: "puntos", x: 0.5, y: 0.25 }, { tipo: "uso", x: 0.15, y: 0.65 }, { tipo: "habitos", x: 0.85, y: 0.65 }]],
    ["mesa", "Mesa de trabajo", "Tus archivos, el buscador y lo que importa ahora", "󰉋", [{ tipo: "buscador", x: 0.5, y: 0.3 }, { tipo: "vistazo", x: 0.5, y: 0.15 }, { tipo: "carpeta", x: 0.15, y: 0.35 }, { tipo: "calendario", x: 0.85, y: 0.35 }]],
]
