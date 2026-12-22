.pragma library
// Overview: how many workspaces per row make the thumbnails largest in the room there is (four in a row left most of a
// small screen empty; two by two they are half as big again). Returns { cols, ancho }.
function mejor(n, ancho, alto, proporcion, hueco, pie, tope) {
    let r = { cols: Math.max(1, n), ancho: 0, huecos: 0 }
    for (let c = n; c >= 1; c--) {
        const filas = Math.ceil(n / c)
        const w = Math.min(tope, (ancho - (c - 1) * hueco) / c, ((alto - (filas - 1) * hueco) / filas - pie) * proporcion)
        const huecos = filas * c - n           // same size: the one with fewer empty places (2+2, not 3+1)
        if (w > r.ancho + 1 || (w > r.ancho - 1 && huecos < r.huecos)) r = { cols: c, ancho: w, huecos: huecos }
    }
    return { cols: r.cols, ancho: Math.max(120, Math.floor(r.ancho)) }
}
