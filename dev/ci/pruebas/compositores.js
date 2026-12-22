// Prueba de shell/compositor/Traducir.js: lo que dice cada compositor → una escena común (sin escritorio)
const fs = require("fs"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "..", "..", "..", "shell", "compositor", "Traducir.js"), "utf8").replace(/^\.pragma.*$/m, "")
const T = new Function(src + "\nreturn { motor, ordenar, niriInicio, niriEvento, niriEscena, swayEscena, swayRenombrar, wayfireEscena, wayfireSitio, genericaEscena, genericaRecordar }")()
const env = (o) => (n) => o[n] || ""

// qué motor toca (manda la sesión de dentro, no la variable heredada de la de fuera)
assert.strictEqual(T.motor(env({ HYPRLAND_INSTANCE_SIGNATURE: "x", XDG_CURRENT_DESKTOP: "Hyprland" })), "hyprland")
assert.strictEqual(T.motor(env({ HYPRLAND_INSTANCE_SIGNATURE: "x", SWAYSOCK: "/s", XDG_CURRENT_DESKTOP: "sway" })), "sway")
assert.strictEqual(T.motor(env({ SWAYSOCK: "/s", NIRI_SOCKET: "/n", XDG_CURRENT_DESKTOP: "niri" })), "niri")
assert.strictEqual(T.motor(env({ XDG_CURRENT_DESKTOP: "labwc:wlroots" })), "generico")
assert.strictEqual(T.motor(env({ WAYFIRE_SOCKET: "/w", XDG_CURRENT_DESKTOP: "wayfire" })), "wayfire")
assert.strictEqual(T.motor(env({ WAYFIRE_SOCKET: "/w", XDG_CURRENT_DESKTOP: "labwc:wlroots" })), "generico", "labwc abierto dentro de Wayfire")
assert.strictEqual(T.motor(env({ XDG_CURRENT_DESKTOP: "wayfire" })), "generico", "Wayfire sin su IPC")
assert.strictEqual(T.motor(env({ HYPRLAND_INSTANCE_SIGNATURE: "x", IROKAI_COMPOSITOR: "generico" })), "generico")
assert.strictEqual(T.motor(env({ SWAYSOCK: "/s", IROKAI_COMPOSITOR: "inventado" })), "sway")

// la pantalla del portátil primero, luego de izquierda a derecha
assert.deepStrictEqual(T.ordenar([{ name: "DP-1", x: 0, y: 0 }, { name: "HDMI-A-1", x: -1920, y: 0 }, { name: "eDP-1", x: 1920, y: 0 }]).map(m => m.name), ["eDP-1", "HDMI-A-1", "DP-1"])

// niri: flujo de eventos
const n = T.niriInicio(), log = (x, y, w, h) => ({ logical: { x, y, width: w, height: h, scale: 1 } })
n.salidas = { "eDP-1": log(0, 0, 1920, 1080), "DP-1": log(1920, 0, 2560, 1440) }
assert.strictEqual(T.niriEvento(n, { WorkspacesChanged: { workspaces: [
    { id: 7, idx: 1, output: "eDP-1", is_active: true, is_focused: true, active_window_id: 1 }, { id: 8, idx: 2, output: "eDP-1" }, { id: 9, idx: 1, output: "DP-1", is_active: true }] } }), "escena")
T.niriEvento(n, { WindowsChanged: { windows: [{ id: 1, title: "a", app_id: "kitty", workspace_id: 7, is_focused: true }, { id: 2, title: "b", app_id: "code", workspace_id: 9 }] } })
let e = T.niriEscena(n)
assert.deepStrictEqual(e.espacios.map(w => w.id), [1, 2, 11])
assert.strictEqual(e.activa, "1"); assert.ok(e.monitores[0].enfocado && !e.monitores[1].enfocado)
assert.ok(e.ventanas.every(v => v.at && v.size), "toda ventana con sitio para la vista general")
const v2 = e.ventanas.find(v => v.address === "2"); assert.ok(v2.at[0] >= 1920, "la ventana cae en su pantalla")
T.niriEvento(n, { WorkspaceActivated: { id: 8, focused: true } }); e = T.niriEscena(n)
assert.strictEqual(e.monitores[0].activo, "8"); assert.strictEqual(e.monitores[1].activo, "9", "la otra pantalla no cambia")
T.niriEvento(n, { WindowClosed: { id: 1 } }); assert.strictEqual(T.niriEscena(n).activa, null)
assert.strictEqual(T.niriEvento(n, { KeyboardLayoutSwitched: { idx: 1 } }), "teclado")
assert.strictEqual(T.niriEvento(n, { AlgoNuevoDeNiri: {} }), "", "un evento desconocido no rompe nada")
assert.strictEqual(T.niriEvento(n, null), "")

// sway: árbol con mosaico, flotante y pantalla completa; el espacio oculto (__i3) no sale
const hoja = (id, x) => Object.assign({ id, name: "v" + id, app_id: "app" + id, pid: 9, type: "con", rect: { x: 0, y: 0, width: 10, height: 10 }, nodes: [] }, x)
e = T.swayEscena({ nodes: [{ type: "output", name: "__i3", nodes: [{ type: "workspace", id: 99, num: -1, name: "__i3_scratch", floating_nodes: [hoja(8, { type: "floating_con" })] }] },
    { type: "output", name: "DP-1", rect: { x: 0, y: 0, width: 1920, height: 1080 }, nodes: [
        { type: "workspace", id: 20, num: 2, name: "2", nodes: [hoja(5, { focused: true })], floating_nodes: [hoja(6, { type: "floating_con" })] },
        { type: "workspace", id: 10, num: 1, name: "1", nodes: [{ id: 30, type: "con", nodes: [hoja(7, { fullscreen_mode: 1, app_id: null, window_properties: { class: "Gimp" } })] }] }] }] },
    [{ name: "DP-1", active: true, focused: true, current_workspace: "2", scale: 1.5 }])
assert.deepStrictEqual(e.espacios.map(w => [w.id, w.completa]), [[1, true], [2, false]])
assert.strictEqual(e.activa, "5"); assert.strictEqual(e.monitores[0].activo, "20"); assert.strictEqual(e.monitores[0].scale, 1.5)
assert.deepStrictEqual(e.ventanas.map(v => [v.address, v.espacio, v.clase]).sort(), [["5", "20", "app5"], ["6", "20", "app6"], ["7", "10", "Gimp"], ["8", null, "app8"]], "la minimizada sigue en la lista, en ningún escritorio")
assert.deepStrictEqual(e.ventanas.filter(v => v.flota).map(v => v.address).sort(), ["6", "8"])

const w = (id, monitor, name) => ({ id, monitor, name: name || String(id) })
assert.deepStrictEqual(T.swayRenombrar({ monitores: [{ name: "A" }, { name: "B" }], espacios: [w(1, "A"), w(2, "B"), w(11, "B"), w(3, "B", "3:web"), w(12, "A")] }), [[12, 4], [2, 13]])

// genérico: sin ext-workspace hay un escritorio por pantalla; una ventana minimizada no está en ninguno
const p = (name, x) => ({ name, x, y: 0, width: 1920, height: 1080, scale: 1 })
e = T.genericaEscena([p("A", 0), p("B", 1920)], {}, [{ address: "1", title: "t", clase: "c", pantalla: "B", activa: true }, { address: "2", pantalla: "A", minimizada: true }])
assert.deepStrictEqual(e.espacios.map(w => w.id), [1, 11]); assert.ok(e.monitores[1].enfocado)
assert.strictEqual(e.ventanas[1].espacio, null)
// labwc: el mismo grupo en las dos pantallas no se confunde
const g = [{ clave: "u", name: "uno", activo: false }, { clave: "d", name: "dos", activo: true }]
e = T.genericaEscena([p("A", 0), p("B", 1920)], { A: g, B: g }, [])
assert.deepStrictEqual(e.espacios.map(w => w.id), [1, 2, 11, 12]); assert.strictEqual(new Set(e.espacios.map(w => w.clave)).size, 4)
assert.deepStrictEqual(e.monitores.map(m => m.activo), ["A/d", "B/d"])
assert.deepStrictEqual(T.genericaEscena([], {}, []).monitores, [], "sin pantallas no revienta")

// genérico: nadie dice en qué escritorio está cada ventana, pero se recuerda (labwc las ponía todas en el que se ve)
const grupos = (n) => ({ A: [1, 2, 3].map(i => ({ clave: "k" + i, name: String(i), activo: i === n })) }), v = (a, activa) => ({ address: a, title: a, clase: a, pantalla: "A", activa: !!activa })
let mem = T.genericaRecordar({}, grupos(1), [v("a", true)], false); assert.deepStrictEqual(mem, { a: "k1" })
mem = T.genericaRecordar(mem, grupos(2), [v("a", true)], false); assert.deepStrictEqual(mem, { a: "k1" }, "a medio cambiar, el foco viejo no cuenta")
mem = T.genericaRecordar(mem, grupos(2), [v("a"), v("b", true)], true); assert.deepStrictEqual(mem, { a: "k1", b: "k2" })
e = T.genericaEscena([p("A", 0)], grupos(2), [v("a"), v("b", true)], mem); assert.deepStrictEqual(e.ventanas.map(x => x.espacio), ["A/k1", "A/k2"])
mem = T.genericaRecordar(mem, grupos(3), [v("a", true), v("b")], true); assert.strictEqual(mem.a, "k3", "movida con las teclas de labwc: se ve al tener el foco")
assert.deepStrictEqual(T.genericaRecordar(mem, grupos(3), [v("b")], true), { b: "k2" }, "las cerradas se olvidan")

// Wayfire: una rejilla de 3×3 por pantalla; la posición de la ventana es relativa al escritorio que se ve
const sal = (id, name, x, wx, wy) => ({ id, name, geometry: { x, y: 0, width: 1280, height: 720 }, workspace: { x: wx, y: wy, grid_width: 3, grid_height: 3 } })
const vis = (id, o, x, y, m) => Object.assign({ id, title: "t" + id, "app-id": "a" + id, "output-id": o, geometry: { x, y, width: 640, height: 400 }, activated: false }, m)
const wf = { foco: 1, salidas: [sal(1, "A", 0, 1, 0), sal(2, "B", 1280, 0, 2)], teclado: {}, vistas: [
    vis(7, 1, 320, 100, { activated: true }), vis(8, 1, -960, 100), vis(9, 1, 1600, 820), vis(10, 2, 1000, 100), vis(11, 1, 0, 0, { minimized: true }), vis(12, 1, -5000, 0), vis(13, 2, 0, 0, { sticky: true, fullscreen: true })] }
e = T.wayfireEscena(wf)
assert.deepStrictEqual(e.espacios.map(x => x.id), [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19])
assert.deepStrictEqual(e.monitores.map(m => m.activo), ["A/1", "B/6"]); assert.strictEqual(e.activa, "7"); assert.ok(e.monitores[0].enfocado)
assert.deepStrictEqual(e.ventanas.map(x => x.espacio), ["A/1", "A/0", "A/5", "B/7", null, "A/0", "B/6"])
assert.deepStrictEqual(e.ventanas[1].at, [320, 100], "su sitio dentro de su escritorio"); assert.ok(e.espacios.find(x => x.clave === "B/6").completa)
assert.deepStrictEqual(T.wayfireSitio(wf, 6, ""), { x: 2, y: 1, "output-id": 1 }); assert.deepStrictEqual(T.wayfireSitio(wf, 12, ""), { x: 1, y: 0, "output-id": 2 })
for (const [id, m] of [[0, "A"], [10, "A"], [20, ""], [31, ""], [11, "A"]]) assert.strictEqual(T.wayfireSitio(wf, id, m), null, id + " no existe")
assert.deepStrictEqual(T.wayfireEscena({ salidas: [], vistas: [], foco: null, teclado: {} }).monitores, [])
