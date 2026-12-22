.pragma library
// What each compositor says → one common snapshot. Pure functions, tested without a desktop
// (dev/ci/pruebas/compositores.js). Snapshot:
//   { monitores: [{name, x, y, ancho, alto, scale, make, model, activo (workspace key), enfocado}],
//     espacios:  [{clave, id, name, monitor (name), urgent, completa}],
//     ventanas:  [{address, title, clase, espacio (key), at: [x, y], size: [w, h], urgent, orden}], activa: address }
// Workspace ids follow Irokai's rule: ten per display (1-10, 11-20…), so bars, dock and overview work unchanged.

// Which engine to use. env: function name → value ("" if missing)
function motor(env) {
    const forzado = env("IROKAI_COMPOSITOR")
    if (["hyprland", "niri", "sway", "wayfire", "generico"].indexOf(forzado) >= 0) return forzado
    // the innermost session wins: a nested sway inherits its host's variables, so look at the desktop's name first
    const d = String(env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
    if (d.indexOf("niri") >= 0 && env("NIRI_SOCKET")) return "niri"
    if (d.indexOf("sway") >= 0 && env("SWAYSOCK")) return "sway"
    if (d.indexOf("wayfire") >= 0 && env("WAYFIRE_SOCKET")) return "wayfire"
    if (d.indexOf("hyprland") >= 0 && env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland"
    if (d.indexOf("labwc") >= 0) return "generico"
    if (env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland"
    if (env("NIRI_SOCKET")) return "niri"
    if (env("SWAYSOCK")) return "sway"
    if (env("WAYFIRE_SOCKET")) return "wayfire"
    return "generico"
}

// Displays: built-in panel first, then left to right (same order as IROKAI_BASE_PANTALLA in irokai-atajos.lua)
function ordenar(ms) {
    const interna = (m) => /^(eDP|LVDS|DSI)/.test(m.name) ? 0 : 1
    return ms.slice().sort((a, b) => interna(a) - interna(b) || a.x - b.x || a.y - b.y || (a.name < b.name ? -1 : 1))
}

// ── niri ──
// Keeps the state of the event stream. Returns "" (nothing to do), "escena" (something visible changed) or
// "teclado" (keyboard layout).
function niriInicio() { return { espacios: {}, ventanas: {}, activa: null, salidas: {}, teclados: [], teclado: 0 } }
function niriEvento(e, ev) {
    const que = Object.keys(ev || {})[0], d = ev ? ev[que] : null
    switch (que) {
    case "WorkspacesChanged": e.espacios = {}; for (const w of d.workspaces) e.espacios[w.id] = w; return "escena"
    case "WorkspaceActivated": {
        const w = e.espacios[d.id]; if (!w) return ""
        for (const k in e.espacios) { const o = e.espacios[k]; if (o.output === w.output) o.is_active = o.id === d.id; if (d.focused) o.is_focused = o.id === d.id }
        return "escena"
    }
    case "WorkspaceUrgencyChanged": if (e.espacios[d.id]) e.espacios[d.id].is_urgent = d.urgent; return "escena"
    case "WindowsChanged": e.ventanas = {}; e.activa = null
        for (const v of d.windows) { e.ventanas[v.id] = v; if (v.is_focused) e.activa = v.id }
        return "escena"
    case "WindowOpenedOrChanged": e.ventanas[d.window.id] = d.window; if (d.window.is_focused) e.activa = d.window.id; return "escena"
    case "WindowClosed": delete e.ventanas[d.id]; if (e.activa === d.id) e.activa = null; return "escena"
    case "WindowFocusChanged": e.activa = d.id === undefined ? null : d.id; return "escena"
    case "WindowUrgencyChanged": if (e.ventanas[d.id]) e.ventanas[d.id].is_urgent = d.urgent; return "escena"
    case "WindowLayoutsChanged": for (const c of d.changes) if (e.ventanas[c[0]]) e.ventanas[c[0]].layout = c[1]; return "escena"
    case "KeyboardLayoutsChanged": e.teclados = d.keyboard_layouts.names || []; e.teclado = d.keyboard_layouts.current_idx || 0; return "teclado"
    case "KeyboardLayoutSwitched": e.teclado = d.idx; return "teclado"
    }
    return ""
}
function niriEscena(e) {
    const ms = ordenar(Object.keys(e.salidas).map(n => { const s = e.salidas[n], l = s.logical; return l ? { name: n, x: l.x, y: l.y, ancho: l.width, alto: l.height, scale: l.scale, make: s.make || "", model: s.model || "", activo: null, enfocado: false } : null }).filter(m => m))
    const pos = {}; ms.forEach((m, i) => pos[m.name] = i)
    const espacios = []
    for (const k in e.espacios) {
        const w = e.espacios[k]; if (pos[w.output] === undefined) continue
        const m = ms[pos[w.output]]
        // niri has no limit of workspaces; past the tenth they'd fall in the next display's range
        const id = pos[w.output] * 10 + Math.min(10, w.idx)
        if (w.is_active) m.activo = String(w.id)
        if (w.is_focused) m.enfocado = true
        espacios.push({ clave: String(w.id), id: id, name: w.name || String(w.idx), monitor: w.output, urgent: !!w.is_urgent, completa: false, idx: w.idx })
    }
    espacios.sort((a, b) => a.id - b.id || a.idx - b.idx)
    const ventanas = Object.keys(e.ventanas).map(k => {
        const v = e.ventanas[k], l = v.layout || {}, c = l.pos_in_scrolling_layout
        return { address: String(v.id), title: v.title || "", clase: v.app_id || "", espacio: v.workspace_id === null || v.workspace_id === undefined ? null : String(v.workspace_id),
                 at: null, size: l.window_size || l.tile_size || null, urgent: !!v.is_urgent, flota: !!v.is_floating, orden: c ? c[0] * 1000 + c[1] : 1e6 + Number(k), columna: c ? c[0] : 0 }
    })
    // fullscreen isn't in niri's IPC: a tiled window as big as the display is (maximised ones leave the bar's room)
    for (const w of espacios) {
        const m = ms[pos[w.monitor]]
        const f = e.espacios[w.clave].active_window_id, v = ventanas.find(x => x.address === String(f))
        w.completa = !!v && !!v.size && v.size[0] >= m.ancho && v.size[1] >= m.alto
    }
    return repartir({ monitores: ms, espacios: espacios, ventanas: ventanas, activa: e.activa === null ? null : String(e.activa) })
}

// ── sway ── (get_tree + get_outputs)
function swayEscena(arbol, salidas) {
    const extra = {}; for (const s of salidas || []) extra[s.name] = s
    const ms = [], espacios = [], ventanas = []; let activa = null
    const hojas = (n, w, m) => {
        const hijos = (n.nodes || []).concat(n.floating_nodes || [])
        if (!hijos.length && n.type !== "workspace" && (n.pid || n.app_id || n.window)) {
            const p = n.window_properties || {}, r = n.rect || { x: 0, y: 0, width: 0, height: 0 }
            ventanas.push({ address: String(n.id), title: n.name || "", clase: n.app_id || p.class || "", espacio: w, at: [r.x, r.y], size: [r.width, r.height], urgent: !!n.urgent, flota: n.type === "floating_con", orden: ventanas.length })
            if (n.focused) activa = String(n.id)
            if (n.fullscreen_mode) { const e = espacios.find(x => x.clave === w); if (e) e.completa = true }
        }
        for (const h of hijos) hojas(h, w, m)
    }
    for (const o of arbol.nodes || []) {
        // the hidden output holds the scratchpad, which is where "minimised" windows go: they stay in the dock, on no workspace
        if (o.name === "__i3") { for (const w of o.nodes || []) hojas(w, null, null); continue }
        if (o.type !== "output") continue
        const s = extra[o.name] || {}
        if (s.active === false) continue
        const m = { name: o.name, x: o.rect.x, y: o.rect.y, ancho: o.rect.width, alto: o.rect.height, scale: s.scale || o.scale || 1, make: s.make || "", model: s.model || "", activo: null, enfocado: !!s.focused }
        for (const w of o.nodes || []) {
            if (w.type !== "workspace") continue
            const n = w.num !== undefined && w.num > 0 ? w.num : -1
            espacios.push({ clave: String(w.id), id: n, name: w.name, monitor: o.name, urgent: !!w.urgent, completa: false })
            if (s.current_workspace === w.name || o.current_workspace === w.name) m.activo = String(w.id)
            hojas(w, String(w.id), o.name)
        }
        ms.push(m)
    }
    espacios.sort((a, b) => a.id - b.id)
    return { monitores: ordenar(ms), espacios: espacios, ventanas: ventanas, activa: activa }
}

// sway numbers workspaces across all displays (the second screen starts on "2"). Irokai gives each display ten of its own:
// [[from, to]…] for the plain-numbered ones outside their display's range. Named ones ("3:web") are left alone.
function swayRenombrar(s) {
    const usados = {}, r = []; for (const w of s.espacios) usados[w.id] = true
    s.monitores.forEach((m, i) => { for (const w of s.espacios) {
        if (w.monitor !== m.name || w.id < 1 || w.name !== String(w.id) || Math.floor((w.id - 1) / 10) === i) continue
        for (let n = i * 10 + 1; n <= i * 10 + 10; n++) if (!usados[n]) { usados[n] = true; r.push([w.id, n]); break }
    } })
    return r
}

// ── Wayfire ── (share/wayfire_ipc.py: {salidas, vistas, foco, teclado}). Workspaces are a grid, counted by rows, and a window's
// position is relative to the workspace in view: one at x = -964 on a 1280 display is on the workspace to the left.
function wayfireEscena(e) {
    const ms = ordenar(e.salidas.map(s => ({ name: s.name, x: s.geometry.x, y: s.geometry.y, ancho: s.geometry.width, alto: s.geometry.height, scale: 1, make: "", model: "", activo: null, enfocado: s.id === e.foco })))
    const espacios = [], de = {}
    ms.forEach((m, i) => {
        const s = e.salidas.find(x => x.name === m.name), r = s.workspace; de[s.id] = { m: m, r: r }
        for (let n = 0; n < Math.min(10, r.grid_width * r.grid_height); n++) espacios.push({ clave: m.name + "/" + n, id: i * 10 + n + 1, name: String(n + 1), monitor: m.name, urgent: false, completa: false, idx: n })
        m.activo = m.name + "/" + Math.min(9, r.y * r.grid_width + r.x)
    })
    let activa = null
    const ventanas = e.vistas.map((v, i) => {
        const o = de[v["output-id"]], g = v.geometry, base = { address: String(v.id), title: v.title || "", clase: v["app-id"] || "", espacio: null, at: null, size: [g.width, g.height], urgent: false, orden: i }
        if (v.activated && !v.minimized) activa = String(v.id)
        if (!o || v.minimized) return base
        const m = o.m, r = o.r, tope = (n, max) => Math.max(0, Math.min(max - 1, n))
        // by its centre: one that sticks out a little is still on its own workspace
        const dx = Math.floor((g.x + g.width / 2) / m.ancho), dy = Math.floor((g.y + g.height / 2) / m.alto)
        const n = Math.min(9, v.sticky ? r.y * r.grid_width + r.x : tope(r.y + dy, r.grid_height) * r.grid_width + tope(r.x + dx, r.grid_width))
        base.espacio = m.name + "/" + n; base.at = [m.x + g.x - dx * m.ancho, m.y + g.y - dy * m.alto]
        if (v.fullscreen) espacios.find(x => x.clave === base.espacio).completa = true
        return base
    })
    return { monitores: ms, espacios: espacios, ventanas: ventanas, activa: activa }
}
// workspace id → {x, y, output-id}; null if the grid doesn't have it. pantalla: the display when the id is one of another's
function wayfireSitio(e, id, pantalla) {
    const ms = ordenar(e.salidas.map(s => ({ name: s.name, x: s.geometry.x, y: s.geometry.y }))), i = Math.floor((id - 1) / 10), n = (id - 1) % 10
    const m = ms[i]; if (!m || (pantalla && m.name !== pantalla)) return null
    const s = e.salidas.find(x => x.name === m.name), r = s.workspace
    return n < r.grid_width * r.grid_height ? { x: n % r.grid_width, y: Math.floor(n / r.grid_width), "output-id": s.id } : null
}

// ── anything else with the standard protocols ──
// pantallas: [{name, x, y, width, height, scale}] · grupos: {screen name: [{clave, name, activo, urgente}]} (ext-workspace; may be
// empty) · tops: [{address, title, clase, pantalla, minimizada, completa, activa}] (wlr-foreign-toplevel; it doesn't say the workspace)
// memoria: address → workspace key where it was last seen (genericaRecordar)
function genericaEscena(pantallas, grupos, tops, memoria) {
    const activa = tops.find(t => t.activa)
    const ms = ordenar(pantallas.map(p => ({ name: p.name, x: p.x, y: p.y, ancho: p.width, alto: p.height, scale: p.scale || 1, make: "", model: p.model || "", activo: null, enfocado: false })))
    const espacios = []
    ms.forEach((m, i) => {
        const g = grupos[m.name] && grupos[m.name].length ? grupos[m.name] : [{ clave: "unico-" + m.name, name: "1", activo: true }]
        // the same workspace set can span every display (labwc): the key carries the display's name
        g.slice(0, 10).forEach((w, j) => {
            const clave = m.name + "/" + w.clave
            espacios.push({ clave: clave, id: i * 10 + j + 1, name: w.name || String(j + 1), monitor: m.name, urgent: !!w.urgente, completa: false, origen: w.clave })
            if (w.activo) m.activo = clave
        })
        if (!m.activo) m.activo = m.name + "/" + g[0].clave
    })
    // nobody says which display has the focus: the active window's, or the first
    const conFoco = (activa && ms.find(m => m.name === activa.pantalla)) || ms[0]
    if (conFoco) conFoco.enfocado = true
    const ventanas = tops.map((t, i) => {
        const m = ms.find(x => x.name === t.pantalla) || ms[0]
        const suyo = m && memoria && espacios.find(x => x.clave === m.name + "/" + memoria[t.address]), donde = suyo ? suyo.clave : m ? m.activo : null
        if (t.completa && !t.minimizada && m) { const w = espacios.find(x => x.clave === donde); if (w) w.completa = true }
        return { address: t.address, title: t.title || "", clase: t.clase || "", espacio: m && !t.minimizada ? donde : null, at: null, size: null, urgent: false, orden: i }
    })
    return repartir({ monitores: ms, espacios: espacios, ventanas: ventanas, activa: activa ? activa.address : null })
}

// No protocol says which workspace a window is on (labwc put them all on the one in view). What can be known: a new window is on
// the workspace in view, and the one with the focus too. "firme": nothing has changed for a moment; while switching, the old
// window may still have the focus on the new workspace, and it would be written down as there.
function genericaRecordar(memoria, grupos, tops, firme) {
    const r = {}
    for (const t of tops) {
        const a = (grupos[t.pantalla] || []).find(w => w.activo)
        r[t.address] = a && (memoria[t.address] === undefined || (firme && t.activa && !t.minimizada)) ? a.clave : memoria[t.address]
        if (r[t.address] === undefined) delete r[t.address]
    }
    return r
}

// Compositors that don't say where each window is: a tidy layout for the overview. Columns (niri) keep their order and
// relative widths; otherwise, an even grid. Coordinates are global, like Hyprland's.
function repartir(s) {
    const hueco = 12
    for (const w of s.espacios) {
        const m = s.monitores.find(x => x.name === w.monitor); if (!m) continue
        const vs = s.ventanas.filter(v => v.espacio === w.clave && !v.at).sort((a, b) => a.orden - b.orden)
        if (!vs.length) continue
        const cols = []
        if (vs.some(v => v.columna)) {
            for (const v of vs) { const c = v.columna && cols.find(x => x.n === v.columna); if (c) c.vs.push(v); else cols.push({ n: v.columna || -1, vs: [v], ancho: v.size ? v.size[0] : m.ancho / 2 }) }
        } else {
            const n = Math.ceil(Math.sqrt(vs.length))
            vs.forEach((v, i) => { const c = i % n; if (!cols[c]) cols[c] = { n: c, vs: [], ancho: 1 }; cols[c].vs.push(v) })
        }
        const total = cols.reduce((t, c) => t + c.ancho, 0), util = m.ancho - hueco * (cols.length + 1)
        let x = m.x + hueco
        for (const c of cols) {
            const an = util * c.ancho / total, al = (m.alto - hueco * (c.vs.length + 1)) / c.vs.length
            c.vs.forEach((v, i) => { v.at = [Math.round(x), Math.round(m.y + hueco + i * (al + hueco))]; v.size = [Math.round(an), Math.round(al)] })
            x += an + hueco
        }
    }
    return s
}
