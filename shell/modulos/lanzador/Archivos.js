.pragma library
// Launcher file mode ("/" + name), using fd.

// Typed text → fd expression. Each word is literal ("c++" or "foto (1)" used to be read as a regex:
// "c++" matched any file with a "c" and "foto (1)" found nothing), in order, with anything in between
// ("factura enero" → factura_enero.pdf, "Factura de enero.odt").
function patron(q) {
    return String(q || "").trim().split(/\s+/).filter(x => x).map(x => x.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*")
}

// One fd line → { ruta, nombre, carpeta }. fd 10 marks folders with a trailing "/" (the name came out empty).
function entrada(linea) {
    const carpeta = linea.endsWith("/")
    const ruta = carpeta ? linea.replace(/\/+$/, "") : linea
    return { ruta: ruta, nombre: ruta.split("/").pop(), carpeta: carpeta }
}
