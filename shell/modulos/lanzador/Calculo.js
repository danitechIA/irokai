.pragma library
// Calculadora del lanzador (qalc): lo escrito → lo que entiende qalc, y su respuesta → lo que se enseña.
// qalc va con LC_ALL=C (punto decimal) en cualquier idioma del sistema: con el español «0.1+0.2» daba 3 (el punto era de miles).

// «15% de 80» → (15/100)*80: qalc lee «%» como resto y daba «rem(15; …)»
// «5 km a mi» → «to -mi»: sin unidades mezcladas (antes «3 mi + 188 yd + 2,39 in»); °c/°f en minúscula no los entendía
// decimales con coma → punto
// unidades en español → las de qalc («3 horas a minutos» daba un disparate de unidades)
const UNIDADES = { horas: "h", hora: "h", minutos: "min", minuto: "min", segundos: "s", segundo: "s", dias: "d", "días": "d", dia: "d", "día": "d",
    semanas: "week", semana: "week", meses: "month", mes: "month", "años": "year", "año": "year", metros: "m", metro: "m",
    kilometros: "km", "kilómetros": "km", centimetros: "cm", "centímetros": "cm", millas: "mi", milla: "mi", pies: "ft", pie: "ft",
    pulgadas: "in", pulgada: "in", kilos: "kg", kilo: "kg", kilogramos: "kg", gramos: "g", gramo: "g", libras: "lb", libra: "lb",
    litros: "L", litro: "L", mililitros: "mL", euros: "EUR", euro: "EUR", "dólares": "USD", dolares: "USD", "dólar": "USD", dolar: "USD" }
function preparar(expr) {
    return String(expr || "")
        .replace(/(\d+(?:[.,]\d+)?)\s*%\s*(?:de|of|del)\s+/gi, "($1/100)*")
        .replace(/[a-záéíóúñ]+/gi, (w) => UNIDADES[w.toLowerCase()] || w)
        .replace(/°([cf])\b/gi, (m, x) => "°" + x.toUpperCase())
        .replace(/\b(to|a|en)\s+(?=[^\s\-+?])/i, "to -")
        .replace(/to -([cf])\b/i, (m, x) => "to -°" + x.toUpperCase())       // «20 °c a f»: la f sola es °F
        .replace(/(\d),(\d)/g, "$1.$2")
}

// ¿Merece la pena preguntar a qalc? Sin ninguna cifra (salvo pi y e), no: «hola» daba «10 B·m⁵»
function calculable(expr) { const t = String(expr || "").trim(); return /\d/.test(t) || /^(pi|π|e)$/i.test(t) }

// la respuesta de qalc, con coma decimal; "" si no sirve (error, o repite lo escrito: «1/0» → «1 / 0»)
function resultado(salida, escrito) {
    const t = String(salida || "").trim().replace(/(\d)\.(\d)/g, "$1,$2")
    if (!t || t.indexOf("error") >= 0) return ""
    const plano = (x) => String(x).replace(/\s/g, "").replace(/(\d)\.(\d)/g, "$1,$2")
    return plano(t) === plano(escrito) ? "" : t
}
