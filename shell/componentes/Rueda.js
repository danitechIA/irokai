.pragma library
// Rueda del ratón → pasos. Un ratón da ±120 por muesca; un touchpad (o rueda de alta resolución), muchos eventos pequeños:
// antes cada uno era un paso entero y dos dedos saltaban 8 escritorios o subían el volumen un 40 %.
// pasos(acumulado, delta) → { acum: lo que sobra, pasos: [+1/-1, …] }   (+1 = arriba / derecha)
function pasos(acum, d) {
    const r = []
    if (Math.abs(d) >= 120) {                       // muesca de ratón: un paso por cada 120, sin arrastrar restos
        for (let i = 0; i < Math.floor(Math.abs(d) / 120); i++) r.push(d > 0 ? 1 : -1)
        return { acum: 0, pasos: r }
    }
    if (acum !== 0 && Math.sign(acum) !== Math.sign(d)) acum = 0   // cambio de sentido: empieza de cero
    acum += d
    while (Math.abs(acum) >= 120) { const s = acum > 0 ? 1 : -1; acum -= s * 120; r.push(s) }
    return { acum: acum, pasos: r }
}
