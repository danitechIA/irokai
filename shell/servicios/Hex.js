.pragma library
// Clipboard text in hex (UTF-8) → text. If the copy was cut in the middle of a character (over 200 KB,
// with accents or emoji right at the cut), the stray trailing bytes are dropped instead of losing the whole copy.
function texto(hex) {
    const h = String(hex || "").trim().replace(/[^0-9a-fA-F]/g, "")
    let pares = h.slice(0, h.length - h.length % 2).replace(/(..)/g, "%$1")
    for (let i = 0; i < 4; i++) {
        try { return decodeURIComponent(pares) } catch (e) { pares = pares.slice(0, -3) }
    }
    return ""
}
