.pragma library
// Modo archivos del lanzador («/» + nombre), con fd.

// Lo escrito → expresión de fd. Cada palabra literal (antes «c++» o «foto (1)» se leían como expresión regular:
// «c++» sacaba cualquier archivo con una «c» y «foto (1)» no encontraba nada) y en orden con lo que sea entre ellas
// («factura enero» → factura_enero.pdf, «Factura de enero.odt»).
function patron(q) {
    return String(q || "").trim().split(/\s+/).filter(x => x).map(x => x.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*")
}

// Una línea de fd → { ruta, nombre, carpeta }. fd 10 marca las carpetas con «/» al final (el nombre salía vacío).
function entrada(linea) {
    const carpeta = linea.endsWith("/")
    const ruta = carpeta ? linea.replace(/\/+$/, "") : linea
    return { ruta: ruta, nombre: ruta.split("/").pop(), carpeta: carpeta }
}
