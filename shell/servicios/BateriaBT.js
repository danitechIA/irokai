.pragma library
// Batería de los dispositivos Bluetooth (auriculares, ratón…): un aviso al bajar del 15 % y otro al 5 %, una vez cada uno
// por conexión; al cargar por encima del 30 % o desconectarse, se puede volver a avisar.
// dispositivos: [{id, nombre, conectado, hay, nivel 0-1}] · avisados: {id: 15|5} → {avisar: [{nombre, pc}], avisados}
function revisar(dispositivos, avisados) {
    const nuevo = {}, avisar = []
    for (const d of dispositivos) {
        if (!d.conectado || !d.hay) continue
        const pc = Math.round(d.nivel * 100), antes = avisados[d.id]
        if (pc > 30) continue
        let umbral = pc <= 5 ? 5 : pc <= 15 ? 15 : 0
        if (umbral && (antes === undefined || umbral < antes)) { avisar.push({ nombre: d.nombre, pc: pc }); nuevo[d.id] = umbral }
        else if (antes !== undefined) nuevo[d.id] = antes
    }
    return { avisar: avisar, avisados: nuevo }
}
