.pragma library
// 色界 Irokai Shell settings schema: EVERY setting is declared here, ONCE.
// Everything else is derived from it: the Ajustes.a object (with change signals), validation when reading shell.json,
// the Centre's rows, `irokai ajuste …`, what goes into a shared profile or preset, and one CI test per setting.
//
// Fields: k key · p Centre tab · s section · i icon · t title · sub description
// tipo: "si" (switch) | "num" (min, max, paso, unidad) | "op" (ops: [[value, label], …]) | "texto" | "color" | "dato" (lists/objects, no row)
// av: true = advanced row: hidden in the Centre until «Más opciones» is on (search always finds it)
// def: default · comp: false = not shared in presets (personal or machine-specific) · oculto: no row in the Centre
// desde: version it first appeared in (for the release notes)

const H = "~"   // (paths: expanded in Ajustes.qml)

// Bar shapes with their own design (each in modulos/barra/Barra<Forma>.qml) come with fixed pieces, so the
// PIECE settings (seal, active app, workspaces, %, custom command, second bar) only apply to the piece-based bar
// (menus or islands) and, some of them, to the side bar. Time, date, text size and auto-hide apply to ALL of them.
const CARAS_PROPIAS = ["grupos", "pastillas", "burbujas", "muesca", "tareas", "linea", "mono", "texto", "hojas", "capsula", "colores", "riel"]
function barraLateral(a) { return a.barraPosicion === "izquierda" || a.barraPosicion === "derecha" }
function barraConPiezas(a) { return !barraLateral(a) && CARAS_PROPIAS.indexOf(a.barraCara) < 0 }

const E = [
    { k: "idioma", p: "ajustes", s: "IDIOMA", i: "󰗊", t: "Idioma de Irokai", sub: "Menús, paneles, widgets y mensajes. En la terminal, algún listado sigue en español", tipo: "op", def: "auto", comp: false, desde: "3.1.0",
      ops: [["auto", "Según el sistema"], ["es", "Español"], ["en", "English"]] },
    // ───────────── Bar ─────────────
    { k: "barraPosicion", p: "barra", s: "BARRA", i: "󰕮", t: "Posición de la barra", tipo: "op", def: "arriba", ops: [["arriba", "Arriba"], ["abajo", "Abajo"], ["izquierda", "Izquierda (vertical)"], ["derecha", "Derecha (vertical)"]] },
    { k: "barraCara", p: "barra", s: "BARRA", i: "󰕮", t: "Forma de la barra", sub: "Cambia la barra entera: de menús, en islas, en píldoras por zona o fina sobre el fondo", tipo: "op", def: "auto",
      ops: [["auto", "Según «Barra en islas»"], ["menus", "Barra de menús"], ["islas", "Islas"], ["pildoras", "Píldoras"], ["fina", "Fina sobre el fondo"], ["riel", "Riel (vertical)"], ["grupos", "Grupos (arriba)"], ["pastillas", "Pastillas (flotante)"], ["burbujas", "Burbujas (islas sueltas)"], ["muesca", "Muesca (arriba en el centro)"], ["tareas", "Barra de tareas"], ["linea", "Línea (fina con cifras en anillos)"], ["mono", "Mono (opaca y monoespaciada)"], ["texto", "Texto (fina, solo letra e iconos)"], ["hojas", "Hojas (grupos en forma de hoja)"], ["capsula", "Cápsula (una sola, centrada, con borde degradado)"], ["colores", "Colores (cada pieza de un color)"]] },
    { k: "rapidosCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰒓", t: "Forma de los ajustes rápidos", sub: "Panel: junto a la barra · Lateral: alto, pegado a la derecha, con interruptores en píldoras, avisos y calendario · Tarjetas: tu cabecera, dos deslizadores y fichas de dos en dos · Isla: sale de la muesca de arriba, con pestañas de iconos (control, música, calendario y tiempo)", tipo: "op", def: "panel", ops: [["panel", "Panel"], ["lateral", "Lateral"], ["tarjetas", "Tarjetas"], ["isla", "Isla"]] },
    { k: "sesionCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰐥", t: "Menú de apagar", sub: "Fila: botones grandes en el centro · Columna: pegado al borde derecho, uno debajo de otro · Rejilla: la pantalla entera con 8 botones en 4 columnas", tipo: "op", def: "fila", ops: [["fila", "Fila"], ["columna", "Columna"], ["rejilla", "Rejilla"], ["lista", "Lista"], ["cuadrante", "Cuadrante"], ["circulos", "Círculos"], ["iconos", "Iconos sueltos"]] },
    { k: "hoyCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰃭", t: "Panel «Hoy» (el del reloj)", sub: "Completo: horas, semana y sistema · Revista: hora en vertical, calendario, anillos y la música con su carátula · Pestañas: Panel, Música y Rendimiento · Tablero: Resumen, Música y Tiempo en tarjetas · Lateral: columna alta a la izquierda con la hora, el tiempo, la semana, la música, interruptores y anillos", tipo: "op", def: "completo",
      ops: [["completo", "Completo"], ["revista", "Revista"], ["pestanas", "Pestañas"], ["dash", "Tablero"], ["lateral", "Lateral"]] },
    { k: "lanzadorCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰀻", t: "Forma del lanzador", sub: "Rejilla de apps · Buscador (solo la búsqueda, los resultados al escribir) · Columna (alta, desde el lado de la barra) · Cajón (lista que sube de abajo con la búsqueda abajo) · Inicio: sube centrado desde la barra de tareas, con lo anclado, lo recomendado, tú y apagar", tipo: "op", def: "rejilla", ops: [["rejilla", "Rejilla"], ["spotlight", "Buscador"], ["columna", "Columna"], ["cajon", "Cajón"], ["inicio", "Inicio"], ["lista", "Lista"], ["imagen", "Con el fondo"]] },
    { k: "musicaCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰝚", t: "Panel «Música» (pulsar la canción en la barra)", sub: "Órbita: lo que sonó gira alrededor de la carátula · Espectro: la carátula dentro de barras que bailan · Completo: reproductor, letra y lo que sonó", tipo: "op", def: "orbita", ops: [["orbita", "Órbita"], ["espectro", "Espectro"], ["completo", "Completo"]] },
    { k: "hoyAtmosfera", mostrarSi: (a) => a.hoyCara === "completo", p: "barra", s: "PANELES DE LA BARRA", i: "󰖕", t: "Atmósfera en «Hoy»", sub: "Arco del sol, fase de la luna y medidores de viento, humedad, lluvia y sensación", tipo: "si", def: true, av: true },
    { k: "musicaForma", p: "barra", s: "PANELES DE LA BARRA", i: "󰀥", t: "Forma de la carátula", sub: "En el panel de música: círculo, cuadrada redondeada o galleta (borde ondulado)", tipo: "op", def: "circulo", ops: [["circulo", "Círculo"], ["redondeada", "Redondeada"], ["galleta", "Galleta"]], av: true },
    { k: "sistemaCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰍛", t: "Panel «Sistema»", sub: "Gráficas: historial de CPU, RAM y gráfica · Medidores: anillos grandes con temperatura, gráfica, disco y red", tipo: "op", def: "graficas", ops: [["graficas", "Gráficas"], ["medidores", "Medidores"]] },
    { k: "barraFlotante", mostrarSi: (a) => a.barraCara === "auto" && !barraLateral(a), p: "barra", s: "BARRA", i: "󰊓", t: "Barra en islas", sub: "Piezas sueltas flotando; si lo quitas, una barra a todo el ancho", tipo: "si", def: false },
    { k: "barraAlto", p: "barra", s: "BARRA", i: "󰕭", t: "Alto de la barra", tipo: "num", def: 32, min: 24, max: 64, paso: 2, unidad: "px" },
    { k: "barraOpacidad", p: "barra", s: "BARRA", i: "󰃞", t: "Opacidad de la barra", sub: "Con el cristal puesto, como mucho 50 %", tipo: "num", def: 0.92, min: 0.2, max: 1, paso: 0.05, unidad: "%" },
    { k: "barraBorde", mostrarSi: (a) => (barraConPiezas(a) || barraLateral(a)), p: "barra", s: "BARRA", i: "󰕷", t: "Línea de luz en el borde", tipo: "si", def: true, av: true },
    { k: "cambiadorModo", p: "barra", s: "CAMBIAR DE APP (SUPER+TAB)", i: "󰖯", t: "Qué sale", tipo: "op", def: "apps", ops: [["apps", "Una por app"], ["ventanas", "Cada ventana"]] },
    { k: "cambiadorEscritorio", p: "barra", s: "CAMBIAR DE APP (SUPER+TAB)", i: "󰍹", t: "Solo las de este escritorio", tipo: "si", def: false, av: true },
    { k: "barraAutoOcultar", p: "barra", s: "BARRA", i: "󰘕", t: "Ocultar la barra", sub: "Se esconde y vuelve al llevar el ratón al borde", tipo: "si", def: false },
    { k: "barraPantallas", p: "barra", s: "BARRA", i: "󰍹", t: "Barra en qué pantallas", sub: "Solo la barra de arriba; el dock tiene su opción", tipo: "op", def: "todas", ops: [["todas", "Todas"], ["externa", "Solo la externa"], ["portatil", "Solo la del portátil"]] },
    { k: "barraTexto", p: "barra", s: "BARRA", i: "󰛖", t: "Tamaño del texto", tipo: "num", def: 13, min: 10, max: 18, paso: 1, unidad: "px" },
    { k: "barraEspacio", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "FORMA DE LA BARRA", i: "󰡏", t: "Espacio entre piezas", tipo: "num", def: 8, min: 0, max: 24, paso: 1, unidad: "px", av: true },
    { k: "barraMargen", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "FORMA DE LA BARRA", i: "󰹑", t: "Separación del borde de la pantalla", sub: "Con más de 0 la barra se despega y flota", tipo: "num", def: 0, min: 0, max: 40, paso: 2, unidad: "px", av: true },
    { k: "barraMargenLados", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "FORMA DE LA BARRA", i: "󰹑", t: "Separación de los lados", sub: "Barra más corta que la pantalla, centrada", tipo: "num", def: 0, min: 0, max: 600, paso: 10, unidad: "px", av: true },
    { k: "barraRadio", mostrarSi: (a) => barraConPiezas(a) && (a.barraMargen > 0 || a.barraMargenLados > 0), p: "barra", s: "FORMA DE LA BARRA", i: "󰢡", t: "Redondeo de la barra", sub: "0: rectangular", tipo: "num", def: 14, min: 0, max: 32, paso: 1, unidad: "px", av: true },
    { k: "barraSombra", mostrarSi: (a) => barraConPiezas(a) && (a.barraMargen > 0 || a.barraMargenLados > 0), p: "barra", s: "FORMA DE LA BARRA", i: "󰘷", t: "Sombra bajo la barra", tipo: "si", def: false, av: true },
    { k: "barraCapsulas", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "CÁPSULAS", i: "󰆣", t: "Cada pieza en su cápsula", sub: "Un bloque por pieza (rectangular o redondeado)", tipo: "si", def: false },
    { k: "barraCapsulaRadio", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰢡", t: "Redondeo de las cápsulas", sub: "0: rectángulos", tipo: "num", def: 8, min: 0, max: 24, paso: 1, unidad: "px" },
    { k: "barraCapsulaAlto", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰕭", t: "Alto de las cápsulas", sub: "Respecto al alto de la barra", tipo: "num", def: 0.8, min: 0.5, max: 1, paso: 0.05, unidad: "%" },
    { k: "barraCapsulaRelleno", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰡏", t: "Relleno a los lados", tipo: "num", def: 10, min: 4, max: 24, paso: 1, unidad: "px", av: true },
    { k: "barraCapsulaOpacidad", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰃞", t: "Opacidad de las cápsulas", tipo: "num", def: 0.55, min: 0.1, max: 1, paso: 0.05, unidad: "%" },
    { k: "barraCapsulaColor", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰏘", t: "Color de las cápsulas", tipo: "op", def: "capa", ops: [["capa", "Cristal"], ["fondo", "Oscuro"], ["acento", "Color del tema"], ["contraste", "Contraste"]], av: true },
    { k: "barraCapsulaBorde", mostrarSi: (a) => barraConPiezas(a) && a.barraCapsulas, p: "barra", s: "CÁPSULAS", i: "󰕷", t: "Borde fino en las cápsulas", tipo: "si", def: true, av: true },
    { k: "barraLogo", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "PIEZAS", i: "󰀄", t: "Sello de la izquierda", tipo: "op", def: "kanji", ops: [["kanji", "Kanji"], ["icono", "Icono"], ["texto", "Mi texto"], ["nada", "Nada"]] },
    { k: "barraLogoTexto", mostrarSi: (a) => barraConPiezas(a) && a.barraLogo === "texto", p: "barra", s: "PIEZAS", i: "󰏫", t: "Texto del sello", sub: "Si eliges «Mi texto»", tipo: "texto", def: "Irokai", av: true },
    // "Custom command" piece: shows the output of a command of yours (never shared in profiles: nobody can slip you a command)
    { k: "barraOrden", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "PIEZA «ORDEN PROPIA»", i: "󰆍", t: "Orden", sub: "Su primera línea sale en la barra. Ej.: curl -s wttr.in/?format=1", tipo: "texto", def: "", comp: false, av: true },
    { k: "barraOrdenCada", mostrarSi: (a) => barraConPiezas(a) && !!a.barraOrden, p: "barra", s: "PIEZA «ORDEN PROPIA»", i: "󰔟", t: "Cada cuánto", tipo: "num", def: 60, min: 5, max: 3600, paso: 5, unidad: "s", comp: false, av: true },
    { k: "barraApp", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "PIEZAS", i: "󰣆", t: "App activa", tipo: "op", def: "nombre", ops: [["nombre", "Nombre"], ["titulo", "Título"], ["icono", "Solo icono"], ["nada", "Nada"]] },
    { k: "barraEscritorios", mostrarSi: (a) => barraConPiezas(a) || barraLateral(a), p: "barra", s: "PIEZAS", i: "󰕰", t: "Escritorios", sub: "Apps: los iconos de lo que hay abierto en cada uno · Goma: una cápsula que se estira al cambiar", tipo: "op", def: "puntos", ops: [["puntos", "Puntos"], ["numeros", "Números"], ["kanji", "Kanji"], ["apps", "Apps"], ["goma", "Goma"], ["rayas", "Rayas"], ["nada", "Ocultos"]] },
    { k: "barraEscritoriosMin", mostrarSi: (a) => (barraConPiezas(a) || barraLateral(a)) && a.barraEscritorios !== "nada", p: "barra", s: "PIEZAS", i: "󰍹", t: "Escritorios que se ven siempre", tipo: "num", def: 5, min: 1, max: 10, paso: 1, av: true },
    { k: "barraVolumenPct", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "PIEZAS", i: "󰕾", t: "Porcentaje del volumen", tipo: "si", def: true, av: true },
    { k: "barraBateriaPct", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "PIEZAS", i: "󰁹", t: "Porcentaje de la batería", tipo: "si", def: true, av: true },
    { k: "barraFecha", p: "barra", s: "PIEZAS", i: "󰃭", t: "Fecha", tipo: "op", def: "ddd d MMM", ops: [["ddd d MMM", "Lun 1 dic"], ["dddd d", "Lunes 1"], ["d/M", "1/12"], ["", "Sin fecha"]] },
    { k: "grados", p: "barra", s: "PIEZAS", i: "󰔄", t: "Temperatura", sub: "La del tiempo, en todo el escritorio", tipo: "op", def: "c", ops: [["c", "Celsius"], ["f", "Fahrenheit"]] },
    { k: "reloj24", p: "barra", s: "PIEZAS", i: "󰃰", t: "Formato de la hora", tipo: "op", def: true, ops: [[true, "24 h"], [false, "12 h"]] },
    { k: "barraSegundos", p: "barra", s: "PIEZAS", i: "󰔟", t: "Segundos en el reloj", tipo: "si", def: false, av: true },
    // Which pieces go in each area of the bar, in order (edited in Centre → Bar and dock → Pieces)
    // Centre: show the advanced rows (av: true) too. Personal, so not shared in presets
    { k: "centroAvanzado", tipo: "si", def: false, comp: false, oculto: true },
    { k: "barraPiezas", tipo: "dato", def: { izq: ["logo", "app", "escritorios", "musica"], centro: [], der: ["privacidad", "bandeja", "sistema", "reloj"] } },
    { k: "barra2Activa", mostrarSi: (a) => barraConPiezas(a), p: "barra", s: "SEGUNDA BARRA", i: "󰕮", t: "Segunda barra", sub: "En el borde de enfrente, con sus propias piezas (debajo las eliges)", tipo: "si", def: false },
    { k: "barra2Piezas", tipo: "dato", def: { izq: ["lanzador"], centro: ["escritorios"], der: ["musica"] } },

    // ───────────── Dock ─────────────
    { k: "dockVisible", p: "barra", s: "DOCK", i: "󰞍", t: "Dock", sub: "Apps fijadas y abiertas abajo", tipo: "si", def: true },
    { k: "dockPosicion", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰞍", t: "Dónde va el dock", tipo: "op", def: "abajo", ops: [["abajo", "Abajo"], ["izquierda", "Izquierda"], ["derecha", "Derecha"]] },
    { k: "dockPantallas", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰍹", t: "Dock en qué pantallas", tipo: "op", def: "todas", ops: [["todas", "Todas"], ["externa", "Solo la externa"], ["portatil", "Solo la del portátil"]] },
    { k: "dockAutoOcultar", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰘕", t: "Ocultar el dock", sub: "Se esconde si una ventana lo tapa", tipo: "si", def: true },
    { k: "dockTam", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰍉", t: "Tamaño de los iconos", tipo: "num", def: 46, min: 28, max: 72, paso: 2, unidad: "px" },
    { k: "dockLupa", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰐕", t: "Lupa al pasar el ratón", sub: "1 = sin lupa", tipo: "num", def: 1.35, min: 1, max: 2, paso: 0.05, unidad: "x", av: true },
    { k: "dockFondo", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰆟", t: "Fondo del dock", sub: "Apagado: solo se ven los iconos de las apps, sin cristal", tipo: "si", def: true },
    { k: "dockCara", mostrarSi: (a) => a.dockVisible && a.dockFondo && !(a.dockPegado && a.dockPosicion === "abajo"), p: "barra", s: "DOCK", i: "󰞍", t: "Forma del dock", sub: "Cristal: una sola pieza · Losetas: cada app en la suya · Estante: una balda baja con los iconos encima", tipo: "op", def: "cristal", ops: [["cristal", "Cristal"], ["losetas", "Losetas"], ["estante", "Estante"]] },
    { k: "dockOpacidad", mostrarSi: (a) => a.dockVisible && a.dockFondo, p: "barra", s: "DOCK", i: "󰃞", t: "Opacidad del dock", tipo: "num", def: 0.55, min: 0.15, max: 1, paso: 0.05, unidad: "%", av: true },
    { k: "dockPuntos", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰧞", t: "Marcar las apps abiertas", tipo: "si", def: true, av: true },
    { k: "dockMarca", mostrarSi: (a) => a.dockVisible && a.dockPuntos, p: "barra", s: "DOCK", i: "󰧞", t: "Marca de app abierta", sub: "Puntos: uno por ventana · Raya: larga en la que usas · Fondo: un cuadro detrás del icono", tipo: "op", def: "puntos", ops: [["puntos", "Puntos"], ["raya", "Raya"], ["fondo", "Fondo"]] },
    { k: "dockAvisos", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰂚", t: "Avisos en el icono", sub: "Cuántos han llegado de esa app desde que la miraste", tipo: "si", def: true },
    { k: "dockBotonApps", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰀻", t: "Botón de todas las apps", tipo: "si", def: true, av: true },
    { k: "dockMargen", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰕭", t: "Separación del borde", tipo: "num", def: 8, min: 0, max: 40, paso: 2, unidad: "px", av: true },
    { k: "dockPegado", mostrarSi: (a) => a.dockVisible, p: "barra", s: "DOCK", i: "󰞍", t: "Dock pegado al borde", sub: "Abajo, unido al borde (o al marco) con dos curvas y del color del marco", tipo: "si", def: false, av: true },
    { k: "dockFijados", tipo: "dato", def: ["kitty", "firefox", "org.gnome.Nautilus", "code"], comp: false },

    // Square quick-settings buttons, in order (the first 2 sit next to "Do not disturb")
    { k: "rapidosBotones", tipo: "dato", def: ["luz", "cafeina", "juego", "ahorro", "captura", "fondos"] },

    // ───────────── Design ─────────────
    { k: "radio", cero: "Rectas", p: "diseno", s: "FORMAS", i: "󰢡", t: "Redondeo de los paneles", sub: "0 = esquinas rectas", tipo: "num", def: 18, min: 0, max: 36, paso: 1, unidad: "px" },
    { k: "radioPeq", p: "diseno", s: "FORMAS", i: "󰢡", t: "Redondeo de botones", tipo: "num", def: 12, min: 0, max: 24, paso: 1, unidad: "px", av: true },
    { k: "espaciado", p: "diseno", s: "FORMAS", i: "󰕭", t: "Espacio entre elementos", tipo: "num", def: 8, min: 2, max: 20, paso: 1, unidad: "px", av: true },
    { k: "marcoPantalla", p: "diseno", s: "MARCO DE PANTALLA", i: "󰹑", t: "Marco de pantalla", sub: "Un borde del color de la barra alrededor de la pantalla con las esquinas de dentro redondeadas: el escritorio queda como una tarjeta", tipo: "si", def: false },
    { k: "marcoGrosor", mostrarSi: (a) => a.marcoPantalla, p: "diseno", s: "MARCO DE PANTALLA", i: "󰹑", t: "Grosor del marco", tipo: "num", def: 10, min: 4, max: 28, paso: 1, unidad: "px", av: true },
    { k: "marcoRadio", mostrarSi: (a) => a.marcoPantalla, p: "diseno", s: "MARCO DE PANTALLA", i: "󰢡", t: "Redondeo de dentro del marco", tipo: "num", def: 18, min: 0, max: 40, paso: 1, unidad: "px", av: true },
    { k: "rinconesPantalla", p: "diseno", s: "MARCO DE PANTALLA", i: "󰢡", t: "Esquinas de la pantalla", sub: "Redondea las cuatro esquinas de la pantalla con un borde negro. 0 = rectas. Con el marco puesto no hace falta", tipo: "num", def: 0, min: 0, max: 40, paso: 1, unidad: "px", av: true },
    { k: "cristal", p: "diseno", s: "CRISTAL", i: "󰂵", t: "Barra y dock de cristal", sub: "Más translúcidos, con lo de detrás desenfocado (los paneles ya son de cristal)", tipo: "si", def: false },
    { k: "panelOpacidad", p: "diseno", s: "CRISTAL", i: "󰃞", t: "Opacidad de los paneles", tipo: "num", def: 0.72, min: 0.25, max: 1, paso: 0.02, unidad: "%" },
    { k: "panelEstrellas", p: "diseno", s: "CRISTAL", i: "󰓎", t: "Estrellas en los paneles", sub: "Polvo de estrellas quieto en el fondo de cada panel (no gasta nada)", tipo: "si", def: false, av: true },
    { k: "climaCara", p: "barra", s: "PANELES DE LA BARRA", i: "󰖐", t: "Panel del tiempo", sub: "Elipse: calendario, luna y las horas girando · Tarjeta: solo el tiempo y tres días", tipo: "op", def: "elipse", ops: [["elipse", "Elipse"], ["tarjeta", "Tarjeta"]] },
    { k: "fondosVista", p: "barra", s: "PANELES DE LA BARRA", i: "󰸉", t: "Elegir fondo (Super+N)", sub: "Carrusel en 3D · Panal de hexágonos · Sesgo: tarjetas inclinadas · Rejilla: muchos a la vez. También con la V en el propio panel", tipo: "op", def: "carrusel", ops: [["carrusel", "Carrusel"], ["panal", "Panal"], ["sesgo", "Sesgo"], ["rejilla", "Rejilla"]] },
    { k: "panelBorde", p: "diseno", s: "CRISTAL", i: "󰢡", t: "Borde de los paneles", sub: "Luz: la línea fina del cristal · Color: una línea de 2 px del color principal", tipo: "op", def: "luz", ops: [["luz", "Luz"], ["acento", "Color"]], av: true },
    { k: "bordeLuz", p: "diseno", s: "CRISTAL", i: "󰕷", t: "Borde de luz", sub: "La línea fina alrededor de cada panel", tipo: "num", def: 0.12, min: 0, max: 0.5, paso: 0.02, unidad: "%", av: true },
    { k: "sombras", p: "diseno", s: "CRISTAL", i: "󰘷", t: "Sombras", tipo: "si", def: true },
    { k: "efectos", p: "diseno", s: "CRISTAL", i: "󰡸", t: "Efectos", sub: "Sombras, desenfoque y lupa del dock", tipo: "op", def: "auto", ops: [["auto", "Auto"], ["siempre", "Siempre"], ["nunca", "Nunca"]] },
    { k: "escalaTexto", p: "diseno", s: "LETRA", i: "󰛖", t: "Tamaño del texto", tipo: "num", def: 1, min: 0.8, max: 1.4, paso: 0.05, unidad: "x" },
    { k: "fuente", p: "diseno", s: "LETRA", i: "󰛖", t: "Letra de la interfaz", sub: "Vacío = Inter (o Noto Sans)", tipo: "texto", def: "" },
    { k: "iconos", p: "diseno", s: "LETRA", i: "󰀻", t: "Iconos", sub: "Nerd: los de siempre · Material: redondeados", tipo: "op", def: "nerd", ops: [["nerd", "Nerd"], ["material", "Material"]], av: true },
    { k: "fuenteNumeros", p: "diseno", s: "LETRA", i: "󰎠", t: "Letra de los relojes", tipo: "op", def: "titulo", ops: [["titulo", "Irokai Display"], ["interfaz", "La de la interfaz"], ["mono", "Monoespaciada"]], av: true },
    { k: "pesoTitulos", p: "diseno", s: "LETRA", i: "󰛖", t: "Títulos", tipo: "op", def: 700, ops: [[400, "Normales"], [600, "Semi"], [700, "Negrita"], [800, "Extra"]], av: true },

    // ───────────── Motion ─────────────
    { k: "animVelocidad", p: "movimiento", s: "GENERAL", i: "󰓅", t: "Velocidad de las animaciones", sub: "1 = normal · menos = más rápidas", tipo: "num", def: 1, min: 0.25, max: 2.5, paso: 0.05, unidad: "x" },
    { k: "animCurva", p: "movimiento", s: "GENERAL", i: "󰫈", t: "Curva", tipo: "op", def: "fluida", ops: [["fluida", "Fluida"], ["suave", "Suave"], ["rapida", "Rápida"], ["rebote", "Rebote"], ["lineal", "Lineal"]], av: true },
    { k: "panelAnim", p: "movimiento", s: "PANELES", i: "󰘖", t: "Cómo se abren los paneles", tipo: "op", def: "deslizar", ops: [["deslizar", "Deslizar"], ["escala", "Crecer"], ["acercar", "Acercarse"], ["desplegar", "Desplegarse"], ["inclinar", "Inclinarse"], ["balanceo", "Balanceo"], ["fundido", "Fundido"], ["muelle", "Muelle"], ["ninguna", "Al instante"]] },
    { k: "panelFondo", p: "movimiento", s: "PANELES", i: "󰂵", t: "Detrás del panel", tipo: "op", def: "pantalla", ops: [["pantalla", "Desenfocar la pantalla (más fluido)"], ["panel", "Solo detrás del panel (el escritorio se ve)"]], av: true },
    { k: "panelPegado", p: "movimiento", s: "PANELES", i: "󰕰", t: "Paneles pegados a la barra", sub: "Los que salen de un borde quedan unidos a la barra (o al marco), con las esquinas de ese lado rectas", tipo: "si", def: false },
    { k: "panelOrejas", mostrarSi: (a) => a.panelPegado, p: "movimiento", s: "PANELES", i: "󰢡", t: "Esquinas hacia fuera", sub: "El panel pegado se une al borde con dos curvas, sin línea ni sombra: parece una sola pieza con el marco", tipo: "si", def: false, av: true },
    { k: "panelOscurecer", p: "movimiento", s: "PANELES", i: "󰃝", t: "Oscurecer detrás del panel", sub: "En los paneles de la barra (los del centro de la pantalla llevan el suyo)", tipo: "num", def: 0.18, min: 0, max: 0.7, paso: 0.02, unidad: "%", av: true },
    { k: "panelDesplazamiento", p: "movimiento", s: "PANELES", i: "󰁅", t: "Recorrido al entrar", tipo: "num", def: 0.35, min: 0, max: 1, paso: 0.05, unidad: "%", av: true },
    { k: "listasCascada", p: "movimiento", s: "PANELES", i: "󰒿", t: "Listas en cascada", sub: "Las filas entran una tras otra", tipo: "si", def: true, av: true },
    { k: "notifAnim", p: "movimiento", s: "AVISOS", i: "󰂚", t: "Cómo entran los avisos", sub: "Y cómo se van", tipo: "op", def: "deslizar", ops: [["deslizar", "Deslizar"], ["caer", "Caer"], ["crecer", "Crecer"], ["fundido", "Fundido"], ["ninguna", "Ninguna"]], av: true },
    { k: "widgetsEntrada", p: "movimiento", s: "WIDGETS", i: "󰐱", t: "Cómo entran los widgets", sub: "Al iniciar y al cambiar de escritorio, uno tras otro", tipo: "op", def: "subir", ops: [["subir", "Subir"], ["crecer", "Crecer"], ["borde", "Desde el borde"], ["girar", "Girar"], ["fundido", "Fundido"], ["ninguna", "Ninguna"]], av: true },
    { k: "fondoTransicion", p: "movimiento", s: "FONDO", i: "󰸉", t: "Cambio de fondo", sub: "«Variado»: una distinta cada vez", tipo: "op", def: "variado", ops: [["variado", "Variado"], ["fundido", "Fundido"], ["zoom", "Zoom"], ["deslizar", "Deslizar"], ["barrido", "Barrido"], ["circulo", "Círculo"], ["iris", "Iris"], ["ondas", "Onda"], ["tinta", "Tinta"], ["panal", "Panal"], ["rombos", "Rombos"], ["cuadros", "Cuadros"], ["franjas", "Franjas"], ["persiana", "Persiana"], ["cortina", "Cortina"], ["reloj", "Reloj"], ["pixeles", "Píxeles"], ["disolver", "Disolver"], ["derretir", "Derretir"], ["glitch", "Glitch"], ["ninguna", "Ninguna"]] },
    { k: "fondoOrigen", mostrarSi: (a) => ["variado", "circulo", "iris", "ondas", "panal", "rombos", "reloj"].indexOf(a.fondoTransicion) >= 0, p: "movimiento", s: "FONDO", i: "󰇀", t: "De dónde sale el cambio", sub: "Desde el ratón: el fondo nuevo se abre donde está el puntero (con Hyprland)", tipo: "op", def: "azar", ops: [["azar", "Al azar"], ["raton", "Desde el ratón"]] },
    { k: "fondoColores", mostrarSi: (a) => a.fondoTransicion !== "ninguna", p: "movimiento", s: "FONDO", i: "󰏘", t: "Los colores, con la misma animación", sub: "La barra y las ventanas cambian de color por donde pasa el fondo nuevo", tipo: "si", def: true },
    { k: "fondoVivo", p: "diseno", s: "FONDO VIVO", i: "󰕧", t: "Fondo vivo", sub: "Luz que se mueve con tus colores (se para con ventanas)", tipo: "op", def: "no", ops: [["no", "No"], ["aurora", "Aurora"]] },
    { k: "fondoVivoMezcla", mostrarSi: (a) => a.fondoVivo && a.fondoVivo !== "no", p: "diseno", s: "FONDO VIVO", i: "󰃞", t: "Cuánto tapa tu fondo", tipo: "num", def: 0.6, min: 0.2, max: 1, paso: 0.05, unidad: "x", av: true },
    { k: "fondoVivoVelocidad", mostrarSi: (a) => a.fondoVivo && a.fondoVivo !== "no", p: "diseno", s: "FONDO VIVO", i: "󰓅", t: "Velocidad", tipo: "num", def: 1, min: 0.3, max: 3, paso: 0.1, unidad: "x", av: true },
    { k: "fondoDuracion", p: "movimiento", s: "FONDO", i: "󰔟", t: "Duración del cambio", tipo: "num", def: 1100, min: 100, max: 3000, paso: 50, unidad: "ms", av: true },
    { k: "dockAnim", mostrarSi: (a) => a.dockVisible, p: "movimiento", s: "DOCK", i: "󰞍", t: "Rebote al abrir una app", tipo: "si", def: true, av: true },
    { k: "escritoriosMuelle", mostrarSi: (a) => barraConPiezas(a) || barraLateral(a), p: "movimiento", s: "BARRA", i: "󰕰", t: "Muelle en los escritorios", tipo: "si", def: true, av: true },

    // ───────────── Notifications and OSD ─────────────
    { k: "noMolestar", p: "avisos", s: "AVISOS", i: "󰂛", t: "No molestar", tipo: "si", def: false, comp: false },
    { k: "noMolestarFin", tipo: "dato", def: 0, comp: false },      // "Do not disturb" for 1 h / until tomorrow: when it turns itself off (0 = manually)
    { k: "avisosCallados", tipo: "dato", def: [], comp: false, limpiar: (l) => l.filter(x => typeof x === "string" && x.length < 200).slice(0, 200) },   // apps whose notifications go straight to the history
    { k: "avisosSiempre", tipo: "dato", def: [], comp: false, limpiar: (l) => l.filter(x => typeof x === "string" && x.length < 200).slice(0, 200) },   // … that still pop up under Do not disturb
    { k: "avisosNunca", tipo: "dato", def: [], comp: false, limpiar: (l) => l.filter(x => typeof x === "string" && x.length < 200).slice(0, 200) },   // … neither shown nor kept
    { k: "noMolestarHorario", p: "avisos", s: "AVISOS", i: "󰔟", t: "No molestar a estas horas", sub: "Además de a mano: solo pasan los urgentes", tipo: "si", def: false, comp: false },
    { k: "silencioAlCompartir", p: "avisos", s: "AVISOS", i: "󰄀", t: "Sin avisos al compartir pantalla", sub: "En una videollamada no los ve nadie más; quedan guardados en el centro de avisos", tipo: "si", def: true, comp: false, av: true },
    { k: "enfoqueSilencio", p: "avisos", s: "AVISOS", i: "󰔟", t: "Sin avisos mientras me concentro", sub: "Durante las rondas del panel Enfoque (Super+⇧+O) y del widget Pomodoro; en el descanso vuelven", tipo: "si", def: true, comp: false },
    { k: "enfoqueTrabajo", tipo: "dato", def: 25, comp: false },
    { k: "enfoquePausa", tipo: "dato", def: 5, comp: false },
    { k: "noMolestarDesde", mostrarSi: (a) => !!a.noMolestarHorario, p: "avisos", s: "AVISOS", i: "󰖔", t: "Desde", tipo: "num", def: 23, min: 0, max: 23, paso: 1, unidad: "h", comp: false },
    { k: "noMolestarHasta", mostrarSi: (a) => !!a.noMolestarHorario, p: "avisos", s: "AVISOS", i: "󰖙", t: "Hasta", tipo: "num", def: 8, min: 0, max: 23, paso: 1, unidad: "h", comp: false },
    { k: "notifCara", p: "avisos", s: "AVISOS", i: "󰂚", t: "Forma de los avisos", sub: "Tarjeta: todo a la vista · Píldora: una línea que se abre al pasar el ratón · Consola: monoespaciada y recta", tipo: "op", def: "tarjeta", ops: [["tarjeta", "Tarjeta"], ["pildora", "Píldora"], ["consola", "Consola"]] },
    { k: "notifDuracion", p: "avisos", s: "AVISOS", i: "󰂚", t: "Duración de los avisos", tipo: "num", def: 5000, min: 2000, max: 20000, paso: 500, unidad: "ms" },
    { k: "notifPosicion", p: "avisos", s: "AVISOS", i: "󰁜", t: "Dónde salen", tipo: "op", def: "arriba-derecha", ops: [["arriba-derecha", "Arriba derecha"], ["arriba-centro", "Arriba centro"], ["arriba-izquierda", "Arriba izquierda"], ["abajo-derecha", "Abajo derecha"], ["abajo-izquierda", "Abajo izquierda"]] },
    { k: "notifMax", p: "avisos", s: "AVISOS", i: "󰎤", t: "Avisos a la vez", tipo: "num", def: 3, min: 1, max: 6, paso: 1, av: true },
    { k: "notifAncho", p: "avisos", s: "AVISOS", i: "󰕭", t: "Ancho de los avisos", tipo: "num", def: 380, min: 280, max: 520, paso: 10, unidad: "px", av: true },
    { k: "osdCara", mostrarSi: (a) => a.osdActivo !== false, p: "avisos", s: "VOLUMEN Y BRILLO", i: "󰕾", t: "Forma del aviso", sub: "Píldora: icono y barra · Columna: barras gruesas de volumen y brillo pegadas al borde · Etiqueta: cápsula pequeña con el nombre y la cifra · Deslizador: caja con el icono y una pista con bola", tipo: "op", def: "pildora", ops: [["pildora", "Píldora"], ["columna", "Columna"], ["etiqueta", "Etiqueta"], ["deslizador", "Deslizador"]], av: true },
    { k: "osdPosicion", mostrarSi: (a) => a.osdActivo !== false, p: "avisos", s: "VOLUMEN Y BRILLO", i: "󰕾", t: "Dónde sale el volumen", tipo: "op", def: "abajo", ops: [["abajo", "Abajo"], ["arriba", "Arriba"], ["derecha", "Derecha"], ["izquierda", "Izquierda"]], av: true },
    { k: "osdDuracion", mostrarSi: (a) => a.osdActivo !== false, p: "avisos", s: "VOLUMEN Y BRILLO", i: "󰔟", t: "Tiempo a la vista", tipo: "num", def: 1500, min: 500, max: 5000, paso: 100, unidad: "ms", av: true },
    { k: "osdActivo", p: "avisos", s: "VOLUMEN Y BRILLO", i: "󰕾", t: "Mostrar al cambiar volumen o brillo", tipo: "si", def: true },

    // ───────────── Display ─────────────
    { k: "luzNocturna", p: "pantalla", s: "LUZ NOCTURNA", i: "󰖔", t: "Luz nocturna", sub: "Colores cálidos por la noche", tipo: "si", def: false, comp: false },
    { k: "luzCalidez", p: "pantalla", s: "LUZ NOCTURNA", i: "󰔏", t: "Calidez", tipo: "num", def: 0.5, min: 0.1, max: 1, paso: 0.05, unidad: "%" },
    { k: "luzNocturnaHorario", p: "pantalla", s: "LUZ NOCTURNA", i: "󰥔", t: "Solo de noche", sub: "Entre las horas de abajo; si lo quitas, todo el día", tipo: "si", def: true },
    { k: "luzSol", p: "pantalla", s: "LUZ NOCTURNA", i: "󰖛", mostrarSi: (a) => a.luzNocturnaHorario !== false, t: "Del atardecer al amanecer", sub: "Con las horas de sol de tu ciudad (sin conexión, las horas que tuvieras puestas)", tipo: "si", def: false, av: true },
    { k: "luzDesde", p: "pantalla", s: "LUZ NOCTURNA", i: "󰖚", mostrarSi: (a) => a.luzNocturnaHorario !== false && !a.luzSol, t: "Desde las", tipo: "num", def: 21, min: 0, max: 23, paso: 1, unidad: "h" },
    { k: "luzHasta", p: "pantalla", s: "LUZ NOCTURNA", i: "󰖜", mostrarSi: (a) => a.luzNocturnaHorario !== false && !a.luzSol, t: "Hasta las", tipo: "num", def: 7, min: 0, max: 23, paso: 1, unidad: "h" },
    { k: "temaAuto", p: "pantalla", s: "CLARO Y OSCURO", i: "󰔎", t: "Claro de día, oscuro de noche", sub: "Cambia solo al salir y ponerse el sol en tu ciudad (sin conexión, a las horas de la luz nocturna). Si lo cambias a mano, se queda así hasta el siguiente cambio", tipo: "si", def: false, comp: false },
    { k: "filtro", p: "pantalla", s: "ACCESIBILIDAD", i: "󰏘", t: "Filtro de color", sub: "Para daltonismo o menos distracción", tipo: "op", def: "ninguno",
      ops: [["ninguno", "Ninguno"], ["grises", "Grises"], ["protanopia", "Protanopía"], ["deuteranopia", "Deuteranopía"], ["tritanopia", "Tritanopía"], ["invertir", "Invertir"]], av: true },
    { k: "bloquearTras", cero: "Nunca", p: "pantalla", s: "REPOSO", i: "󰌾", t: "Bloquear tras", sub: "Minutos sin tocar nada · 0 = nunca", tipo: "num", def: 10, min: 0, max: 120, paso: 5, unidad: "min", comp: false },
    { k: "apagarTras", cero: "Nunca", p: "pantalla", s: "REPOSO", i: "󰍹", t: "Apagar la pantalla tras", sub: "0 = nunca", tipo: "num", def: 15, min: 0, max: 120, paso: 5, unidad: "min", comp: false },
    { k: "suspenderTras", cero: "Nunca", p: "pantalla", s: "REPOSO", i: "󰒲", t: "Suspender tras", sub: "0 = nunca", tipo: "num", def: 0, min: 0, max: 240, paso: 15, unidad: "min", comp: false },
    { k: "reposoMusica", p: "pantalla", s: "REPOSO", i: "󰝚", t: "No bloquear ni suspender con música", sub: "Mientras suena algo, la pantalla sigue encendida", tipo: "si", def: true, av: true },

    { k: "usoActivo", p: "pantalla", s: "TIEMPO DE PANTALLA", i: "󰔟", t: "Contar cuánto usas cada app", sub: "Solo se guarda en este equipo, 14 días, sin títulos de ventana", tipo: "si", def: false },
    { k: "descansoCada", cero: "Nunca", p: "pantalla", s: "TIEMPO DE PANTALLA", i: "󰒲", t: "Recordarme descansar cada", sub: "Minutos seguidos sin parar · 0 = nunca", tipo: "num", def: 0, min: 0, max: 120, paso: 15, unidad: "min" },

    // ───────────── Lock screen ─────────────
    { k: "bloqueoDesenfoque", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰂵", t: "Desenfoque del fondo", tipo: "num", def: 1, min: 0, max: 1, paso: 0.05, unidad: "%", av: true },
    { k: "bloqueoOscurecer", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰃝", t: "Oscurecer el fondo", tipo: "num", def: 0.18, min: 0, max: 0.8, paso: 0.02, unidad: "%", av: true },
    { k: "bloqueoCara", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰌾", t: "Estilo del bloqueo", sub: "Centrado · Revista (hora enorme abajo a la izquierda, el fondo manda) · Lateral (todo en una columna de cristal)", tipo: "op", def: "centrado", ops: [["centrado", "Centrado"], ["revista", "Revista"], ["lateral", "Lateral"]] },
    { k: "bloqueoReloj", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰥔", t: "Reloj", tipo: "op", def: "grande", ops: [["grande", "Grande"], ["fino", "Fino"], ["kanji", "Con kanji"], ["dia", "Día de la semana"], ["nada", "Sin reloj"]] },
    { k: "bloqueoMusica", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰝚", t: "Controles de música", tipo: "si", def: true, av: true },
    { k: "bloqueoWidgets", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰕮", t: "Tus widgets también aquí", sub: "Los del escritorio, en el mismo sitio (sin las notas)", tipo: "si", def: false, av: true },
    { k: "bloqueoFoto", p: "pantalla", s: "PANTALLA DE BLOQUEO", i: "󰀄", t: "Foto y nombre", tipo: "si", def: true, av: true },
    { k: "buscadorWeb", p: "ajustes", s: "LANZADOR", i: "󰖟", t: "Buscar en internet con", sub: "Lo que escribes en el lanzador tras «?» o «Buscar en internet»", tipo: "op", def: "duckduckgo",
      ops: [["duckduckgo", "DuckDuckGo"], ["google", "Google"], ["bing", "Bing"], ["brave", "Brave"], ["startpage", "Startpage"], ["ecosia", "Ecosia"]] },
    { k: "esquinaArribaIzq", p: "pantalla", s: "ESQUINAS ACTIVAS", i: "󰁛", t: "Arriba a la izquierda", sub: "Lleva el ratón a la esquina", tipo: "op", def: "nada", ops: [["nada", "Nada"], ["vista", "Vista general"], ["lanzador", "Lanzador"], ["notificaciones", "Notificaciones"], ["rapidos", "Ajustes rápidos"], ["hoy", "Hoy"], ["nomolestar", "No molestar sí/no"], ["bloquear", "Bloquear"]] },
    { k: "esquinaArribaDer", p: "pantalla", s: "ESQUINAS ACTIVAS", i: "󰁜", t: "Arriba a la derecha", tipo: "op", def: "nada", ops: [["nada", "Nada"], ["vista", "Vista general"], ["lanzador", "Lanzador"], ["notificaciones", "Notificaciones"], ["rapidos", "Ajustes rápidos"], ["hoy", "Hoy"], ["nomolestar", "No molestar sí/no"], ["bloquear", "Bloquear"]] },
    { k: "esquinaAbajoIzq", p: "pantalla", s: "ESQUINAS ACTIVAS", i: "󰁂", t: "Abajo a la izquierda", tipo: "op", def: "nada", ops: [["nada", "Nada"], ["vista", "Vista general"], ["lanzador", "Lanzador"], ["notificaciones", "Notificaciones"], ["rapidos", "Ajustes rápidos"], ["hoy", "Hoy"], ["nomolestar", "No molestar sí/no"], ["bloquear", "Bloquear"]] },
    { k: "esquinaAbajoDer", p: "pantalla", s: "ESQUINAS ACTIVAS", i: "󰁃", t: "Abajo a la derecha", tipo: "op", def: "nada", ops: [["nada", "Nada"], ["vista", "Vista general"], ["lanzador", "Lanzador"], ["notificaciones", "Notificaciones"], ["rapidos", "Ajustes rápidos"], ["hoy", "Hoy"], ["nomolestar", "No molestar sí/no"], ["bloquear", "Bloquear"]] },

    // ───────────── Windows ─────────────
    { k: "mosaico", p: "barra", s: "VENTANAS", i: "󰕴", t: "Mosaico automático", sub: "Ventanas en cuadrícula o libres", tipo: "si", def: true, comp: false },

    { k: "look", tipo: "dato", def: "" },
    { k: "escritorio", tipo: "dato", def: "", desde: "3.1.0" },   // example desktop in use (nucleo/Ejemplos.js); "" = your own
    { k: "usuarioNombre", tipo: "dato", def: false, comp: false },
    { k: "usuarioFotoBarra", tipo: "dato", def: true, comp: false },
    { k: "imagenesUltima", tipo: "dato", def: "", comp: false },   // last folder used in the image picker
    // iCal calendars ("secret iCal" links or paths to .ics files): personal, never shared
    { k: "calendarios", tipo: "dato", def: [], comp: false },
    { k: "calendarioAviso", cero: "Sin aviso", p: "avisos", s: "CALENDARIO", i: "󰃭", t: "Avisar antes de cada evento", sub: "0 = sin aviso", tipo: "num", def: 10, min: 0, max: 60, paso: 5, unidad: "min" },    // the last look applied (Looks.js)

    // ───────────── Wallpapers and weather ─────────────
    { k: "ciudad", tipo: "dato", def: "", comp: false },

    // ───────────── Widgets ─────────────
    // clean up: only objects with a "tipo", positions between 0 and 1, and 40 at most (with junk or 207 widgets everything
    // was saved and the desktop grew to ~500 MB)
    { k: "widgetsNinguno", tipo: "dato", def: false },   // all widgets removed on purpose (Widgets_.lista)
    { k: "widgets", tipo: "dato", def: [], limpiar: (l) => l.filter(w => w && typeof w === "object" && !Array.isArray(w) && typeof w.tipo === "string"
        && w.tipo.length > 0 && w.tipo.length < 40).slice(0, 40).map(w => { const o = Object.assign({}, w)
            for (const c of ["x", "y"]) { if (c in o) { const n = Number(o[c]); if (isFinite(n)) o[c] = Math.max(0, Math.min(1, n)); else delete o[c] } }
            return o }) },
    { k: "widgetsDatos", tipo: "dato", def: {}, comp: false },   // {notas|tareas|habitos: [uids], tuyo: {type: options}}: what the next layout reuses (Catalogo.conservar)
    { k: "widgetsSiempre", tipo: "dato", def: false },
    { k: "widgetsOcultos", tipo: "dato", def: false },
    { k: "widgetsCaja", p: "widgets", s: "EN EL ESCRITORIO", i: "󰆟", t: "Caja de los widgets", sub: "Cristal: cada uno en su tarjeta · Velo: un velo suave · Sin caja: la letra directamente sobre el fondo, con sombra (estilo revista)", tipo: "op", def: "cristal", ops: [["cristal", "Cristal"], ["velo", "Velo suave"], ["nada", "Sin caja"]] },
    { k: "widgetsLegible", p: "widgets", s: "EN EL ESCRITORIO", i: "󰈈", t: "Que se lean sobre cualquier fondo", sub: "Sin caja, sin nada detrás: cómo se separan del fondo. Contorno: un borde fino que los recorta sobre fondos muy cargados", mostrarSi: (a) => a.widgetsCaja === "nada", tipo: "op", def: "sombra", ops: [["sombra", "Sombra suave"], ["fuerte", "Sombra marcada"], ["contorno", "Contorno"]] },
    { k: "widgetsColor", p: "widgets", s: "EN EL ESCRITORIO", i: "󰏘", t: "Color de los widgets", sub: "Pinta todos los widgets de un solo color (los del tema siguen al fondo)", tipo: "op", def: "auto", ops: [["auto", "Los del tema"], ["blanco", "Blanco"], ["negro", "Negro"], ["acento", "Principal"], ["secundario", "Secundario"], ["terciario", "Terciario"], ["#ef5350", "Rojo"], ["#ff9800", "Naranja"], ["#fdd835", "Amarillo"], ["#66bb6a", "Verde"], ["#26c6da", "Cian"], ["#42a5f5", "Azul"], ["#ab47bc", "Morado"], ["#f06292", "Rosa"]] },
    { k: "widgetsColorFuerza", p: "widgets", s: "EN EL ESCRITORIO", i: "󰸱", t: "Cuánto color", sub: "Poco: se mezcla con los colores del widget · Todo: un solo color", mostrarSi: (a) => a.widgetsColor !== "auto", tipo: "num", def: 1, min: 0.2, max: 1, paso: 0.05, unidad: "%" },
    { k: "widgetsColocarSolos", p: "widgets", s: "EN EL ESCRITORIO", i: "󰚀", t: "Recolocar al cambiar de fondo", sub: "Los widgets se recolocan solos con el fondo nuevo, como diga «Cómo colocarlos» (en edición: «Ordenar»)", tipo: "si", def: false, av: true },
    { k: "widgetsOrden", p: "widgets", s: "EN EL ESCRITORIO", i: "󰕰", t: "Cómo colocarlos", sub: "Ordenado: simétrico, en esquinas o columnas con márgenes iguales · Zonas tranquilas: donde el fondo está liso", tipo: "op", def: "ordenado", ops: [["ordenado", "Ordenado"], ["tranquilas", "Zonas tranquilas"]] },
    { k: "widgetsMargen", p: "widgets", s: "EN EL ESCRITORIO", i: "󰕭", t: "Margen al ordenarlos", sub: "Distancia de los widgets a los bordes de la pantalla al pulsar «Ordenar»", tipo: "num", def: 56, min: 16, max: 160, paso: 4, unidad: "px", av: true },
    { k: "widgetsRejilla", cero: "Libre", p: "widgets", s: "EN EL ESCRITORIO", i: "󰕰", t: "Rejilla para colocarlos", sub: "Al soltarlos encajan en la rejilla (0 = libre)", tipo: "num", def: 0, min: 0, max: 120, paso: 8, unidad: "px", av: true },
]

const porClave = {}
for (const e of E) porClave[e.k] = e

function lista() { return E }
function entrada(k) { return porClave[k] || null }
function defecto(k) { const e = porClave[k]; return e ? copia(e.def) : undefined }
function copia(v) { return v !== null && typeof v === "object" ? JSON.parse(JSON.stringify(v)) : v }

// Returns the value if it's valid for the setting; otherwise undefined (and the caller uses the default)
function validar(k, v) {
    const e = porClave[k]
    if (!e || v === undefined || v === null) return undefined
    switch (e.tipo) {
    case "si": return typeof v === "boolean" ? v : (v === "si" || v === "true" ? true : v === "no" || v === "false" ? false : undefined)
    case "num": {
        const n = typeof v === "number" ? v : parseFloat(v)
        if (!isFinite(n)) return undefined
        return Math.max(e.min, Math.min(e.max, n))
    }
    case "op": {
        for (const o of e.ops) if (o[0] === v || String(o[0]) === String(v)) return o[0]
        return undefined
    }
    case "texto": return typeof v === "string" && v.length <= 200 ? v : (typeof v === "number" ? String(v) : undefined)
    case "color": return typeof v === "string" && /^#?[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(v) ? (v[0] === "#" ? v : "#" + v) : undefined
    case "dato":
        // a list passed through a QML function arrives as a Qt list (Array.isArray says no): convert it
        if (Array.isArray(e.def)) {
            let l
            if (Array.isArray(v)) l = v
            else if (v && typeof v === "object" && typeof v.length === "number") l = Array.prototype.slice.call(v)
            else return undefined
            return e.limpiar ? e.limpiar(l) : l
        }
        return typeof v === typeof e.def && !Array.isArray(v) ? v : undefined
    }
    return undefined
}

// QML type of the property: text "op" settings are strings; other "op" settings and data are var
function tipoQml(e) {
    if (e.tipo === "si") return "bool"
    if (e.tipo === "num") return "real"
    if (e.tipo === "texto" || e.tipo === "color") return "string"
    if (e.tipo === "op" && e.ops.every(o => typeof o[0] === "string")) return "string"
    return "var"
}

// Source of the QtObject with every property and one change handler each (to save)
function codigoQml() {
    let s = "import QtQuick\nQtObject {\n    signal cambio(string k)\n"
    for (const e of E) {
        s += "    property " + tipoQml(e) + " " + e.k + ": " + JSON.stringify(e.def) + "\n"
        s += "    on" + e.k.charAt(0).toUpperCase() + e.k.slice(1) + "Changed: cambio(\"" + e.k + "\")\n"
    }
    return s + "}\n"
}

// What can be shared in a profile/preset (never personal settings)
function compartibles() { return E.filter(e => e.comp !== false).map(e => e.k) }

// Human-readable value (for the Centre and the CLI)
function etiqueta(k, v) {
    const e = porClave[k]; if (!e) return String(v)
    if (e.tipo === "si") return v ? "Sí" : "No"
    if (e.tipo === "op") { const o = e.ops.find(o => o[0] === v); return o ? o[1] : String(v) }
    if (e.tipo === "num") {
        if (e.cero && Number(v) === 0) return e.cero        // ("Nunca", "Libre"… instead of "0 min", "0 px")
        if (e.unidad === "%") return Math.round(v * 100) + " %"
        // "5000 ms" → "5 s", "1500 ms" → "1,5 s" (under 1 s it stays in ms)
        if (e.unidad === "ms" && v >= 1000) return (Math.round(v / 100) / 10).toString().replace(".", ",") + " s"
        const n = Math.abs(v - Math.round(v)) < 1e-9 ? String(Math.round(v)) : v.toFixed(2).replace(/0+$/, "").replace(".", ",")
        return n + (e.unidad ? (e.unidad === "x" ? "×" : " " + e.unidad) : "")
    }
    if (Array.isArray(v)) return v.length === 1 ? "1 elemento" : v.length + " elementos"     // lists: a count, not "[object Object],[object Object]…"
    if (v && typeof v === "object") return JSON.stringify(v)
    return String(v)
}
