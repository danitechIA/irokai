.pragma library
// Mouse wheel → steps. A mouse sends ±120 per notch; a touchpad (or a high-resolution wheel) many small events.
// Counting each event as a full step made a two-finger swipe jump 8 workspaces or raise the volume by 40 %.
// pasos(accumulated, delta) → { acum: remainder, pasos: [+1/-1, …] }   (+1 = up / right)
function pasos(acum, d) {
    const r = []
    if (Math.abs(d) >= 120) {                       // mouse notch: one step per 120, no carry-over
        for (let i = 0; i < Math.floor(Math.abs(d) / 120); i++) r.push(d > 0 ? 1 : -1)
        return { acum: 0, pasos: r }
    }
    if (acum !== 0 && Math.sign(acum) !== Math.sign(d)) acum = 0   // direction changed: start from zero
    acum += d
    while (Math.abs(acum) >= 120) { const s = acum > 0 ? 1 : -1; acum -= s * 120; r.push(s) }
    return { acum: acum, pasos: r }
}
