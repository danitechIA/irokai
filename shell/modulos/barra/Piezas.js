.pragma library
// Catálogo de piezas de la barra (Centro → Barra y dock → Piezas). La barra las pinta en el orden de Ajustes.a.barraPiezas.
// clave: [icono, nombre, explicación]
const catalogo = {
    logo:          ["󰀄", "Sello", "Abre el Centro (clic derecho: rueda)"],
    app:           ["󰣆", "App activa", "Nombre, título o icono de la ventana activa"],
    escritorios:   ["󰕰", "Escritorios", "Puntos, números o kanji"],
    musica:        ["󰝚", "Lo que suena", "Clic: pausa · en el título: Hoy"],
    lanzador:      ["󰀻", "Apps", "Abre el buscador de apps"],
    bandeja:       ["󰀻", "Bandeja", "Iconos de las apps en segundo plano"],
    privacidad:    ["󰍬", "Privacidad", "Avisa si se usa el micrófono o se graba la pantalla"],
    tiempo:        ["󰖐", "Tiempo", "Temperatura e icono"],
    cpu:           ["󰍛", "CPU", "Uso del procesador"],
    ram:           ["󰘚", "Memoria", "Uso de la RAM"],
    red:           ["󰛳", "Red", "Velocidad de bajada y subida"],
    temperatura:   ["󰔏", "Temperatura", "Del procesador"],
    luz:           ["󰖔", "Luz nocturna", "Encender o apagar"],
    captura:       ["󰹑", "Captura", "Captura de una zona"],
    notificaciones:["󰂚", "Avisos", "Campana con los avisos sin leer"],
    teclado:       ["󰌌", "Teclado", "Distribución del teclado; clic: la siguiente"],
    microfono:     ["󰍬", "Micrófono", "Clic: silenciar · rueda: volumen"],
    sistema:       ["󰒓", "Estado", "Red, Bluetooth, volumen y batería; abre los ajustes rápidos"],
    reloj:         ["󰥔", "Fecha y hora", "Clic: Hoy · clic derecho: avisos"],
    apagar:        ["󰐥", "Apagar", "Menú de apagado"],
    orden:         ["󰆍", "Orden propia", "Lo que escriba una orden tuya (Centro → Barra y dock → Pieza «Orden propia»)"],
    visualizador:  ["󰝚", "Visualizador", "Barras de la música que suena, dentro de la barra"],
    isla:          ["󰽥", "Isla de música", "Carátula y título; al pasar el ratón crece con los controles"],
    separador:     ["󰇝", "Separador", "Una línea fina"]
}
const defecto = { izq: ["logo", "app", "escritorios", "musica"], centro: [], der: ["privacidad", "bandeja", "sistema", "reloj"] }
// Forma de la barra (barraCara): «auto» sigue al interruptor antiguo «Barra en islas» (barraFlotante)
function cara(a) { const c = a ? a.barraCara : ""; return c && c !== "auto" ? c : (a && a.barraFlotante ? "islas" : "menus") }
function flota(c) { return c === "islas" || c === "pildoras" }   // separada del borde (con hueco alrededor)
function nombre(k) { return (catalogo[k] || ["", k])[1] }
