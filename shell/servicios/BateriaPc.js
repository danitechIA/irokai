.pragma library
// minutes → "3 h", "3 h 10 min" (rounding hours and minutes apart gave "1 h 60 min")
function tiempo(min) { const h = Math.floor(min / 60), m = min % 60; return h && !m ? h + " h" : (h ? h + " h " : "") + m + " min" }
// Laptop battery: notice at 20 %, 10 % and 5 % (the last one urgent), once each per discharge;
// plugging in the charger re-arms them.
// pc 0-100 · enBateria · avisado: last threshold notified (101 = none) → {aviso: null|{pc, urgente, titulo, texto}, avisado}
function revisar(pc, enBateria, avisado, minutos) {
    if (!enBateria) return { aviso: null, avisado: 101 }
    const umbral = pc <= 5 ? 5 : pc <= 10 ? 10 : pc <= 20 ? 20 : 0
    if (!umbral || umbral >= avisado) return { aviso: null, avisado: avisado }
    const queda = minutos > 0 ? " · quedan " + tiempo(minutos) + " aprox." : ""
    return { avisado: umbral, aviso: { pc: pc, urgente: umbral === 5, titulo: "Batería al " + pc + " %",
             texto: (umbral === 5 ? "Enchufa el cargador ya: el portátil se apagará pronto" : umbral === 10 ? "Enchufa el cargador pronto" : "Los efectos caros se apagan para que dure más") + queda } }
}

// One line for the system monitor: "72 % · quedan 3 h 10 min · salud 72 % (dura menos que nueva)"
// b: { pc 0-100, estado: "cargando"|"descargando"|"llena"|"", salud: 0-100 (or <0 if unknown), seg: until empty or full }
function resumen(b) {
    const t = (s) => tiempo(Math.max(1, Math.round(s / 60)))
    const partes = [Math.round(b.pc) + " %"]
    if (b.estado === "llena") partes.push("cargada")
    else if (b.estado === "cargando") partes.push(b.seg > 0 ? "llena en " + t(b.seg) : "cargando")
    else if (b.estado === "descargando" && b.seg > 0) partes.push("quedan " + t(b.seg))
    if (b.salud >= 0) partes.push("salud " + Math.round(b.salud) + " %" + (b.salud < 60 ? " (muy gastada: piensa en cambiarla)" : b.salud < 80 ? " (dura menos que nueva)" : ""))
    return partes.join(" · ")
}
