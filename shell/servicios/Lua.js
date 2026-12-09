.pragma library
// Hyprland commands for its Lua config (0.55+). Kept apart from Hypr.qml so it can be tested without the desktop
// (dev/ci/pruebas/hypr_lua.js). Each function returns the text sent with "dispatch" or "hyprctl eval".
function q(s) { return JSON.stringify(String(s)) }                       // quoted string, valid in Lua
function dir(a) { const s = String(a); return s.startsWith("0x") ? s : "0x" + s }
function valor(v) { return (typeof v === "number" || typeof v === "boolean") ? String(v) : q(v) }
function escritorio(e) { return "hl.dsp.focus({ workspace = " + (typeof e === "number" ? e : q(e)) + " })" }
function enfocar(d) { return "hl.dsp.focus({ window = " + q("address:" + dir(d)) + " })" }
function cerrar(d) { return "hl.dsp.window.close({ window = " + q("address:" + dir(d)) + " })" }
function mover(ws, d) { return "hl.dsp.window.move({ workspace = " + q(ws) + ", window = " + q("address:" + dir(d)) + ", follow = false })" }
function pantalla(m) { return "hl.dsp.focus({ monitor = " + q(m) + " })" }
function aPantalla(m, d) { return "hl.dsp.window.move({ monitor = " + q(m) + ", window = " + q("address:" + dir(d)) + " })" }
function pantallas(encender) { return "hl.dsp.dpms({ action = " + q(encender ? "on" : "off") + " })" }
// "decoration:screen_shader", "/path" → hl.config({ decoration = { screen_shader = "/path" } })
function config(opcion, v) {
    const partes = String(opcion).split(":").filter(p => /^[A-Za-z_][A-Za-z0-9_]*$/.test(p))
    if (!partes.length) return ""
    let t = valor(v)
    for (let i = partes.length - 1; i >= 0; i--) t = "{ " + partes[i] + " = " + t + " }"
    return "hl.config(" + t + ")"
}
