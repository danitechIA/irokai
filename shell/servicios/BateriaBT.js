.pragma library
// Battery of Bluetooth devices (headphones, mouse…): one notice below 15 % and another at 5 %, once each
// per connection; after charging above 30 % or disconnecting, they can fire again.
// devices: [{id, nombre, conectado, hay, nivel 0-1}] · avisados: {id: 15|5} → {avisar: [{nombre, pc}], avisados}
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
