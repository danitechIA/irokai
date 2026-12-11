.pragma library
// Bar piece catalogue (Centre → Bar and dock → Pieces). The bar draws them in the order of Ajustes.a.barraPiezas.
// key: [icon, name, description]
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
    gpu:           ["󰢮", "Gráfica", "Uso de la gráfica que dibuja el escritorio"],
    disco:         ["󰋊", "Disco", "Espacio ocupado del disco del sistema"],
    bateria:       ["󰁹", "Batería", "Porcentaje en una pastilla (solo en portátiles)"],
    grabar:        ["󰑋", "Grabar", "Graba la pantalla; mientras graba, punto rojo y el tiempo (clic: parar)"],
    anotar:        ["󰏫", "Dibujar", "Dibujar sobre la pantalla"],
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
// Bar shape (barraCara): "auto" follows the old "Barra en islas" switch (barraFlotante)
function cara(a) { const c = a ? a.barraCara : ""; return c && c !== "auto" ? c : (a && a.barraFlotante ? "islas" : "menus") }
function flota(c) { return c === "islas" || c === "pildoras" }   // detached from the edge (with a gap around it)
function nombre(k) { return (catalogo[k] || ["", k])[1] }
