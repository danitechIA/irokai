.pragma library
// Two-letter code of a keyboard layout from the name the compositor gives ("Spanish", "English (US)", "German (Switzerland)").
// The first two letters aren't the code: "Spanish" was shown as "SP" and "German" as "GE".
const CODIGOS = { spanish: "ES", english: "EN", french: "FR", german: "DE", italian: "IT", portuguese: "PT", japanese: "JA", russian: "RU",
    catalan: "CA", polish: "PL", dutch: "NL", swedish: "SV", norwegian: "NO", danish: "DA", finnish: "FI", greek: "EL", turkish: "TR",
    ukrainian: "UK", czech: "CS", slovak: "SK", hungarian: "HU", romanian: "RO", korean: "KO", chinese: "ZH", arabic: "AR", hebrew: "HE",
    croatian: "HR", serbian: "SR", bulgarian: "BG", icelandic: "IS", latvian: "LV", lithuanian: "LT", estonian: "ET", slovenian: "SL" }
function corto(nombre) {
    const t = String(nombre || "").trim(); if (!t) return ""
    // an English variant is told apart by its country: "English (US)" → US, "English (UK)" → UK
    const pais = /^English \((US|UK)/.exec(t); if (pais) return pais[1]
    const clave = t.split(/[ (,]/)[0].toLowerCase()
    return CODIGOS[clave] || t.slice(0, 2).toUpperCase()
}
// "English (US)" → { lengua: "English", variante: "US" }; "Spanish" → { lengua: "Spanish", variante: "" }
function partes(nombre) {
    const m = /^([^(]*?)\s*(?:\((.*)\))?\s*$/.exec(String(nombre || "").trim())
    return m ? { lengua: m[1], variante: m[2] || "" } : { lengua: String(nombre || ""), variante: "" }
}
