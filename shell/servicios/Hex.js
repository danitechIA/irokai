.pragma library
// Texto del portapapeles en hexadecimal (UTF-8) → texto. Si la copia se cortó a mitad de un carácter (más de 200 KB,
// con tildes o emoji justo en el corte), se quitan los bytes sueltos del final; antes se perdía la copia entera.
function texto(hex) {
    const h = String(hex || "").trim().replace(/[^0-9a-fA-F]/g, "")
    let pares = h.slice(0, h.length - h.length % 2).replace(/(..)/g, "%$1")
    for (let i = 0; i < 4; i++) {
        try { return decodeURIComponent(pares) } catch (e) { pares = pares.slice(0, -3) }
    }
    return ""
}
