.pragma library
.import "../../nucleo/Esquema.js" as Esq
.import "../barra/Piezas.js" as Piezas
.import "../widgets/Catalogo.js" as Cat
.import "../../nucleo/Looks.js" as Looks
.import "../../nucleo/Ejemplos.js" as Ejemplos
// Every row in the Centre, by tab and section. Each row: {p, s, i, t, sub, tipo, …}
// tipo "interruptor": valor (bool), cambiar(v) · "opciones": opciones[], valores[], valor, cambiar(v)
// "boton": texto, hacer() · "mosaico" (Home only): hacer(), activo, atajo
// Centre search: every word has to appear in the row's title, description, section, tab, options
// or keywords. Some words also match through synonyms (what people actually type).
const SINONIMOS = { transparencia: ["opacidad", "cristal"], transparente: ["opacidad", "cristal"], tema: ["estetica", "claro", "oscuro"],
    internet: ["wifi", "red"], sonido: ["volumen", "sonidos"], pantalla: ["monitor", "pantalla"], letra: ["fuente", "letra"],
    apagar: ["apagar", "suspender", "bloquear"], teclas: ["atajos", "teclas"], color: ["color", "colores", "acento", "paleta"],
    hot: ["esquinas"], corner: ["esquinas"], corners: ["esquinas"], esquina: ["esquinas"], rincon: ["esquinas"],
    // what people type that isn't there verbatim (checked by dev/ci/pruebas/centro_filas.js)
    fuente: ["letra"], tipografia: ["letra"], usuario: ["foto y nombre", "cuenta"], blur: ["desenfoque", "cristal"],
    horas: ["hora"], "24": ["formato de la hora"], "12": ["formato de la hora"], version: ["actualizaciones", "canal"], deshacer: ["deshace"],
    multimonitor: ["pantallas", "externa"], segundo: ["externa", "externo", "pantallas"], proyector: ["pantallas", "espejo", "proyector"],
    japones: ["japones"], ime: ["japones"],
    automatico: ["arranque"], inicio: ["inicio", "arranque"], idioma: ["idioma", "teclado"], distribucion: ["teclado"], clima: ["tiempo"], bateria: ["bateria", "carga"], carga: ["carga", "bateria"], touchpad: ["touchpad", "raton"], cursor: ["puntero", "raton"], mouse: ["raton"], velocidad: ["velocidad"], layout: ["teclado"], ingles: ["teclado"], del: ["de"], resolucion: ["pantallas", "frecuencia", "tamano"], escala: ["tamano en"], video: ["animado"],
    seguridad: ["restauracion"], backup: ["restauracion"], ayuda: ["soporte", "guia", "comunidad"], discord: ["comunidad"], comunidad: ["comunidad"],
    firefox: ["navegador"], chrome: ["navegador"], brave: ["navegador"], kitty: ["terminal"], vscode: ["vs code"],
    wallpaper: ["fondo"], theme: ["estetica"], settings: ["ajustes"], lock: ["bloque"], screen: ["pantalla"], sleep: ["suspend"], user: ["usuario"], profile: ["usuario", "perfil"], photo: ["foto"] }
function plano(x) { return String(x).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }
// tr: the translator (Idioma.t), so a search finds a row by its Spanish and by its translated text
function coincide(f, q, tr) {
    const v = [f.t, f.sub, f.s].concat(f.opciones || [])
    const t = plano((tr ? v.map(tr).join(" ") + " " : "") + f.t + " " + f.sub + " " + f.s + " " + f.p + " " + (f.opciones || []).join(" ") + " " + (f.kw || ""))
    return plano(q).split(/\s+/).filter(x => x).every(x => t.indexOf(x) >= 0 || (SINONIMOS[x] || []).some(y => t.indexOf(y) >= 0))
}

// Best first: the row NAMED like the search, then the ones whose name starts with it, has a word starting with it, or
// contains it; then by section; last, those that only mention it in the description (searching "Ciudad" gave two others first)
function puesto(f, q, tr) {
    const mejor = (t) => { const x = plano(t); return x === q ? 0 : x.indexOf(q) === 0 ? 1 : (" " + x).indexOf(" " + q) >= 0 ? 2 : x.indexOf(q) >= 0 ? 3 : 9 }
    const t = Math.min(mejor(f.t), tr ? mejor(tr(f.t)) : 9)
    return t < 9 ? t : Math.min(mejor(f.s), tr ? mejor(tr(f.s)) : 9) < 9 ? 4 : 5
}
function busqueda(filas, q, tr) {
    q = plano(q).trim()
    return filas.filter(f => coincide(f, q, tr)).map((f, i) => [puesto(f, q, tr), i, f]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).map(x => x[2])
}

const PREDETERMINADAS = { navegador: ["󰖟", "Enlaces y páginas web", "Tu navegador", "navegador web"], correo: ["󰇮", "Correo", "Al pulsar una dirección de correo", "email mail"],
    archivos: ["󰉋", "Carpetas", "El explorador de archivos", "archivos explorador"], texto: ["󰈙", "Texto", "Notas, registros, .md, .json…", "editor"], imagenes: ["󰋩", "Imágenes", "Fotos y capturas", "visor fotos"],
    video: ["󰕧", "Vídeos", "", "reproductor peliculas"], musica: ["󰝚", "Música", "Archivos de sonido", "audio reproductor"], pdf: ["󰈦", "PDF", "", "documentos lector"],
    terminal: ["󰆍", "Terminal", "La de Super+Enter y la que usa Irokai", "consola kitty foot alacritty ghostty konsole"] }

// a new desktop never lands on top of one you already have: "trabajo" → "trabajo 2"
function nombreLibre(n, hay) { const l = (hay || []).map(x => x.toLowerCase()); let r = n.trim(); for (let i = 2; l.indexOf(r.toLowerCase()) >= 0; i++) r = n.trim().slice(0, 28) + " " + i; return r }
function filas(C, A, P, S) {
    const c = C.c, x = C.x, d = C.d
    const aj = (k) => (v) => C.ajuste(k, v)
    const si = (v) => v === "si"
    const sino = (k) => (v) => C.ajuste(k, v ? "si" : "no")
    const r = []
    const add = (p, s, i, t, sub, extra) => r.push(Object.assign({ p: p, s: s, i: i, t: t, sub: sub || "" }, extra))

    // ── Home ──
    const m = (s, i, t, sub, hacer, atajo, activo, kw) => add("inicio", s, i, t, sub, { tipo: "mosaico", hacer: hacer, atajo: atajo || "", activo: !!activo, kw: kw || "" })
    m("ASPECTO 美", "󰸉", "Fondos", "Elegir fondo", () => P.panel("fondos"), "Super+N")
    m("ASPECTO 美", "󰏘", "Colores", "Paletas y crear la tuya", () => P.irA("apariencia"), "", false, "colores paleta tema")
    m("ASPECTO 美", d.claro ? "󰖙" : "󰖔", "Claro / oscuro", d.claro ? "Ahora: claro" : "Ahora: oscuro", () => C.orden(["tema", "alternar"]), "Super+Alt+T", d.claro, "tema modo oscuro claro noche dia")
    m("ASPECTO 美", "󰕮", "Widgets", "Reloj, tiempo, música…", () => P.irA("widgets"), "Super+⇧+E")
    m("ASPECTO 美", "󰓜", "Tienda", "Escritorios de la comunidad", () => P.irA("tienda"))
    m("APPS A JUEGO 連", "󰨞", "VS Code", "Configurado y a juego", () => P.terminal(["vscode"]))
    m("APPS A JUEGO 連", "󰓇", "Spotify", "Spicetify · lee el aviso", () => P.terminal(["spotify-tema", "activar"]))
    m("APPS A JUEGO 連", "󰙯", "Discord", "Vesktop · lee el aviso", () => P.terminal(["discord", "activar"]))
    m("APPS A JUEGO 連", "󰀻", "Estado", "Qué apps están a juego", () => P.ver("Apps a juego", ["apps"]))
    m("HERRAMIENTAS 道", "󰹑", "Captura", "De una zona", () => P.ejecutar(["sh", "-c", "sleep 0.4; exec \"$0\" ipc captura editar", S.Irokai.bin], true), "Super+⇧+S")
    m("HERRAMIENTAS 道", d.grabando ? "󰓛" : "󰑋", d.grabando ? "Parar grabación" : "Grabar pantalla", "Con sonido", () => P.irokai(["grabar"], true), "Super+Alt+R", d.grabando)
    m("HERRAMIENTAS 道", "󰊄", "Copiar texto", "De la pantalla (OCR)", () => P.ejecutar(["sh", "-c", "sleep 0.4; exec \"$0\" texto", S.Irokai.bin], true), "Super+⇧+T")
    m("HERRAMIENTAS 道", "󰈊", "Cuentagotas", "Copiar un color", () => P.ejecutar([S.Irokai.bin, "color"], true), "Super+P")
    m("HERRAMIENTAS 道", "󰏬", "Anotar", "Dibujar encima de la pantalla", () => P.panel("anotar"), "Super+⇧+A")
    m("HERRAMIENTAS 道", "󰐯", "Presentación", S.Pantalla.presentando ? "Activa: sin avisos ni widgets" : "Sin avisos, sin widgets, sin apagarse",
      () => S.Pantalla.presentar(!S.Pantalla.presentando), "", S.Pantalla.presentando)
    m("HERRAMIENTAS 道", "󰔛", "Temporizador", S.Temporizadores && S.Temporizadores.lista.length ? S.Temporizadores.lista.length + " en marcha" : "O una alarma, desde el lanzador",
      () => P.panel("lanzador", "temporizador "), "", false, "temporizador alarma cuenta atras cronometro recordatorio")
    m("HERRAMIENTAS 道", "󰓾", "Enfoque", "Rondas, tareas y cronómetro", () => P.panel("enfoque"), "Super+⇧+O", false, "enfoque concentracion pomodoro cronometro tareas trabajar estudiar")
    m("HERRAMIENTAS 道", "󰍛", "Monitor", "Rendimiento y procesos", () => P.panel("sistema"), "Ctrl+⇧+Esc")
    m("HERRAMIENTAS 道", "󰅌", "Portapapeles", "Historial con imágenes", () => P.panel("lanzador", ":"), "Super+V")
    m("HERRAMIENTAS 道", "󰕰", "Vista general", "Ventanas y escritorios", () => P.panel("vista"), "Super+º")
    m("HERRAMIENTAS 道", "󰌌", "Atajos", "Todas las teclas", () => P.panel("atajos"), "Super+H")
    m("SISTEMA 整", "󰖩", "Wi-Fi y Bluetooth", "Redes y dispositivos", () => P.panel("rapidos", "wifi"), "", false, "wifi red internet bluetooth auriculares conexion")
    m("SISTEMA 整", "󰃠", "Brillo y teclado", "Pantalla y luz del teclado", () => P.panel("rapidos"), "", false, "brillo pantalla luz teclado retroiluminacion volumen sonido")
    m("SISTEMA 整", "󰚰", "Actualizar", "Sistema e Irokai", () => P.terminal(["actualizar"]), "Super+⇧+U")
    m("SISTEMA 整", "󰒡", "Diagnóstico", "Revisa que todo vaya bien", () => P.ver("Diagnóstico", ["diagnostico"]))
    m("SISTEMA 整", "󰊗", "Pack de juegos", "Steam, Lutris, Heroic, MangoHud…", () => P.irokai(["juegos", "instalar"], true))
    m("SISTEMA 整", "󰙴", "Bienvenida", "Los primeros pasos otra vez", () => P.irA("bienvenida"))
    m("SISTEMA 整", "󰃢", "Limpiar", "Cachés y restos", () => P.terminal(["limpiar"]))
    m("SISTEMA 整", "󰋗", "Guía", "Aprende a usarlo", () => P.irokai(["guia"], true), "Super+Alt+G")
    m("SISTEMA 整", "󰙯", "Comunidad", "Únete al Discord de Irokai", () => P.irokai(["comunidad"], true), "", false, "discord comunidad ayuda chat servidor unirse")
    m("SISTEMA 整", "󰁯", "Restauración", "Copias del sistema", () => P.ejecutar(["sh", "-c", "btrfs-assistant-launcher || btrfs-assistant"], true))
    m("SISTEMA 整", "󰆓", "Perfiles", "Guarda y recupera tu look", () => P.irA("perfiles"))

    // ── One-tap looks (Design, top): they change the whole appearance; Ctrl+Z undoes it ──
    // (the "ref-…" ones go separately, under "Más estilos", to try them one after another)
    for (const l of Looks.lista.filter(l => l[0].indexOf("ref-") !== 0))
        add("diseno", "LOOKS DE UN TOQUE · CTRL+Z DESHACE", ({ muelle: "󰞍", islas: "󰡉", ventanas: "󰖯", minimal: "󰘕", kanji: "󰀄", cristal: "󰂵", obsidiana: "󰆧", terminal: "󰆍", zen: "󰌪", juego: "󰊗", revista: "󰃶", papel: "󰠮", nube: "󰖐", estudio: "󰕰", orbita: "󰽥", galeria: "󰉏" })[l[0]] || "󰏘", l[1], l[2], { tipo: "mosaico", activo: A.a.look === l[0], atajo: "", dosLineas: true, mini: { aj: l[4], colores: l[3], widgets: [] }, hacer: () => A.ponerLook(l[0]) })

    // ── More styles: the look and, if it has one, its example desktop (widgets and colour scheme) ──
    for (const l of Looks.lista.filter(l => l[0].indexOf("ref-") === 0)) {
        const ej = Ejemplos.buscar(l[0])
        add("diseno", "MÁS ESTILOS · CTRL+Z DESHACE", ej ? ej[3] : "󰍹", l[1], l[2], { tipo: "mosaico", activo: A.a.look === l[0], atajo: "", dosLineas: true,
            mini: { aj: l[4], colores: l[3], widgets: ej ? ej[6] : [] }, hacer: () => {
                if (ej) { S.Perfiles.poner(ej[0]); return }
                // no desktop of its own ("Riel", "Pastillas", "Tareas", "Muesca"): a clean one, like the original (Ctrl+Z brings yours back)
                S.Perfiles.lookSolo(l[0])
            } })
    }

    // advanced rows per tab (see "av" in Esquema.js): counted to label each tab's «Más opciones» switch
    const avanzadas = {}
    // ── Rows generated from the schema (Esquema.js): Bar and dock, Design, Motion, Notifications, Display ──
    for (const e of Esq.lista()) {
        if (e.k === "fondoTransicion") add(e.p, e.s, "󰸉", "Así cambia tu fondo", "", { tipo: "muestraFondo", kw: "transicion animacion vista previa muestra cambio de fondo" })
        if (e.tipo === "dato" || e.oculto || !e.p) continue
        if (e.mostrarSi && !e.mostrarSi(A.a)) continue      // (e.g. the night light hours with "del atardecer al amanecer")
        const base = { clave: e.k, valor: A.a[e.k], cambiar: (v) => A.fijar(e.k, v), av: !!e.av }
        if (e.av) avanzadas[e.p] = (avanzadas[e.p] || 0) + 1
        if (e.tipo === "si") add(e.p, e.s, e.i, e.t, e.sub, Object.assign(base, { tipo: "interruptor" }))
        else if (e.tipo === "op") add(e.p, e.s, e.i, e.t, e.sub, Object.assign(base, { tipo: "opciones", opciones: e.ops.map(o => o[1]), valores: e.ops.map(o => o[0]) }))
        else if (e.tipo === "num") add(e.p, e.s, e.i, e.t, e.sub, Object.assign(base, { tipo: "numero", min: e.min, max: e.max, paso: e.paso, etiqueta: Esq.etiqueta(e.k, A.a[e.k]) }))
        else add(e.p, e.s, e.i, e.t, e.sub, Object.assign(base, { tipo: "texto", nota: e.def ? String(e.def) : "Automático" }))
    }
    // ── Bar pieces (and the second bar's, if any): each can be moved, switched to another area, removed or added ──
    const zonas = [["izq", "Izquierda"], ["centro", "Centro"], ["der", "Derecha"]]
    const piezasBarra = (clave, pre) => {
    const bp = A.a[clave] || Piezas.defecto
    const piezasDe = (z) => (Array.isArray(bp[z]) ? bp[z] : []).slice()
    const guardarPiezas = (z, l, z2, l2) => { const n = { izq: piezasDe("izq"), centro: piezasDe("centro"), der: piezasDe("der") }; n[z] = l; if (z2) n[z2] = l2; A.a[clave] = n }
    for (const [z, zn] of zonas) {
        const l = piezasDe(z)
        if (l.length === 0) add("barra", pre + "PIEZAS: " + zn.toUpperCase(), "󰘷", "Vacía", "Añade piezas abajo", { tipo: "boton", texto: "—", hacer: () => {} })
        l.forEach((k, i) => {
            const c = Piezas.catalogo[k] || ["󰘷", k, ""]
            const otra = z === "izq" ? ["centro", "→ Centro"] : z === "der" ? ["centro", "← Centro"] : ["der", "→ Derecha"]
            add("barra", pre + "PIEZAS: " + zn.toUpperCase(), c[0], c[1], c[2], { tipo: "botones", botones: [
                ["◀", () => { if (i > 0) { const n = l.slice(); n.splice(i - 1, 0, n.splice(i, 1)[0]); guardarPiezas(z, n) } }],
                ["▶", () => { if (i < l.length - 1) { const n = l.slice(); n.splice(i + 1, 0, n.splice(i, 1)[0]); guardarPiezas(z, n) } }],
                [otra[1], () => { const n = l.slice(); n.splice(i, 1); const m = piezasDe(otra[0]); m.push(k); guardarPiezas(z, n, otra[0], m) }],
                ["Quitar", () => { const n = l.slice(); n.splice(i, 1); guardarPiezas(z, n) }]] })
        })
    }
    const puestas = [].concat(piezasDe("izq"), piezasDe("centro"), piezasDe("der"))
    for (const k in Piezas.catalogo) {
        if (k !== "separador" && puestas.indexOf(k) >= 0) continue
        const c = Piezas.catalogo[k]
        add("barra", pre + "AÑADIR A LA BARRA", c[0], c[1], c[2], { tipo: "botones", botones: zonas.map(([z, zn]) => [zn, () => { const n = piezasDe(z); n.push(k); guardarPiezas(z, n) }]) })
    }
    }
    // ── Apps in the dock: add, reorder and remove without right-clicking the dock ──
    if (A.a.dockVisible) {
        const fij = A.a.dockFijados || []
        fij.forEach((id, n) => {
            add("barra", "APPS DEL DOCK", "󰀻", S.Apps.nombre(id), n === 0 ? "La primera del dock" : "",
                { tipo: "botones", botones: [["←", () => S.Dock.mover(id, -1)], ["→", () => S.Dock.mover(id, 1)], ["Quitar", () => S.Dock.alternarFijada(id)]] })
        })
        add("barra", "APPS DEL DOCK", "󰐕", "Añadir una app al dock", "Escribe su nombre y pulsa Enter (por ejemplo: Spotify)",
            { tipo: "texto", valor: "", nota: "Nombre de la app", cambiar: (v) => {
                if (!v) return; const a = S.Apps.buscar(v)[0]
                if (a && fij.indexOf(a.id) < 0) S.Dock.alternarFijada(a.id) } })
    }
    if (Esq.barraConPiezas(A.a)) {
        piezasBarra("barraPiezas", "")
        if (A.a.barra2Activa) {
            piezasBarra("barra2Piezas", "SEGUNDA BARRA · ")
            add("barra", "SEGUNDA BARRA · AÑADIR A LA BARRA", "󰑐", "Piezas como venían", "", { tipo: "boton", texto: "Restablecer", hacer: () => A.restablecer("barra2Piezas") })
        }
        add("barra", "AÑADIR A LA BARRA", "󰑐", "Piezas como venían", "", { tipo: "boton", texto: "Restablecer", hacer: () => A.restablecer("barraPiezas") })
    } else {
        // a shape with its own design (or the side bar) has fixed pieces, so they aren't listed here
        const forma = Esq.barraLateral(A.a) ? "lateral" : "«" + Esq.etiqueta("barraCara", A.a.barraCara) + "»"
        add("barra", "PIEZAS", "󰘷", "Elegir las piezas de la barra", "Tu barra " + forma + " trae sus piezas fijas. La hora, la fecha y el tamaño del texto sí se cambian arriba",
            { tipo: "boton", texto: "Usar la barra de piezas", hacer: () => { if (Esq.barraLateral(A.a)) A.fijar("barraPosicion", "arriba"); A.fijar("barraCara", "menus") } })
    }

    // ── Quick settings buttons: which ones and in what order ──
    const RB = { luz: ["󰖔", "Luz nocturna"], cafeina: ["󰅶", "Cafeína"], juego: ["󰊗", "Modo juego"], ahorro: ["󰌪", "Ahorro"], captura: ["󰄀", "Captura"],
        fondos: ["󰸉", "Fondos"], grabar: ["󰑋", "Grabar pantalla"], tema: ["󰔎", "Claro/oscuro"], color: ["󰈊", "Cuentagotas"], portapapeles: ["󰅌", "Portapapeles"],
        widgets: ["󰕮", "Mover widgets"], look: ["󰏘", "Siguiente look"], monitor: ["󰍛", "Monitor"], bloquear: ["󰌾", "Bloquear"], presentacion: ["󰐯", "Presentación"] }
    const rb = (A.a.rapidosBotones || []).filter(b => RB[b])
    // only the "Panel" shape has these buttons; the others have their own fixed set
    if ((A.a.rapidosCara || "panel") !== "panel")
        add("barra", "AJUSTES RÁPIDOS: BOTONES", "󰕰", "Elegir los botones", "Tus Ajustes rápidos «" + A.a.rapidosCara + "» traen sus botones fijos; con la forma «Panel» los eliges tú",
            { tipo: "boton", texto: "Usar la forma «Panel»", hacer: () => { A.a.rapidosCara = "panel" } })
    else rb.forEach((b, i) => add("barra", "AJUSTES RÁPIDOS: BOTONES", RB[b][0], RB[b][1], i < 2 ? "Junto a «No molestar»" : "", { tipo: "botones", botones: [
        ["◀", () => { if (i > 0) { const n = rb.slice(); n.splice(i - 1, 0, n.splice(i, 1)[0]); A.a.rapidosBotones = n } }],
        ["▶", () => { if (i < rb.length - 1) { const n = rb.slice(); n.splice(i + 1, 0, n.splice(i, 1)[0]); A.a.rapidosBotones = n } }],
        ["Quitar", () => { const n = rb.slice(); n.splice(i, 1); A.a.rapidosBotones = n }]] }))
    if ((A.a.rapidosCara || "panel") === "panel") for (const b in RB) if (rb.indexOf(b) < 0)
        add("barra", "AJUSTES RÁPIDOS: AÑADIR BOTÓN", RB[b][0], RB[b][1], "", { tipo: "boton", texto: "Añadir", hacer: () => { A.a.rapidosBotones = rb.concat([b]) } })

    if (A.a.usoActivo) {
        add("pantalla", "TIEMPO DE PANTALLA", "󰔟", "Tu semana", "", { tipo: "uso", kw: "uso horas estadisticas" })
        add("pantalla", "TIEMPO DE PANTALLA", "󰆴", "Borrar lo contado", "Se pierde el registro de los 14 días", { tipo: "boton", texto: "Borrar", hacer: () => S.Uso.borrar() })
    }

    JSON.parse((S.Notificaciones || {}).appsConocidas || "[]").forEach((app, i) =>
        add("avisos", "POR APP", "󰀻", app || "Otras", i ? "" : "Siempre: también con No molestar · Al historial: sin salir en pantalla · Nunca: ni se guarda", { app: app, tipo: "opciones", kw: "silenciar callar app avisos reglas no molestar",
            opciones: ["Siempre", "Normal", "Al historial", "Nunca"], valores: ["siempre", "normal", "callada", "nunca"], valor: S.Notificaciones.regla(app), cambiar: (v) => S.Notificaciones.ponerRegla(app, v) }))

    for (const pg of ["barra", "diseno", "movimiento", "avisos", "pantalla"])
        add(pg, "VOLVER A COMO VENÍA", "󰑐", "Restablecer esta página", "Solo esta página; lo demás se queda igual", { tipo: "boton", texto: "Restablecer", hacer: () => A.restablecerPestana(pg) })

    // ── Colours and wallpaper (from the Irokai colour scheme) ──
    const ap = (s, i, t, sub, extra) => add("apariencia", s, i, t, sub, extra)
    // ── Palette editor: at the very top while editing (EditorColores.qml), nothing else in the way ──
    if (d.editando && d.borrador)
        ap("CREANDO TU PALETA", "󰏘", "Editor", "", { tipo: "editorColores", roles: d.borrador, kw: "editor paleta colores crear",
            aplicar: (p) => C.orden(["paleta", "editar", "poner"].concat(p)),
            cuentagotas: (k) => P.ejecutar(["sh", "-c", "c=$(\"$0\" color ver) && [ -n \"$c\" ] && exec \"$0\" paleta editar poner \"$1\" \"$c\"", S.Irokai.bin, k], false),
            guardar: (n) => C.orden(["paleta", "editar", "guardar", n]),
            descartar: () => C.orden(["paleta", "editar", "cancelar"]),
            retocar: (c) => C.orden(c === "sorprendeme" ? ["paleta", "editar", "sorprendeme"] : ["paleta", "editar", "retocar", c]) })
    // ── Colour palettes: apart from the look (a look only changes shape); "Del fondo" = the wallpaper's, as always ──
    const pals = d.paletas || [], pElegida = d.paleta || "fondo"
    if (!d.editando)
        ap("COLORES · SE QUEDAN AUNQUE CAMBIES DE FONDO · CTRL+Z DESHACE", "󰐕", "Crear la tuya", "Elige tus colores; se ve en vivo", { tipo: "mosaico", activo: false, atajo: "", dosLineas: true,
           kw: "crear paleta colores editor", hacer: () => C.orden(["paleta", "editar", "empezar", pElegida]) })
    if (!d.editando) for (const q of pals)
        ap(q[2] === "tuya" ? "TUS COLORES" : "COLORES · SE QUEDAN AUNQUE CAMBIES DE FONDO · CTRL+Z DESHACE", q[0] === "fondo" ? "󰸉" : "󰏘", q[1],
           q[0] === "fondo" ? "Cada fondo trae los suyos" : "",
           { tipo: "mosaico", activo: pElegida === q[0], atajo: "", dosLineas: true, kw: "paleta colores tema " + q[0],
             muestras: (q[6] || "").split(",").filter(Boolean),
             hacer: () => C.ponerPaleta(q[0]) })
    // while editing, only the editor: nothing to scroll past
    const apN = (...a) => { if (!d.editando) ap(...a) }
    // your palettes: edit, share (file in your home folder, path copied) or delete
    for (const q of pals.filter(q => q[2] === "tuya"))
        apN("TUS COLORES · GESTIONAR", "󰏘", q[1], "", { tipo: "botones", botones: [
            ["Editar", () => C.orden(["paleta", "editar", "empezar", q[0]])],
            ["Compartir", () => P.ejecutar(["sh", "-c", "f=$(\"$0\" paleta exportar \"$1\") && printf 'file://%s' \"$f\" | wl-copy --type text/uri-list && notify-send -a Irokai 'Paleta lista para compartir' \"$f (copiada: pégala en un chat)\"", S.Irokai.bin, q[0]], false)],
            ["Borrar", () => C.orden(["paleta", "borrar", q[0]])]] })
    apN("TUS COLORES", "󰋺", "Importar una paleta", "Ruta de un archivo .irokai-colores que te han pasado", { tipo: "texto", valor: "", nota: "~/Descargas/paleta.irokai-colores",
        cambiar: (v) => { const r = ("" + v).trim(); if (r) C.orden(["paleta", "importar", r]) } })
    // colour zone: the terminal with a palette of its own
    const otras = pals.filter(q => q[0] !== "fondo")
    apN("POR ZONAS", "󰆍", "Colores de la terminal", "Como el escritorio u otra paleta solo para la terminal", { tipo: "opciones",
        opciones: ["Como el escritorio"].concat(otras.map(q => q[1])), valores: ["igual"].concat(otras.map(q => q[0])), valor: d.paletaTerminal || "igual",
        kw: "terminal kitty zona colores", cambiar: (v) => C.orden(["paleta", "terminal", v]) })
    apN("TUS COLORES", "󰔟", "Cambiar de colores solo", "Pasa a otra paleta cada cierto tiempo, para no cansarte", { tipo: "opciones",
        opciones: ["No", "Cada hora", "Cada 3 h", "Cada día"], valores: ["no", "hora", "3h", "dia"], valor: d.rotarCada || "no",
        kw: "rotar rotación cambiar colores automático", cambiar: (v) => C.orden(["paleta", "cada", v]) })
    apN("TUS COLORES", "󰑓", "Otra paleta", "Pasa a la siguiente (tus favoritas o todas)", { tipo: "boton", texto: "Cambiar", hacer: () => C.orden(["paleta", "rotar"]) })
    // light/dark and "colours from each wallpaper" here as well (otherwise the page had only 3 rows)
    apN("MÁS AJUSTES DE COLOR", d.claro ? "󰖙" : "󰖔", "Modo", "Claro u oscuro (Super+Alt+T)", { tipo: "opciones", opciones: ["Oscuro", "Claro"], valores: ["oscuro", "claro"],
        valor: d.claro ? "claro" : "oscuro", cambiar: (v) => C.orden(["tema", v]) })
    apN("MÁS AJUSTES DE COLOR", "󰸉", "Colores de cada fondo", "Al cambiar de fondo, los colores salen de la imagen", { tipo: "interruptor", valor: si(c.PALETA_POR_FONDO), cambiar: sino("PALETA_POR_FONDO") })
    apN("MÁS AJUSTES DE COLOR", "󰏘", "Intensidad de los colores", "", { tipo: "opciones", opciones: ["Suaves", "Del fondo", "Vivos", "Muy vivos"], valores: ["suave", "normal", "viva", "intensa"], valor: x.COLORES_INTENSIDAD, cambiar: aj("COLORES_INTENSIDAD") })
    apN("MÁS AJUSTES DE COLOR", "󰉦", "Color principal", "", { tipo: "opciones", opciones: ["Primario", "Secundario", "Terciario"], valores: ["primary", "secondary", "tertiary"], valor: x.COLORES_ACENTO, cambiar: aj("COLORES_ACENTO") })
    apN("MÁS AJUSTES DE COLOR", "󰌾", "Bloquear colores", "Los de ahora, aunque cambie el fondo", { tipo: "interruptor", valor: si(x.COLORES_FIJOS), cambiar: sino("COLORES_FIJOS") })
    add("movimiento", "GENERAL", "󰘝", "Reducir animaciones", "Accesibilidad: casi sin movimiento en todo", { tipo: "interruptor", valor: si(x.REDUCIR_ANIM), cambiar: sino("REDUCIR_ANIM") })

    // ── Settings (Irokai's) ──
    const a = (s, i, t, sub, extra) => add("ajustes", s, i, t, sub, extra)
    // what only Irokai on Hyprland can change isn't offered on other compositors; mouse and keyboard, also on sway and niri
    const aH = P.hyprland ? a : () => {}, aE = P.entrada ? a : () => {}
    const pa = d.pantallas || {}
    a("APPS", "󰖟", "App de Super+W", "El navegador u otra app", { tipo: "boton", texto: "Elegir", hacer: () => P.terminal(["app-rapida"]) })
    aE("PANTALLAS", "󰍹", "Qué pantallas usar", "", { tipo: "opciones", opciones: ["Solo la externa", "Solo el portátil", "Las dos"].concat(P.hyprland ? ["Duplicar (espejo)"] : []), valores: ["externa", "portatil", "ambas"].concat(P.hyprland ? ["espejo"] : []), valor: pa.modo, cambiar: (v) => C.orden(["pantallas", v]) })
    aE("PANTALLAS", "󰁔", "Dónde está la externa", "", { tipo: "opciones", opciones: ["Izquierda", "Derecha", "Arriba", "Abajo"], valores: ["izquierda", "derecha", "arriba", "abajo"], valor: pa.pos, cambiar: aj("PANTALLA_POS") })
    // only the rates your display supports (a fixed list of 7 offered "120" or "165" on a 60/144 Hz screen)
    const hzs = String(d.hzs || "").split(",").filter(h => /^\d+$/.test(h))
    const hzLista = ["max"].concat(hzs.length ? hzs : ["60", "75", "100", "120", "144", "165"])
    if (d.hz && hzLista.indexOf(String(d.hz)) < 0) hzLista.push(String(d.hz))
    aE("PANTALLAS", "󰊓", "Frecuencia de la pantalla", "", { tipo: "opciones", opciones: hzLista.map(h => h === "max" ? "Máxima" : h + " Hz"), valores: hzLista, valor: d.hz, cambiar: aj("hz") })
    aE("PANTALLAS", "󰍉", "Tamaño en el portátil", "", { tipo: "opciones", opciones: ["Automático", "100 %", "125 %", "150 %", "200 %"], valores: ["auto", "1", "1.25", "1.5", "2"], valor: c.ESCALA_PORTATIL || "auto", cambiar: aj("ESCALA_PORTATIL") })
    aE("PANTALLAS", "󰍉", "Tamaño en la externa", "", { tipo: "opciones", opciones: ["Automático", "100 %", "125 %", "150 %", "200 %"], valores: ["auto", "1", "1.25", "1.5", "2"], valor: c.ESCALA_EXTERNA || "auto", cambiar: aj("ESCALA_EXTERNA") })
    // (these three were only reachable through shortcuts or the terminal)
    a("ASPECTO", "󰕧", "Fondo animado", "Un vídeo en bucle detrás de las ventanas (gasta más gráfica)", { tipo: "botones", botones: [
        ["Elegir", () => P.terminal(["animado"])], ["Siguiente", () => C.orden(["animado", "siguiente"])], ["Quitar", () => C.orden(["animado", "parar"])]] })
    a("ASPECTO", "󰁨", "Estética automática", "Cada fondo trae la suya", { tipo: "interruptor", valor: si(c.ESTETICA_AUTO), cambiar: sino("ESTETICA_AUTO") })
    a("ASPECTO", "󰏘", "Colores de cada fondo", "", { tipo: "interruptor", valor: si(c.PALETA_POR_FONDO), cambiar: sino("PALETA_POR_FONDO") })
    a("ASPECTO", "󰙴", "Animaciones", "", { tipo: "opciones", opciones: ["Según la estética", "Fluida", "Suave", "Rápida", "Rebote", "Dramática", "Mínima"], valores: ["auto", "fluida", "suave", "rapida", "rebote", "dramatica", "minima"], valor: c.ANIMACIONES, cambiar: aj("ANIMACIONES") })
    a("RENDIMIENTO", "󰓅", "Calidad de efectos", "", { tipo: "opciones", opciones: ["Automática", "Alta", "Equilibrada", "Ligera"], valores: ["auto", "alto", "equilibrado", "ligero"], valor: c.RENDIMIENTO, cambiar: aj("RENDIMIENTO") })
    a("RENDIMIENTO", "󰊗", "Modo", "", { tipo: "opciones", opciones: ["Normal", "Juego", "Ahorro"], valores: ["normal", "juego", "ahorro"], valor: d.modo, cambiar: aj("modo") })
    a("RENDIMIENTO", "󰢮", "Apps en la gráfica dedicada", d.gpu === "dedicada" ? "Siempre en la NVIDIA/AMD. Solo funciona con la pantalla conectada a esa gráfica" : "Necesita la pantalla conectada a la NVIDIA (en muchos portátiles, el USB-C). Ahora va a la integrada: no hace nada, para no dar lag. Los juegos ya usan la NVIDIA en modo juego", { tipo: "interruptor", valor: si(c.GRAFICA_SIEMPRE), cambiar: sino("GRAFICA_SIEMPRE") })
    a("RENDIMIENTO", "󰂄", "Energía automática", "Ahorro con batería, equilibrado enchufado", { tipo: "interruptor", valor: si(c.ENERGIA_AUTO), cambiar: sino("ENERGIA_AUTO") })
    a("RENDIMIENTO", "󰓅", "Perfil de energía", "Ahorro da más batería; rendimiento, más procesador. Con NVIDIA cada cambio da un tirón de 1 s", { tipo: "opciones", opciones: ["Ahorro", "Equilibrado", "Rendimiento"], valores: ["ahorro", "equilibrado", "rendimiento"], valor: ({ "power-saver": "ahorro", "balanced": "equilibrado", "performance": "rendimiento" })[d.energia] || "", cambiar: aj("energia") })
    a("AVISOS Y SONIDO", "󰕾", "Sonidos", "", { tipo: "interruptor", valor: si(c.SONIDOS), cambiar: sino("SONIDOS") })
    a("AVISOS Y SONIDO", "󰎈", "Cuándo suenan", "", { tipo: "opciones", opciones: ["Lo importante", "También ventanas"], valores: ["normal", "todo"], valor: x.SONIDOS_NIVEL, cambiar: aj("SONIDOS_NIVEL") })
    a("AVISOS Y SONIDO", "󰕿", "Volumen de los sonidos", "", { tipo: "opciones", opciones: ["Muy bajo", "Bajo", "Medio", "Alto", "Máximo"], valores: ["0.2", "0.35", "0.5", "0.75", "1.0"], valor: x.SONIDOS_VOLUMEN, cambiar: aj("SONIDOS_VOLUMEN") })
    a("AVISOS Y SONIDO", "󰂚", "Avisos de Irokai", "", { tipo: "interruptor", valor: si(c.AVISOS), cambiar: sino("AVISOS") })
    a("FONDOS", "󰔟", "Cambiar el fondo solo", "", { tipo: "opciones", opciones: ["No", "15 min", "30 min", "1 h", "2 h"], valores: ["no", "15", "30", "60", "120"], valor: x.FONDO_AUTO, cambiar: aj("FONDO_AUTO") })
    a("FONDOS", "󰋑", "Aleatorio solo entre favoritos", "", { tipo: "interruptor", valor: si(x.FONDOS_SOLO_FAVORITOS), cambiar: sino("FONDOS_SOLO_FAVORITOS") })
    a("FONDOS", "󰸉", "Generar un fondo", "Original y con tus colores", { tipo: "botones", botones: [
        ["Degradado", () => C.orden(["fondo", "generar", "degradado"])], ["Aurora", () => C.orden(["fondo", "generar", "aurora"])],
        ["Kanji", () => C.orden(["fondo", "generar", "kanji"])], ["Noche", () => C.orden(["fondo", "generar", "noche"])],
        ["Ondas", () => C.orden(["fondo", "generar", "ondas"])], ["Bokeh", () => C.orden(["fondo", "generar", "bokeh"])]] })
    a("FONDOS", "󰉋", "Carpeta de fondos", x.CARPETA_FONDOS || "", { tipo: "botones", botones: [
        ["Abrir", () => P.irokai(["fondo", "abrir"], true)], ["Cambiar…", () => P.panel("imagenes", "fondos")]] })
    a("FONDOS", "󰞃", "Terminal siempre legible", "Contraste mínimo en los colores", { tipo: "interruptor", valor: si(c.TERMINAL_LEGIBLE), cambiar: sino("TERMINAL_LEGIBLE") })
    a("FONDOS", "󰓇", "Colores de Spotify", "", { tipo: "opciones", opciones: ["Los del fondo", "Los de la estética"], valores: ["fondo", "estetica"], valor: x.SPOTIFY_COLORES, cambiar: aj("SPOTIFY_COLORES") })
    // with a city that doesn't exist the previous city's weather kept showing with no warning
    a("TIEMPO", "󰖐", "Ciudad", A.a.ciudad && S.Tiempo.error ? S.Tiempo.error + (S.Tiempo.hay ? " · se ve el de " + S.Tiempo.datos.ciudad : "")
                              : A.a.ciudad || "Automática (por tu zona horaria)", { tipo: "texto", valor: A.a.ciudad, cambiar: (v) => { A.a.ciudad = v; A.guardar() } })
    // iCal calendars: add (link or .ics) and remove
    const cals = A.a.calendarios || []
    cals.forEach((c, i) => a("CALENDARIOS", "󰃭", "Calendario " + (i + 1), c.replace(/^(https?:\/\/[^/]+).*/, "$1/…"), { tipo: "boton", texto: "Quitar",
        hacer: () => { const n = cals.slice(); n.splice(i, 1); A.a.calendarios = n } }))
    a("CALENDARIOS", "󰐕", "Añadir un calendario", "Pega el enlace «iCal secreto» (Google Calendar → Ajustes del calendario) o la ruta a un .ics", { tipo: "texto", valor: "", nota: "https://…/basic.ics",
        cambiar: (v) => { v = v.trim(); if (v && cals.indexOf(v) < 0 && cals.length < 10) A.a.calendarios = cals.concat([v]) } })
    a("SEGURIDAD", "󰍂", "Pantalla de inicio de sesión de Irokai", "A juego con tu fondo · pide tu contraseña para ponerla", { tipo: "botones",
        botones: [["Poner", () => P.terminal(["inicio-sesion", "activar"])], ["Quitar", () => P.terminal(["inicio-sesion", "desactivar"])]] })
    a("SEGURIDAD", "󰌾", "Bloquear solo con el escritorio vacío", "", { tipo: "interruptor", valor: si(c.BLOQUEO_VACIO), cambiar: sino("BLOQUEO_VACIO") })
    // Charge limit (irokai bateria): only on laptops that support it; without permission, the button grants it (asks for the password once)
    if (x.BATERIA_PUEDE === "si" || x.BATERIA_PUEDE === "permiso") {
        const lim = String(x.BATERIA_LIMITE || "100")
        a("BATERÍA", "󰂃", "Cargar solo hasta", x.BATERIA_PUEDE === "permiso" ? "Hace falta un permiso una vez: pulsa «Dar permiso»" : "Al 80 % la batería dura bastantes más años; pon 100 % antes de un viaje",
          { tipo: "opciones", opciones: ["80 %", "90 %", "100 %"], valores: ["80", "90", "100"], valor: ["80", "90", "100"].indexOf(lim) >= 0 ? lim : "100", cambiar: aj("BATERIA_LIMITE") })
        if (x.BATERIA_PUEDE === "permiso") a("BATERÍA", "󰌾", "Permiso para limitar la carga", "Se pide la contraseña una sola vez", { tipo: "boton", texto: "Dar permiso", hacer: () => P.terminal(["bateria", "permiso"]) })
    }
    // Mouse and touchpad (irokai raton): speed, shown as the option closest to your current one
    const vel = parseFloat(x.RATON_VELOCIDAD || "0"), vels = ["-0.5", "0", "0.4", "0.8"]
    const velCerca = vels.reduce((m, v) => Math.abs(parseFloat(v) - vel) < Math.abs(parseFloat(m) - vel) ? v : m, "0")
    aE("RATÓN Y TOUCHPAD", "󰍽", "Velocidad del puntero", "", { tipo: "opciones", opciones: ["Lenta", "Normal", "Rápida", "Muy rápida"], valores: vels, valor: velCerca, cambiar: aj("RATON_VELOCIDAD") })
    aE("RATÓN Y TOUCHPAD", "󰁔", "Aceleración", "Cuanto más rápido mueves, más lejos llega; sin ella, la misma distancia siempre (mejor para juegos)",
      { tipo: "interruptor", valor: si(x.RATON_ACELERACION), cambiar: sino("RATON_ACELERACION") })
    if (x.TOUCHPAD === "si") {
        aE("RATÓN Y TOUCHPAD", "󰟸", "Desplazamiento natural en el touchpad", "Como en el móvil: arrastras el contenido", { tipo: "interruptor", valor: si(x.RATON_NATURAL), cambiar: sino("RATON_NATURAL") })
        aE("RATÓN Y TOUCHPAD", "󰳽", "Tocar para hacer clic", "Un toque en el touchpad es un clic, sin apretarlo", { tipo: "interruptor", valor: si(x.RATON_TOQUE), cambiar: sino("RATON_TOQUE") })
    }
    aE("SISTEMA", "󰌌", "Idiomas del teclado", (x.TECLADO && ["es", "es,us", "latam", "latam,us", "us"].indexOf(x.TECLADO) < 0 ? "Ahora: " + x.TECLADO + " · " : "")
        + "Con dos, Alt+Mayús o un clic en la barra cambia", { tipo: "opciones", opciones: ["Español", "Español + inglés", "Latinoamérica", "Latinoam. + inglés", "Inglés"],
        valores: ["es", "es,us", "latam", "latam,us", "us"], valor: x.TECLADO, cambiar: aj("TECLADO") })
    a("SISTEMA", "󰗊", "Escribir en japonés", "Ctrl+Espacio cambia entre español y 日本語 (con fcitx5 y Mozc)", { tipo: "boton", texto: "Activar", hacer: () => P.terminal(["japones"]) })
    a("SISTEMA", "󰚰", "Canal de actualizaciones", "Beta = antes que nadie", { tipo: "opciones", opciones: ["Estable", "Beta"], valores: ["estable", "beta"], valor: d.canal || "estable", cambiar: (v) => C.orden(["canal", v]) })
    a("IROKAI", "󰙯", "Comunidad en Discord", "Ayuda, escritorios de la gente y novedades", { tipo: "boton", texto: "Unirme", hacer: () => P.irokai(["comunidad"], true) })
    a("IROKAI", "󰞋", "Pedir ayuda", "Prepara un informe (sin datos personales) para enviarlo a soporte", { tipo: "boton", texto: "Preparar", hacer: () => P.terminal(["soporte"]) })
    // ── Colour scheme editor ("editor" tab) ──
    const ed = C.editor
    if (ed && ed.valores) {
        const v = ed.valores, ae = (k) => (x) => C.editar(k, x)
        const nombresEsq = { "wallpaper vibrant": "Del fondo" }
        add("editor", "NOMBRE Y SELLO", "󰏫", "Nombre", "", { tipo: "texto", valor: v.NOMBRE, nota: "Nombre de la estética", cambiar: ae("NOMBRE") })
        add("editor", "NOMBRE Y SELLO", "󰀄", "Kanji del sello", "Uno o dos caracteres", { tipo: "texto", valor: v.KANJI, nota: "色", cambiar: ae("KANJI") })
        add("editor", "COLOR", "󰏘", "Colores", "Del fondo o un tema clásico", { tipo: "opciones",
            opciones: ed.esquemas.map(e => nombresEsq[e] || e.replace("builtin ", "")), valores: ed.esquemas, valor: v.COLORES, cambiar: ae("COLORES") })
        add("editor", "COLOR", "󰈊", "Color de acento", "Para lo que no sale del fondo (hex, sin #)", { tipo: "texto", valor: v.ACENTO, nota: "c62828", cambiar: ae("ACENTO") })
        add("editor", "COLOR", "󰸌", "Cuánto color del fondo", "", { tipo: "opciones", opciones: ["Todo", "Parte", "Nada"], valores: ["si", "parcial", "no"], valor: v.PALETA_IMAGEN, cambiar: ae("PALETA_IMAGEN") })
        add("editor", "COLOR", "󰌾", "Fija al cambiar de fondo", "Se queda aunque el fondo traiga otra", { tipo: "interruptor", valor: v.FIJA === "si", cambiar: (x) => C.editar("FIJA", x ? "si" : "no") })
        add("editor", "VENTANAS", "󰙴", "Animación", "", { tipo: "opciones", opciones: ed.animaciones.map(a => ({ fluida: "Fluida", suave: "Suave", rapida: "Rápida", rebote: "Rebote", dramatica: "Dramática", minima: "Mínima" })[a] || a), valores: ed.animaciones, valor: v.ANIMACION, cambiar: ae("ANIMACION") })
        add("editor", "VENTANAS", "󰢡", "Esquinas redondeadas", "", { tipo: "opciones", opciones: ["Rectas", "Suaves", "Medias", "Muy redondas"], valores: ["0", "6", "12", "20"], valor: v.REDONDEO, cambiar: ae("REDONDEO") })
        add("editor", "VENTANAS", "󰕷", "Grosor del borde", "", { tipo: "opciones", opciones: ["Sin", "Fino", "Medio", "Grueso"], valores: ["0", "1", "2", "4"], valor: v.BORDE, cambiar: ae("BORDE") })
        add("editor", "VENTANAS", "󰕰", "Huecos entre ventanas", "", { tipo: "opciones", opciones: ["Juntas", "Pocos", "Normales", "Amplios"], valores: ["0 0", "3 6", "5 12", "10 20"], valor: v.HUECOS, cambiar: ae("HUECOS") })
        add("editor", "VOLVER", "󰑐", ed.editada ? "Volver a como venía" : "Sin cambios", ed.editada ? "Deshace tus cambios en esta estética" : "Es la de serie", { tipo: "boton", texto: "Restablecer", hacer: () => C.restablecerEstilo() })
    }

    // ── Desktop widgets ──
    const W = S.Widgets_
    // packs: a whole set in one tap (undo brings back what you had)
    for (const pk of Cat.packs)
        add("widgets", "PACKS · VARIOS DE UNA VEZ", pk[3], pk[1], pk[2], { tipo: "mosaico", activo: false, atajo: "", dosLineas: true,
            kw: "pack widgets conjunto " + pk[0], hacer: () => W.ponerPack(pk[4]) })
    if (W.antesPack) add("widgets", "PACKS · VARIOS DE UNA VEZ", "󰕌", "Volver a mis widgets", "Los que tenías antes del pack", { tipo: "boton", texto: "Deshacer", hacer: () => W.deshacerPack() })
    add("widgets", "EN EL ESCRITORIO", "󰆾", "Moverlos con el ratón", "Arrástralos; ahí también cambias estilo y tamaño (Super+Shift+E)", { tipo: "boton", texto: "Mover", hacer: () => { P.cerrar(); W.editando = true } })
    add("widgets", "EN EL ESCRITORIO", "󰈈", "Mostrar widgets", "", { tipo: "interruptor", valor: !A.a.widgetsOcultos, cambiar: (v) => { A.a.widgetsOcultos = !v } })
    add("widgets", "EN EL ESCRITORIO", "󰍺", "Verlos también con ventanas encima", "Gasta algo más de gráfica; si lo quitas, se esconden al abrir una ventana", { tipo: "interruptor", valor: A.a.widgetsSiempre, cambiar: (v) => { A.a.widgetsSiempre = v } })
    // Each placed widget, with its options
    W.lista.forEach((w, i) => {
        const sec = "PUESTO " + (i + 1)          // (the name already appears in the first row)
        add("widgets", sec, Cat.icono(w.tipo), Cat.nombre(w.tipo), w.pantalla ? "Pantalla " + w.pantalla : "Todas las pantallas", { tipo: "boton", texto: "Quitar", hacer: () => W.quitar(i) })
        const pants = P.pantallas || []
        if (pants.length > 1) add("widgets", sec, "󰍹", "Pantalla", "", { tipo: "opciones", opciones: ["Todas"].concat(pants), valores: [""].concat(pants), valor: w.pantalla || "", cambiar: (v) => W.cambiar(i, "pantalla", v) })
        const vs = Cat.variantes(w.tipo)
        if (vs.length > 1) add("widgets", sec, "󰏘", "Estilo", "", { tipo: "opciones", opciones: vs.map(v => v[1]), valores: vs.map(v => v[0]), valor: w.variante || vs[0][0], cambiar: (v) => W.cambiar(i, "variante", v) })
        add("widgets", sec, "󰍉", "Escala del widget", "Todo el widget, más grande o más pequeño", { tipo: "numero", min: 0.5, max: 2.5, paso: 0.1, valor: w.escala || 1, etiqueta: Math.round((w.escala || 1) * 100) + " %", cambiar: (v) => W.cambiar(i, "escala", v) })
        const op = w.opacidad !== undefined ? w.opacidad : 1
        add("widgets", sec, "󰃞", "Opacidad", "", { tipo: "numero", min: 0.2, max: 1, paso: 0.05, valor: op, etiqueta: Math.round(op * 100) + " %", cambiar: (v) => W.cambiar(i, "opacidad", v) })
        for (const o of Cat.opcionesDe(w)) {
            const val = Cat.opcion(w, o[0])
            if (o[1] === "si") add("widgets", sec, "󰔡", o[2], "", { tipo: "interruptor", valor: !!val, cambiar: (v) => W.cambiar(i, o[0], v) })
            else if (o[1] === "op") add("widgets", sec, "󰒓", o[2], "", { tipo: "opciones", opciones: o[4].map(x => x[1]), valores: o[4].map(x => x[0]), valor: val, cambiar: (v) => W.cambiar(i, o[0], v) })
            else if (o[1] === "num") add("widgets", sec, "󰎠", o[2], "", { tipo: "numero", min: o[4][0], max: o[4][1], paso: o[4][2], valor: val, etiqueta: String(val), cambiar: (v) => W.cambiar(i, o[0], v) })
            else if (o[0] === "imagenRuta") add("widgets", sec, "󰋩", "Imagen o carpeta", w.imagenCarpeta ? "Fotos de «" + String(w.imagenCarpeta).replace(/\/+$/, "").split("/").pop() + "»" : val ? String(val).split("/").pop() : "Ninguna", { tipo: "boton", texto: "Elegir…", hacer: () => P.panel("imagenes", String(i)) })
            else if (o[0] === "imagenCarpeta") continue     // picked in the same file picker ("Usar esta carpeta")
            else add("widgets", sec, "󰏫", o[2], val ? String(val) : "", { tipo: "texto", valor: val || "", nota: String(o[3] || ""), cambiar: (v) => W.cambiar(i, o[0], v) })
        }
    })
    // added on the display you're on (not on all of them, which duplicated it on every monitor)
    for (const k in Cat.tipos) add("widgets", "AÑADIR", Cat.icono(k), Cat.nombre(k), Cat.variantes(k).length ? Cat.variantes(k).length + " estilos" : "", { tipo: "boton", texto: "Añadir", hacer: () => W.anadir(k, P.enfocada || "") })

    // ── Default apps, and how each app opens ──
    for (const e of C.predeterminadas) {
        const n = PREDETERMINADAS[e.id]; if (!n) continue
        add("arranque", "SE ABRE CON", n[0], n[1], n[2], { tipo: "opciones", opciones: e.opciones.map(o => o[1]), valores: e.opciones.map(o => o[0]), valor: e.actual,
            kw: "predeterminada por defecto abrir con " + n[3], cambiar: (v) => C.ponerPredeterminada(e.id, v) })
    }
    if (P.hyprland || P.motor === "sway" || P.motor === "niri") {
        // sway has no "maximised" (a lone tile already fills the screen); niri's workspaces come and go, they can't be asked for
        const abrir = [["normal", "Normal"], ["flotante", "Flotante"], ["mosaico", "En mosaico"], ["maximizada", "Maximizada"], ["completa", "Pantalla completa"]].filter(o => o[0] !== "maximizada" || P.motor !== "sway")
        const nombre = (c) => S.Apps.nombre(c)
        for (const g of C.reglas) {
            const sec = "VENTANAS DE " + nombre(g.clase).toUpperCase(), kw = "regla ventana " + g.clase
            add("arranque", sec, "󰖲", "Cómo se abre", "", { app: g.clase, tipo: "opciones", kw: kw, opciones: abrir.map(o => o[1]), valores: abrir.map(o => o[0]),
                valor: g.abrir, cambiar: (v) => C.ponerRegla(g.clase, "abrir", v) })
            if (P.motor !== "niri") add("arranque", sec, "󰕰", "En qué escritorio", "", { tipo: "opciones", kw: kw, opciones: ["En el que estés"].concat([1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(String)), valores: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
                valor: g.escritorio, cambiar: (v) => C.ponerRegla(g.clase, "escritorio", v) })
            add("arranque", sec, "󰃞", "Opacidad", "", { tipo: "numero", kw: kw, min: 0.3, max: 1, paso: 0.05, valor: g.opacidad, etiqueta: Math.round(g.opacidad * 100) + " %", cambiar: (v) => C.ponerRegla(g.clase, "opacidad", v) })
            add("arranque", sec, "󰆴", "Quitar esta regla", "Vuelve a abrirse como siempre", { tipo: "boton", texto: "Quitar", kw: kw, hacer: () => C.quitarRegla(g.clase) })
        }
        const abiertas = S.Dock.clasesAbiertas().filter(c => !C.reglas.some(g => g.clase === c))
        for (const c of abiertas)
            add("arranque", "ELEGIR CÓMO SE ABRE UNA APP", "󰖲", nombre(c), "", { app: c, tipo: "boton", texto: "Elegir", kw: "regla ventana flotante escritorio opacidad", hacer: () => C.anadirRegla(c) })
        if (!abiertas.length && !C.reglas.length)
            add("arranque", "ELEGIR CÓMO SE ABRE UNA APP", "󰖲", "Abre antes la app", "Aquí salen las que tengas abiertas: flotante, en un escritorio fijo, translúcida…", { tipo: "etiqueta", texto: "Ninguna abierta", kw: "regla ventana flotante" })
    }
    // ── Startup: what opens at login, with its RAM; the essentials are locked ──
    const deDonde = { App: "APPS QUE SE ABREN AL ENTRAR", Servicio: "SERVICIOS EN SEGUNDO PLANO", Hyprland: "LO QUE ABRE HYPRLAND" }
    for (const e of C.arranque) {
        const imp = e.impacto === "alto" ? "󰈸 impacto alto" : e.impacto === "medio" ? "impacto medio" : e.impacto
        add("arranque", deDonde[e.origen] || e.origen.toUpperCase(), e.necesario ? "󰌾" : e.origen === "App" ? "󰀻" : "󰒓", e.nombre,
            (e.ram ? e.ram + " MB · " : "") + (imp || "") + (e.explica ? " · " + e.explica : ""),
            e.necesario ? { tipo: "etiqueta", texto: "Necesario", mayuscula: true }
                        : { tipo: "interruptor", mayuscula: true, valor: e.activo, cambiar: (v) => C.cambiarArranque(v ? "encender" : "apagar", e.id) })
    }
    // ── User: your picture (~/.face) and sidebar label ──
    add("usuario", "TU FOTO", "󰀄", "Elegir foto", "Se usa en la pantalla de bloqueo, el saludo, el lanzador y los ajustes rápidos", { tipo: "boton", texto: "Elegir…", avatar: true, kw: "foto perfil avatar cara usuario user imagen cuenta recortar",
        hacer: () => { if (P.elegirFoto) P.elegirFoto() } })
    if (S.Irokai.caraUrl !== "") add("usuario", "TU FOTO", "󰆴", "Quitar foto", "Vuelve al avatar por defecto; la foto va a la papelera", { tipo: "boton", texto: "Quitar", kw: "foto perfil avatar borrar eliminar cara usuario user",
        hacer: () => { if (P.quitarFoto) P.quitarFoto() } })
    add("usuario", "TU FOTO", "󰉋", "Escribir la ruta de una imagen", "Por si prefieres pegar la ruta: ~/ruta/imagen.jpg", { tipo: "texto", valor: "", nota: "~/ruta/imagen.jpg", kw: "foto perfil avatar ruta imagen cara usuario user",
        cambiar: (v) => { if (v && P.recortarRuta) P.recortarRuta(v) } })
    if (S.Irokai.caraUrl !== "") add("usuario", "BARRA LATERAL", "󰋩", "Foto en la barra lateral", "Muestra tu foto en la pestaña; si lo quitas, se ve el icono por defecto", { tipo: "interruptor", clave: "usuarioFotoBarra", valor: !!A.a.usuarioFotoBarra, kw: "usuario user foto avatar icono pestaña barra lateral",
        cambiar: (v) => A.fijar("usuarioFotoBarra", v) })
    add("usuario", "BARRA LATERAL", "󰀉", "Nombre en la barra lateral", "Muestra tu usuario en lugar de «Usuario» en la pestaña", { tipo: "interruptor", clave: "usuarioNombre", valor: !!A.a.usuarioNombre, kw: "usuario user nombre cuenta pestaña barra lateral",
        cambiar: (v) => A.fijar("usuarioNombre", v) })
    // ── Profiles: save the current look and come back to it ──
    add("perfiles", "GUARDAR", "󰆓", "Guardar el escritorio de ahora", "Como un escritorio nuevo: puedes tener todos los que quieras", { tipo: "texto", valor: "", nota: "Nombre del perfil",
        cambiar: (v) => { if (v) C.orden(["perfil", "guardar", nombreLibre(v, d.perfiles)]) } })
    // (above the cards: under twenty copies nobody saw it)
    if (d.perfilesRepetidos > 0)
        add("perfiles", "GUARDAR", "󰃢", "Copias iguales", "Hay " + d.perfilesRepetidos + " exactamente iguales a otro. Se queda uno de cada", { tipo: "boton", texto: "Quitarlas", kw: "limpiar repetidos duplicados copias borrar",
            hacer: () => C.orden(["perfil", "limpiar"]) })
    for (const n of (d.perfiles || []))
        add("perfiles", "MIS ESCRITORIOS", "󰉼", n, "", { tipo: "perfil", foto: (d.vistas || {})[n] || "", activo: d.perfilPuesto === n, kw: "perfil poner duplicar renombrar compartir borrar",
            hacer: () => C.orden(["perfil", "poner", n]),
            renombrar: (v) => C.orden(["perfil", "renombrar", n, v]),
            acciones: [
                ["󰆓", "Guardar encima lo de ahora", () => C.orden(["perfil", "guardar", n])],
                ["󰏫", "Cambiarle el nombre", null],
                ["󰆏", "Duplicar", () => C.orden(["perfil", "duplicar", n, nombreLibre(n.slice(0, 25) + " copia", d.perfiles)])],
                ["󰈇", "Compartir: crea un archivo .irokai", () => C.orden(["perfil", "exportar", n, P.home + "/" + n + ".irokai"])],
                ["󰕒", "Subirlo a la tienda", () => P.terminal(["tienda", "subir", n])],
                ["󰩹", "Borrar", () => C.orden(["perfil", "borrar", n]), true]] })
    // example desktops, by theme (servicios/Perfiles.qml applies them whole and saves a point in the history first)
    add("perfiles", "PRUEBA ALGO NUEVO", "󰒝", "Sorpréndeme", "Mezcla la forma de un escritorio, los widgets de otro y los colores de un tercero", { tipo: "botones", kw: "azar aleatorio mezclar sorpresa",
        botones: [["Mezclar", () => S.Perfiles.azar()], ["El siguiente", () => S.Perfiles.siguiente(1)]] })
    for (const [tema, titulo] of Ejemplos.temas) for (const e of Ejemplos.lista.filter(e => e[7] === tema)) {
        const l = Looks.buscar(e[4]) || [0, 0, 0, ["#88aaff", "#ffffff", "#222233"], {}]
        add("perfiles", titulo, e[3], e[1], e[2], { tipo: "mosaico", atajo: "", activo: A.a.escritorio === e[0], dosLineas: true, kw: "escritorio ejemplo perfil",
            mini: { aj: Object.assign({}, l[4], e[8] || {}), colores: l[3], widgets: e[6] }, hacer: () => S.Perfiles.poner(e[0]) })
    }
    // automatic profiles per display (irokai.conf: PERFIL_EXTERNA / PERFIL_PORTATIL)
    const listaP = d.perfiles || []
    if (listaP.length) {
        const ops = { tipo: "opciones", opciones: ["Ninguno"].concat(listaP), valores: ["-"].concat(listaP) }
        add("perfiles", "AUTOMÁTICOS", "󰍹", "Con el monitor externo", "Al conectarlo se pone este escritorio", Object.assign({ valor: c.PERFIL_EXTERNA || "-", cambiar: aj("PERFIL_EXTERNA") }, ops))
        add("perfiles", "AUTOMÁTICOS", "󰌢", "Solo con el portátil", "Al desconectar el monitor", Object.assign({ valor: c.PERFIL_PORTATIL || "-", cambiar: aj("PERFIL_PORTATIL") }, ops))
        add("perfiles", "AUTOMÁTICOS", "󰖙", "De día (7 a 20 h)", "Se pone solo al empezar el día", Object.assign({ valor: c.PERFIL_DIA || "-", cambiar: aj("PERFIL_DIA") }, ops))
        add("perfiles", "AUTOMÁTICOS", "󰖔", "De noche (20 a 7 h)", "Se pone solo al anochecer", Object.assign({ valor: c.PERFIL_NOCHE || "-", cambiar: aj("PERFIL_NOCHE") }, ops))
    }
    // history: the desktop before each big change (colours, profile…), back in one tap
    for (const h of (d.historial || []))
        add("perfiles", "HISTORIAL · VOLVER A COMO ESTABA", "󰋚", h[2], h[1], { tipo: "boton", texto: "Volver", kw: "historial deshacer volver atrás",
            hacer: () => C.orden(["historial", "volver", h[0]]) })
    add("perfiles", "HISTORIAL · VOLVER A COMO ESTABA", "󰆓", "Guardar un punto ahora", "Antes de probar cosas: luego vuelves aquí", { tipo: "boton", texto: "Guardar",
        kw: "historial punto guardar", hacer: () => C.orden(["historial", "guardar"]) })
    add("perfiles", "COMPARTIR", "󰁯", "Importar un escritorio", "Un archivo .irokai (de un amigo o de la tienda): escribe su ruta", { tipo: "texto", valor: "", nota: "~/Descargas/ejemplo.irokai",
        cambiar: (v) => { if (v) C.orden(["perfil", "importar", v.replace(/^~/, P.home)]) } })
    add("perfiles", "COMPARTIR", "󰉋", "Los .irokai que compartes", "Se guardan en tu carpeta personal; mándalos a quien quieras", { tipo: "boton", texto: "Abrir", hacer: () => P.ejecutar(["xdg-open", P.home], true) })
    // ── Shortcuts: view them (Super+H) ──
    add("atajos", "ATAJOS", "󰌌", "Ver todos los atajos", "Con buscador, por categorías", { tipo: "boton", texto: "Abrir", hacer: () => P.panel("atajos") })
    // the ones used every day, as they are in this compositor (share/atajos.py)
    const tecla = {}; for (const x of (d.atajos || [])) tecla[x.k] = x
    for (const k of ["Super + Espacio", "Super + Enter", "Super + Q", "Super + Tab", "Super + `", "Super + º", "Super + M", "Super + X", "Super + A", "Super + O", "Super + N", "Super + Ctrl + N",
                     "Super + Alt + E", "Super + V", "Super + .", "Super + Shift + S", "Super + Alt + R", "Super + Shift + A", "Super + Shift + E", "Super + L", "Super + Alt + C"])
        if (tecla[k]) add("atajos", "LOS DE CADA DÍA", "󰌌", tecla[k].d, "", { tipo: "tecla", texto: k, kw: "tecla teclas" })
    // (changing keys from the Centre was removed on purpose (14/12/2026): shortcuts are only viewed here)
    // ── «Más opciones»: one switch at the end of every tab that has advanced rows. Off (the default) keeps the Centre
    // short; on, every row is there. Nothing is removed: search always finds the advanced rows anyway.
    for (const p in avanzadas)
        add(p, "MÁS OPCIONES", "󰒓", "Mostrar todas las opciones", avanzadas[p] + (avanzadas[p] === 1 ? " ajuste más fino" : " ajustes más finos") + " en esta pestaña",
            { tipo: "interruptor", clave: "centroAvanzado", valor: A.a.centroAvanzado, cambiar: (v) => A.fijar("centroAvanzado", v), kw: "avanzado avanzadas mas opciones todo" })
    return r
}
