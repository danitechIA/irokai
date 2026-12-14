// Carga los .js de QML (sin .pragma/.import) y genera TODAS las filas del Centro con datos de mentira:
// cualquier error de JavaScript en una pestaña sale aquí, sin abrir el escritorio. Lo usa test_centro_filas.py.
const fs = require("fs"), path = require("path")
const S = path.join(__dirname, "..", "..", "..", "shell")
function cargar(f, extra) {
    const src = fs.readFileSync(path.join(S, f), "utf8").replace(/^\.pragma.*$/mg, "").replace(/^\.import.*$/mg, "")
    const m = {}; new Function("m", ...Object.keys(extra || {}), src + "\n;for (const k of ['lista','barraConPiezas','barraLateral','tipos','catalogo','defecto','filas','opciones','opcion','tono','nombre','icono','variantes','opcionesDe','aplica','redondo','compartibles','validar','etiqueta','defecto','coincide','plano','packs']) { try { m[k] = eval(k) } catch (e) {} }")(m, ...Object.values(extra || {}))
    return m
}
const Esq = cargar("nucleo/Esquema.js"), Piezas = cargar("modulos/barra/Piezas.js"), Cat = cargar("modulos/widgets/Catalogo.js"), Looks = cargar("nucleo/Looks.js"), Ejemplos = cargar("modulos/centro/Ejemplos.js")
const F = cargar("modulos/centro/Filas.js", { Esq, Piezas, Cat, Looks, Ejemplos })
const a = {}; for (const e of Esq.lista()) a[e.k] = e.def
a.widgets = [{ tipo: "imagen", x: 0.5, y: 0.5, uid: "x" }, { tipo: "dia", x: 0.2, y: 0.2 }].concat(Object.keys(Cat.tipos).map(t => ({ tipo: t, x: 0.5, y: 0.5 })))
a.calendarios = ["https://ejemplo.invalid/basic.ics"]
a.barra2Activa = true          // también las filas de la segunda barra
const A = { a, fijar() {}, guardar() {}, ponerLook() {}, restablecer() {}, restablecerPestana() {}, esDeFabrica: () => true }
const C = { c: { ESTETICA_AUTO: "si", SONIDOS: "si" }, x: { COLORES_INTENSIDAD: "normal", FONDO_AUTO: "no", TOUCHPAD: "si", RATON_VELOCIDAD: "0.000000" },
            d: { estilo: "samurai", perfiles: ["Uno", "Dos"], pantallas: { modo: "ambas", pos: "derecha" }, hz: "max", modo: "normal", grabando: false },
            arranque: [{ id: "a", nombre: "Algo", origen: "servicio", activo: true, necesario: false, impacto: "alto", ram: 30 }, { id: "b", nombre: "Necesario", origen: "App", necesario: true }],
            editor: { valores: { NOMBRE: "X", KANJI: "侍", COLORES: "wallpaper vibrant", ACENTO: "c62828", PALETA_IMAGEN: "si", FIJA: "no", ANIMACION: "fluida", REDONDEO: "6", BORDE: "2", HUECOS: "5 12" },
                      esquemas: ["wallpaper vibrant", "builtin Nord"], animaciones: ["fluida", "suave"], editada: true },
            ajuste() {}, orden() {}, ponerPaleta() {}, editar() {}, restablecerEstilo() {}, cambiarArranque() {} }
const P = { irA() {}, panel() {}, terminal() {}, irokai() {}, ejecutar() {}, ver() {}, cerrar() {}, home: "/home/x", pantallas: ["eDP-1", "HDMI-A-1"], enfocada: "HDMI-A-1" }
const W = { lista: a.widgets, editando: false, quitar() {}, cambiar() {}, anadir() {}, ponerPack() {}, deshacerPack() {}, antesPack: null }
const Pantalla = { presentando: false, presentar(v) { this.presentando = v } }
const r = F.filas(C, A, P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: true }, Tiempo: { error: "", hay: false }, Apps: { porId: (id) => ({ name: id }), buscar: () => [{ id: "spotify" }] }, Dock: { mover() {}, alternarFijada() {} } })
// sin Irokai 2 (instalación nueva) no sale «Traer los de Irokai 2»
if (F.filas(C, A, P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: false }, Tiempo: { error: "", hay: false }, Apps: { porId: () => null, buscar: () => [] }, Dock: { mover() {}, alternarFijada() {} } }).some(f => f.t === "Traer los de Irokai 2")) { console.error("sale «Traer los de Irokai 2» sin Irokai 2"); process.exit(1) }
const malas = []
for (const f of r) {
    if (!f.p || !f.s || !f.t || f.tipo === undefined) malas.push("incompleta: " + JSON.stringify(f).slice(0, 120))
    if (f.tipo === "opciones" && (!Array.isArray(f.opciones) || f.opciones.length !== (f.valores || []).length)) malas.push("opciones mal: " + f.t)
    if (f.tipo === "numero" && !(f.max > f.min)) malas.push("número mal: " + f.t)
    for (const k of ["cambiar", "hacer"]) if (k in f && typeof f[k] !== "function") malas.push(k + " no es función: " + f.t)
    try { if (f.cambiar) f.cambiar(f.tipo === "interruptor" ? !f.valor : (f.valores ? f.valores[0] : f.min !== undefined ? f.min : "x")); if (f.hacer) f.hacer()
          if (f.botones) for (const b of f.botones) b[1]() } catch (e) { malas.push("al pulsar «" + f.t + "»: " + e.message) }
}
// los escritorios de ejemplo solo usan looks, estéticas y widgets que existen
for (const e of Ejemplos.lista) {
    if (!Looks.lista.some(l => l[0] === e[4])) malas.push("ejemplo " + e[0] + ": no existe el look " + e[4])
    if (!fs.existsSync(path.join(S, "..", "share", "estilos", e[5] + ".conf"))) malas.push("ejemplo " + e[0] + ": no existe la estética " + e[5])
    for (const w of e[6]) if (!Cat.tipos[w.tipo]) malas.push("ejemplo " + e[0] + ": no existe el widget " + w.tipo)
}
// cada opción de widget con un valor de serie válido (número dentro de su rango, opción entre las suyas)
for (const t in Cat.tipos) for (const o of Cat.opciones(t)) {
    if (o[1] === "num" && !(o[3] >= o[4][0] && o[3] <= o[4][1])) malas.push("widget " + t + "." + o[0] + ": " + o[3] + " fuera de " + o[4])
    if (o[1] === "op" && !o[4].some(x => x[0] === o[3])) malas.push("widget " + t + "." + o[0] + ": «" + o[3] + "» no está entre sus opciones")
    if (o[1] === "si" && typeof o[3] !== "boolean") malas.push("widget " + t + "." + o[0] + ": no es sí/no")
}
for (const t in Cat.tipos) for (const v of Cat.variantes(t)) if (!v[0] || !v[1]) malas.push("widget " + t + ": variante sin nombre")
// ajustes que dependen de otro (mostrarSi): las horas de la luz nocturna solo sin «del atardecer al amanecer»; el texto del sello solo con «Mi texto»
const conA = (cambios) => F.filas(C, Object.assign({}, A, { a: Object.assign({}, a, cambios) }), P, { Widgets_: W, Pantalla, Irokai: { vieneDe2: true }, Tiempo: { error: "", hay: false }, Apps: { porId: () => null, buscar: () => [] }, Dock: { mover() {}, alternarFijada() {} } })
const hay = (filas, t) => filas.some(f => f.t === t)
if (!hay(conA({ luzSol: false, luzNocturnaHorario: true }), "Desde las")) malas.push("mostrarSi: falta «Desde las» con horario propio")
if (hay(conA({ luzSol: true }), "Desde las")) malas.push("mostrarSi: sale «Desde las» con «Del atardecer al amanecer»")
if (hay(conA({ luzNocturnaHorario: false }), "Del atardecer al amanecer")) malas.push("mostrarSi: sale «Del atardecer…» con la luz todo el día")
if (hay(conA({ barraLogo: "kanji" }), "Texto del sello") || !hay(conA({ barraLogo: "texto" }), "Texto del sello")) malas.push("mostrarSi: «Texto del sello» no sigue a «Sello de la izquierda»")
// el deslizador a 0 dice qué significa
if (Esq.etiqueta("bloquearTras", 0) !== "Nunca" || Esq.etiqueta("widgetsRejilla", 0) !== "Libre" || Esq.etiqueta("notifDuracion", 5000) !== "5 s") malas.push("etiquetas: 0 o ms mal dichos")
const pest = [...new Set(r.map(f => f.p))]
// el buscador del Centro (misma regla que CentroPanel.qml): lo que alguien escribiría tiene que encontrar algo
for (const q of ["tienda", "esquinas", "hot corner", "generar fondo", "presentacion", "luz teclado", "aurora", "tema claro", "wifi", "bluetooth", "brillo", "no molestar",
                 "segunda barra", "idioma", "atajos", "perfil", "monitor externo", "anotar", "dock", "transparencia", "reloj", "widgets",
                 "fuente", "blur", "fondo animado", "soporte", "copia de seguridad", "inicio automatico", "resolucion", "firefox", "wallpaper", "lock", "sleep",
                 "24 horas", "version", "deshacer", "segundo monitor", "proyector", "japones"]) {
    if (!r.some(f => F.coincide(f, q)))
        malas.push("el buscador no encuentra «" + q + "»")
}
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
console.log(JSON.stringify({ filas: r.length, pestanas: pest, malas }))
