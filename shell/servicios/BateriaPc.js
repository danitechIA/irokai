.pragma library
// Batería del portátil: aviso al 20 %, al 10 % y al 5 % (este, urgente), una vez cada uno por descarga;
// al enchufar el cargador se vuelve a armar. Antes v3 no avisaba (Noctalia sí).
// pc 0-100 · enBateria · avisado: el último umbral avisado (101 = ninguno) → {aviso: null|{pc, urgente, titulo, texto}, avisado}
function revisar(pc, enBateria, avisado, minutos) {
    if (!enBateria) return { aviso: null, avisado: 101 }
    const umbral = pc <= 5 ? 5 : pc <= 10 ? 10 : pc <= 20 ? 20 : 0
    if (!umbral || umbral >= avisado) return { aviso: null, avisado: avisado }
    const queda = minutos > 0 ? " · quedan " + (minutos >= 60 ? Math.floor(minutos / 60) + " h " + (minutos % 60) + " min" : minutos + " min") + " aprox." : ""
    return { avisado: umbral, aviso: { pc: pc, urgente: umbral === 5, titulo: "Batería al " + pc + " %",
             texto: (umbral === 5 ? "Enchufa el cargador ya: el portátil se apagará pronto" : umbral === 10 ? "Enchufa el cargador pronto" : "Los efectos caros se apagan para que dure más") + queda } }
}

// Una línea para el monitor del sistema: «72 % · quedan 3 h 10 min · salud 72 % (dura menos que nueva)»
// b: { pc 0-100, estado: "cargando"|"descargando"|"llena"|"", salud: 0-100 (o <0 si no se sabe), seg: hasta vaciarse o llenarse }
function resumen(b) {
    const t = (s) => s >= 3600 ? Math.floor(s / 3600) + " h " + Math.round(s % 3600 / 60) + " min" : Math.max(1, Math.round(s / 60)) + " min"
    const partes = [Math.round(b.pc) + " %"]
    if (b.estado === "llena") partes.push("cargada")
    else if (b.estado === "cargando") partes.push(b.seg > 0 ? "llena en " + t(b.seg) : "cargando")
    else if (b.estado === "descargando" && b.seg > 0) partes.push("quedan " + t(b.seg))
    if (b.salud >= 0) partes.push("salud " + Math.round(b.salud) + " %" + (b.salud < 60 ? " (muy gastada: piensa en cambiarla)" : b.salud < 80 ? " (dura menos que nueva)" : ""))
    return partes.join(" · ")
}
