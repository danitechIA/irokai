.pragma library
// Launcher calculator (qalc): typed text → what qalc understands, and its answer → what's shown.
// qalc runs with LC_ALL=C (decimal point) whatever the system language: with Spanish "0.1+0.2" gave 3 (the dot was a thousands separator).

// "15% de 80" → (15/100)*80: qalc reads "%" as modulo and gave "rem(15; …)"
// "5 km a mi" → "to -mi": no mixed units ("3 mi + 188 yd + 2,39 in"); lowercase °c/°f weren't understood
// decimal comma → point
// Spanish unit names → qalc's ("3 horas a minutos" gave nonsense units)
const UNIDADES = { horas: "h", hora: "h", minutos: "min", minuto: "min", segundos: "s", segundo: "s", dias: "d", "días": "d", dia: "d", "día": "d",
    semanas: "week", semana: "week", meses: "month", mes: "month", "años": "year", "año": "year", metros: "m", metro: "m",
    kilometros: "km", "kilómetros": "km", centimetros: "cm", "centímetros": "cm", millas: "mi", milla: "mi", pies: "ft", pie: "ft",
    pulgadas: "in", pulgada: "in", kilos: "kg", kilo: "kg", kilogramos: "kg", gramos: "g", gramo: "g", libras: "lb", libra: "lb",
    litros: "L", litro: "L", mililitros: "mL", euros: "EUR", euro: "EUR", "dólares": "USD", dolares: "USD", "dólar": "USD", dolar: "USD" }
// Thousands: with both signs the last one is the decimal ("1.234,5", "1,234.5"); in English a comma before three digits is one too
function miles(t, ingles) {
    return t.replace(/\d+(?:[.,]\d+)+/g, (n) => {
        const p = n.lastIndexOf("."), c = n.lastIndexOf(",")
        if (p >= 0 && c >= 0) return p > c ? n.replace(/,/g, "") : n.replace(/\./g, "").replace(",", ".")
        return ingles && /^\d{1,3}(,\d{3})+$/.test(n) ? n.replace(/,/g, "") : n
    })
}
// "5 km in mi": "in" is also inches, so it only means "to" between two units, at the end
function preparar(expr, ingles) {
    return miles(String(expr || ""), ingles)
        .replace(/([^\s\d]|\d\s*°?[a-z]+)\s+in\s+(?!(?:to|a|en|in)\b)([^\s\d]+)\s*$/i, "$1 to $2")
        .replace(/(\d+(?:[.,]\d+)?)\s*%\s*(?:de|of|del)\s+/gi, "($1/100)*")
        .replace(/[a-záéíóúñ]+/gi, (w) => UNIDADES[w.toLowerCase()] || w)
        .replace(/°([cf])\b/gi, (m, x) => "°" + x.toUpperCase())
        .replace(/\b(to|a|en)\s+(?=[^\s\-+?])/i, "to -")
        .replace(/to -([cf])\b/i, (m, x) => "to -°" + x.toUpperCase())       // "20 °c a f": a lone f means °F
        .replace(/(\d),(\d)/g, "$1.$2")
}

// Worth asking qalc? Without any digit (other than pi and e), no: "hola" gave "10 B·m⁵"
function calculable(expr) { const t = String(expr || "").trim(); return /\d/.test(t) || /^(pi|π|e)$/i.test(t) }

// qalc's answer with a decimal comma (a point in English); "" if it's useless (an error, or it just echoes the input: "1/0" → "1 / 0")
function resultado(salida, escrito, ingles) {
    const t = ingles ? String(salida || "").trim() : String(salida || "").trim().replace(/(\d)\.(\d)/g, "$1,$2")
    if (!t || t.indexOf("error") >= 0) return ""
    const plano = (x) => String(x).replace(/\s/g, "").replace(/(\d)\.(\d)/g, "$1,$2")
    return plano(t) === plano(ingles ? miles(String(escrito), true) : escrito) ? "" : t
}
