// Carga los .js de QML (sin .pragma/.import) y genera TODAS las filas del Centro con datos de mentira:
// cualquier error de JavaScript en una pestaña sale aquí, sin abrir el escritorio. Lo usa test_centro_filas.py.
const fs = require("fs"), path = require("path")
const S = path.join(__dirname, "..", "..", "..", "shell")
function cargar(f, extra) {
    const src = fs.readFileSync(path.join(S, f), "utf8").replace(/^\.pragma.*$/mg, "").replace(/^\.import.*$/mg, "")
    const m = {}; new Function("m", ...Object.keys(extra || {}), src + "\n;for (const k of ['lista','barraConPiezas','barraLateral','tipos','catalogo','defecto','filas','opciones','opcion','tono','nombre','icono','variantes','opcionesDe','aplica','redondo','compartibles','validar','etiqueta','defecto','coincide','busqueda','plano','packs','buscar','temas','mezcla']) { try { m[k] = eval(k) } catch (e) {} }")(m, ...Object.values(extra || {}))
    return m
}
const Esq = cargar("nucleo/Esquema.js"), Piezas = cargar("modulos/barra/Piezas.js"), Cat = cargar("modulos/widgets/Catalogo.js"), Looks = cargar("nucleo/Looks.js"), Ejemplos = cargar("nucleo/Ejemplos.js")
const F = cargar("modulos/centro/Filas.js", { Esq, Piezas, Cat, Looks, Ejemplos })
const a = {}; for (const e of Esq.lista()) a[e.k] = e.def
a.widgets = [{ tipo: "imagen", x: 0.5, y: 0.5, uid: "x" }, { tipo: "dia", x: 0.2, y: 0.2 }].concat(Object.keys(Cat.tipos).map(t => ({ tipo: t, x: 0.5, y: 0.5 })))
a.calendarios = ["https://ejemplo.invalid/basic.ics"]
a.usoActivo = true; a.barra2Activa = true          // también las filas de la segunda barra
const A = { a, fijar() {}, guardar() {}, ponerLook() {}, restablecer() {}, restablecerPestana() {}, esDeFabrica: () => true }
const C = { c: { ESTETICA_AUTO: "si", SONIDOS: "si" }, x: { COLORES_INTENSIDAD: "normal", FONDO_AUTO: "no", TOUCHPAD: "si", RATON_VELOCIDAD: "0.000000" },
            d: { estilo: "samurai", perfiles: ["Uno", "Dos"], vistas: { Uno: "file:///x/vista.jpg?1" }, perfilPuesto: "Dos", pantallas: { modo: "ambas", pos: "derecha" }, hz: "max", modo: "normal", grabando: false },
            arranque: [{ id: "a", nombre: "Algo", origen: "servicio", activo: true, necesario: false, impacto: "alto", ram: 30 }, { id: "b", nombre: "Necesario", origen: "App", necesario: true }],
            editor: { valores: { NOMBRE: "X", KANJI: "侍", COLORES: "wallpaper vibrant", ACENTO: "c62828", PALETA_IMAGEN: "si", FIJA: "no", ANIMACION: "fluida", REDONDEO: "6", BORDE: "2", HUECOS: "5 12" },
                      esquemas: ["wallpaper vibrant", "builtin Nord"], animaciones: ["fluida", "suave"], editada: true },
            predeterminadas: [{ id: "terminal", actual: "kitty.desktop", opciones: [["kitty.desktop", "kitty"]] }, { id: "pdf", actual: "a.desktop", opciones: [["a.desktop", "Uno"], ["b.desktop", "Dos"]] }], reglas: [{ clase: "kitty", abrir: "flotante", escritorio: 3, opacidad: 0.9 }],
            ponerPredeterminada() {}, ponerRegla() {}, anadirRegla() {}, quitarRegla() {}, ajuste() {}, orden() {}, ponerPaleta() {}, editar() {}, restablecerEstilo() {}, cambiarArranque() {} }
const P = { hyprland: true, irA() {}, panel() {}, terminal() {}, irokai() {}, ejecutar() {}, ver() {}, cerrar() {}, home: "/home/x", pantallas: ["eDP-1", "HDMI-A-1"], enfocada: "HDMI-A-1" }
const W = { lista: a.widgets, editando: false, quitar() {}, cambiar() {}, anadir() {}, ponerPack() {}, deshacerPack() {}, antesPack: null }
const Pantalla = { presentando: false, presentar(v) { this.presentando = v } }
const r = F.filas(C, A, P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: true }, Tiempo: { error: "", hay: false }, Apps: { porId: (id) => ({ name: id }), nombre: x => x, buscar: () => [{ id: "spotify" }] }, Uso: { borrar() {} }, Perfiles: { lookSolo() {}, poner() {}, siguiente() {}, azar() {} }, Dock: { clasesAbiertas: () => ["kitty", "firefox"], mover() {}, alternarFijada() {} } })
// sin Irokai 2 (instalación nueva) no sale «Traer los de Irokai 2»
if (F.filas(C, A, P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: false }, Tiempo: { error: "", hay: false }, Apps: { porId: () => null, nombre: x => x, buscar: () => [] }, Uso: { borrar() {} }, Perfiles: { lookSolo() {}, poner() {}, siguiente() {}, azar() {} }, Dock: { clasesAbiertas: () => ["kitty", "firefox"], mover() {}, alternarFijada() {} } }).some(f => f.t === "Traer los de Irokai 2")) { console.error("sale «Traer los de Irokai 2» sin Irokai 2"); process.exit(1) }
const malas = []
for (const f of r) {
    if (!f.p || !f.s || !f.t || f.tipo === undefined) malas.push("incompleta: " + JSON.stringify(f).slice(0, 120))
    if (f.tipo === "opciones" && (!Array.isArray(f.opciones) || f.opciones.length !== (f.valores || []).length)) malas.push("opciones mal: " + f.t)
    if (f.tipo === "numero" && !(f.max > f.min)) malas.push("número mal: " + f.t)
    for (const k of ["cambiar", "hacer"]) if (k in f && typeof f[k] !== "function") malas.push(k + " no es función: " + f.t)
    try { if (f.cambiar) f.cambiar(f.tipo === "interruptor" ? !f.valor : (f.valores ? f.valores[0] : f.min !== undefined ? f.min : "x")); if (f.hacer) f.hacer()
          if (f.acciones) for (const x of f.acciones) x[2] && x[2]()
          if (f.renombrar) f.renombrar("Otro")
          if (f.botones) for (const b of f.botones) b[1]() } catch (e) { malas.push("al pulsar «" + f.t + "»: " + e.message) }
}
// los escritorios de ejemplo solo usan looks, estéticas y widgets que existen
for (const e of Ejemplos.lista) {
    if (!Looks.lista.some(l => l[0] === e[4])) malas.push("ejemplo " + e[0] + ": no existe el look " + e[4])
    if (!fs.existsSync(path.join(S, "..", "share", "estilos", e[5] + ".conf"))) malas.push("ejemplo " + e[0] + ": no existe la estética " + e[5])
    for (const w of e[6]) if (!Cat.tipos[w.tipo]) malas.push("ejemplo " + e[0] + ": no existe el widget " + w.tipo)
}
// todos salen en la pestaña Perfiles, bajo un tema que existe, y el puesto queda marcado
if (r.filter(f => f.p === "perfiles" && f.tipo === "mosaico").length !== Ejemplos.lista.length) malas.push("hay escritorios de ejemplo sin tema: no salen en el Centro")
// sus ajustes propios valen de verdad (clave del esquema y valor que se queda igual al validarlo), y los de los looks también
for (const [de, aj] of Ejemplos.lista.map(e => [e[0], e[8] || {}]).concat(Looks.lista.map(l => [l[0], l[4]])))
    for (const k in aj) if (JSON.stringify(Esq.validar(k, aj[k])) !== JSON.stringify(aj[k])) malas.push(de + ": " + k + " = " + JSON.stringify(aj[k]) + " no vale")
for (const [de, aj] of Ejemplos.lista.map(e => [e[0], e[8] || {}]).concat(Looks.lista.map(l => [l[0], l[4]])))
    if (aj.barraPiezas) for (const z of ["izq", "centro", "der"]) for (const q of aj.barraPiezas[z]) if (!Piezas.catalogo[q]) malas.push(de + ": no existe la pieza " + q)
// «Sorpréndeme»: siempre algo que existe y distinto de lo puesto
for (let i = 0; i < 400; i++) {
    const no = { look: Looks.lista[i % Looks.lista.length][0], escritorio: Ejemplos.lista[i % Ejemplos.lista.length][0], estetica: Ejemplos.lista[i % Ejemplos.lista.length][5] }
    const m = Ejemplos.mezcla(Looks.lista.map(l => l[0]), Math.random, no)
    if (!Looks.buscar(m.look) || m.look === no.look || m.estetica === no.estetica || !m.widgets.length) { malas.push("mezcla mal: " + JSON.stringify(m)); break }
}
// cada opción de widget con un valor de serie válido (número dentro de su rango, opción entre las suyas)
for (const t in Cat.tipos) for (const o of Cat.opciones(t)) {
    if (o[1] === "num" && !(o[3] >= o[4][0] && o[3] <= o[4][1])) malas.push("widget " + t + "." + o[0] + ": " + o[3] + " fuera de " + o[4])
    if (o[1] === "op" && !o[4].some(x => x[0] === o[3])) malas.push("widget " + t + "." + o[0] + ": «" + o[3] + "» no está entre sus opciones")
    if (o[1] === "si" && typeof o[3] !== "boolean") malas.push("widget " + t + "." + o[0] + ": no es sí/no")
}
for (const t in Cat.tipos) for (const v of Cat.variantes(t)) if (!v[0] || !v[1]) malas.push("widget " + t + ": variante sin nombre")
// ajustes que dependen de otro (mostrarSi): las horas de la luz nocturna solo sin «del atardecer al amanecer»; el texto del sello solo con «Mi texto»
const conA = (cambios) => F.filas(C, Object.assign({}, A, { a: Object.assign({}, a, cambios) }), P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: true }, Tiempo: { error: "", hay: false }, Apps: { porId: () => null, nombre: x => x, buscar: () => [] }, Uso: { borrar() {} }, Perfiles: { lookSolo() {}, poner() {}, siguiente() {}, azar() {} }, Dock: { clasesAbiertas: () => ["kitty", "firefox"], mover() {}, alternarFijada() {} } })
const hay = (filas, t) => filas.some(f => f.t === t)
if (!hay(conA({ luzSol: false, luzNocturnaHorario: true }), "Desde las")) malas.push("mostrarSi: falta «Desde las» con horario propio")
if (hay(conA({ luzSol: true }), "Desde las")) malas.push("mostrarSi: sale «Desde las» con «Del atardecer al amanecer»")
if (hay(conA({ luzNocturnaHorario: false }), "Del atardecer al amanecer")) malas.push("mostrarSi: sale «Del atardecer…» con la luz todo el día")
if (hay(conA({ barraLogo: "kanji" }), "Texto del sello") || !hay(conA({ barraLogo: "texto" }), "Texto del sello")) malas.push("mostrarSi: «Texto del sello» no sigue a «Sello de la izquierda»")
// el deslizador a 0 dice qué significa
// los títulos de lo que se abre solo dicen qué es (la sección se llamaba «App» a secas)
{ const t = fs.readFileSync(path.join(S, "modulos/centro/Filas.js"), "utf8"); if (t.indexOf('App: "APPS QUE SE ABREN AL ENTRAR"') < 0) malas.push("arranque: la sección de apps sin título claro") }
if (Esq.etiqueta("bloquearTras", 0) !== "Nunca" || Esq.etiqueta("widgetsRejilla", 0) !== "Libre" || Esq.etiqueta("notifDuracion", 5000) !== "5 s" || Esq.etiqueta("escalaTexto", 1.15).indexOf(".") >= 0) malas.push("etiquetas: 0 o ms mal dichos")
const pest = [...new Set(r.map(f => f.p))]
// el buscador del Centro (misma regla que CentroPanel.qml): lo que alguien escribiría tiene que encontrar algo
for (const q of ["tienda", "esquinas", "hot corner", "generar fondo", "presentacion", "luz teclado", "aurora", "tema claro", "wifi", "bluetooth", "brillo", "no molestar",
                 "segunda barra", "idioma", "atajos", "perfil", "monitor externo", "anotar", "dock", "transparencia", "reloj", "widgets",
                 "fuente", "blur", "fondo animado", "soporte", "copia de seguridad", "inicio automatico", "resolucion", "firefox", "wallpaper", "lock", "sleep",
                 "24 horas", "version", "deshacer", "segundo monitor", "proyector", "japones"]) {
    if (!r.some(f => F.coincide(f, q)))
        malas.push("el buscador no encuentra «" + q + "»")
}
// lo que se llama justo así sale lo primero (22/12/2026: «Ciudad» salía en tercer lugar) y no se pierde ni se repite nada
for (const q of ["ciudad", "idioma", "tema", "luz nocturna", "fondo", "reloj"]) {
    const b = F.busqueda(r, q), todas = r.filter(f => F.coincide(f, q)), exacta = todas.find(f => F.plano(f.t) === q), empieza = todas.find(f => F.plano(f.t).indexOf(q) === 0)
    if (b.length !== todas.length || new Set(b).size !== b.length) malas.push("buscar «" + q + "» pierde o repite filas")
    if (exacta ? F.plano(b[0].t) !== q : empieza && F.plano(b[0].t).indexOf(q) !== 0) malas.push("buscar «" + q + "» da primero «" + b[0].t + "»")
}
if (F.plano(F.busqueda(r, "ciudad")[0].t) !== "ciudad") malas.push("buscar «ciudad» no da primero el ajuste Ciudad")
// «Más opciones» (basic / advanced Centre): with it off, each schema tab shows about 60 % of its rows, every tab with
// advanced rows ends in the switch, and the advanced rows are still there (only hidden), so search still finds them
{
    const basicas = r.filter(f => !f.av), av = r.filter(f => f.av)
    for (const p of [...new Set(av.map(f => f.p))])
        if (!r.some(f => f.p === p && f.clave === "centroAvanzado")) malas.push("la pestaña «" + p + "» esconde filas sin «Más opciones»")
    if (av.length < 40) malas.push("pocas filas avanzadas: " + av.length)
    for (const q of ["lupa", "curva", "estrellas", "filtro de color"])
        if (!av.some(f => F.coincide(f, q))) malas.push("el buscador no encuentra la avanzada «" + q + "»")
    const esq = r.filter(f => f.clave && f.clave !== "centroAvanzado")
    if (esq.filter(f => !f.av).length < 60) malas.push("el modo básico enseña muy pocas: " + esq.filter(f => !f.av).length)
}
// con --textos: lo que se dibuja (filas, widgets, looks, piezas) para comprobar la traducción (test_idioma.py)
if (process.argv[2] === "--textos") {
    const v = new Set(), mas = (...x) => x.forEach(y => typeof y === "string" && y && v.add(y))
    for (const f of r) { mas(f.t, f.sub, f.s.replace(/\s*[\u3000-\u9fff]+$/, ""), f.etiqueta, ...(f.opciones || [])); for (const b of f.botones || []) mas(b[0]) }
    for (const w in Cat.tipos) { mas(Cat.nombre(w)); for (const x of Cat.variantes(w)) mas(x[1]); for (const o of Cat.opciones(w)) { mas(o[2]); if (o[1] === "op") for (const y of o[4]) mas(y[1]) } }
    for (const l of Looks.lista) mas(l[1]); for (const k in Piezas.catalogo) mas(Piezas.nombre(k)); for (const e of Ejemplos.lista) mas(e[1]); for (const f of r) for (const x of f.acciones || []) mas(x[1])
    process.stdout.write(JSON.stringify([...v])); process.exit(0)
}
console.log(JSON.stringify({ filas: r.length, pestanas: pest, malas }))
