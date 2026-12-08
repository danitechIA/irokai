.pragma library
// Órdenes de Hyprland en su configuración Lua (0.55+). Separado de Hypr.qml para poder probarlo sin el escritorio
// (dev/ci/pruebas/hypr_lua.js). Cada función devuelve el texto que se manda con «dispatch» o «hyprctl eval».
function q(s) { return JSON.stringify(String(s)) }                       // cadena entre comillas, válida en Lua
function dir(a) { const s = String(a); return s.startsWith("0x") ? s : "0x" + s }
function valor(v) { return (typeof v === "number" || typeof v === "boolean") ? String(v) : q(v) }
function escritorio(e) { return "hl.dsp.focus({ workspace = " + (typeof e === "number" ? e : q(e)) + " })" }
function enfocar(d) { return "hl.dsp.focus({ window = " + q("address:" + dir(d)) + " })" }
function cerrar(d) { return "hl.dsp.window.close({ window = " + q("address:" + dir(d)) + " })" }
function mover(ws, d) { return "hl.dsp.window.move({ workspace = " + q(ws) + ", window = " + q("address:" + dir(d)) + ", follow = false })" }
function pantallas(encender) { return "hl.dsp.dpms({ action = " + q(encender ? "on" : "off") + " })" }
// «decoration:screen_shader», "/ruta" → hl.config({ decoration = { screen_shader = "/ruta" } })
function config(opcion, v) {
    const partes = String(opcion).split(":").filter(p => /^[A-Za-z_][A-Za-z0-9_]*$/.test(p))
    if (!partes.length) return ""
    let t = valor(v)
    for (let i = partes.length - 1; i >= 0; i--) t = "{ " + partes[i] + " = " + t + " }"
    return "hl.config(" + t + ")"
}
