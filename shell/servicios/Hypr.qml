pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../compositor"
import "Lua.js" as L

// Window and workspace actions. On other compositors each one goes to its engine (compositor/Motor*.qml).
// On Hyprland: commands that work both with the Lua config (0.55+, the one Irokai installs) and the old one (hyprland.conf).
// With Lua, "dispatch workspace 3" no longer exists: Hyprland expects "hl.dsp.focus({ workspace = 3 })" and the old
// command failed silently (clicking bar workspaces, dock and overview windows, idle screen-off… all did nothing).
Singleton {
    id: raiz
    property bool lua: true
    // the same action in another compositor's engine (nothing if it can't do it)
    function otro(que, ...a) { const m = Escena.m; return m && typeof m[que] === "function" ? m[que](...a) : undefined }
    function minimizar(d) { if (Escena.hyprland) Quickshell.execDetached([Irokai.bin, "minimizar"]); else otro("minimizar", d) }
    function siguienteTeclado() { if (Escena.hyprland) Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); else otro("siguienteTeclado") }
    FileView { path: Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"; printErrors: false; blockLoading: true
        onLoaded: raiz.lua = true; onLoadFailed: raiz.lua = false }
    // an app's window by name ("kitty", "Firefox", "org.telegram.desktop"…): for clicking a notification
    // with no action. Returns whether it found one
    function enfocarApp(nombre, entrada) {
        const quiero = [entrada, nombre].map(x => String(x || "").toLowerCase()).filter(x => x)
        if (!quiero.length) return false
        const de = (v) => String((v.wayland && v.wayland.appId) || (v.lastIpcObject && v.lastIpcObject.class) || "").toLowerCase()
        const vs = Escena.toplevels.values.filter(v => { const a = de(v); return a && quiero.some(q => a === q || a.endsWith("." + q) || q.endsWith("." + a)) })
        if (!vs.length) return false
        enfocar(vs[0].address); return true
    }
    // Repeated after 150 ms: when a panel asks for it while closing (Super+Tab, overview…), the panel still holds the
    // keyboard at that instant and, once it goes, Hyprland handed focus back to the previous window (Super+Tab didn't switch apps)
    // (same when going to a workspace from the overview: on close, Hyprland focused the previous window and
    // jumped back to its workspace)
    // Each display has its own group of ten workspaces (1-10, 11-20…; see config/hypr/irokai-atajos.lua).
    // base(): the id before a display's first workspace, from the one it shows now. ultimo(): highest used, within the group.
    function base(m) { const a = m && m.activeWorkspace ? m.activeWorkspace.id : 1; return Math.floor((Math.max(1, a) - 1) / 10) * 10 }
    function ultimo(m) { const b = base(m); let n = 1; for (const w of Escena.workspaces.values) if (w.id > b && w.id <= b + 10) n = Math.max(n, w.id - b); return n }
    // how many workspaces to offer on a display: at least "minimo", unless the compositor only has the ones it says
    function cuantos(m, minimo) { const n = Math.min(10, ultimo(m)); return Escena.exactos ? n : Math.max(minimo, n) }
    function tope(m) { return base(m) + (Escena.exactos ? ultimo(m) : 10) }
    // m (optional): the display it belongs to. A workspace that doesn't exist yet is created on the focused display, so
    // that one gets the focus first: clicking "3" on the external screen's bar opens 13 there, not on the laptop panel.
    function irEscritorio(e, m) {
        if (!Escena.hyprland) { otro("irEscritorio", e, m); return }
        if (m && m.name && lua) Escena.m.dispatch(L.pantalla(m.name))
        otraVezSi(lua ? L.escritorio(e) : "workspace " + e)
    }
    function aPantalla(m, d) { if (!Escena.hyprland) otro("aPantalla", m, d); else if (lua) Escena.m.dispatch(L.aPantalla(m, d)); else Escena.m.dispatch("movewindow mon:" + m + ",address:" + L.dir(d)) }
    function enfocar(d) { if (!Escena.hyprland) otro("enfocar", d); else otraVezSi(lua ? L.enfocar(d) : "focuswindow address:" + L.dir(d)) }
    // From a panel that is closing (Super+Tab, overview): focusing at once and again 150 ms later made the view jump
    // there, back to the old window's workspace (the panel letting go of the keyboard) and there again: right-left-right.
    // Now it waits for the panel to let go, focuses once, and only repeats if focus didn't land on that window.
    function enfocarTrasPanel(d) { trasPanel.dir = d; trasPanel.intentos = 0; trasPanel.interval = 90; trasPanel.restart() }
    Timer {
        id: trasPanel; property string dir: ""; property int intentos: 0; interval: 90
        onTriggered: {
            const a = Escena.activeToplevel
            // already there… only if it's also on the workspace in view: on an empty workspace activeToplevel still
            // reports the last window (kitty on 4 while you're on 1), and Super+Tab to it did nothing
            if (a && a.address && (a.address === dir || L.dir(a.address) === L.dir(dir)) && a.workspace && Escena.focusedWorkspace
                && a.workspace.id === Escena.focusedWorkspace.id) return
            if (!Escena.hyprland) raiz.otro("enfocar", dir)
            else Escena.m.dispatch(raiz.lua ? L.enfocar(dir) : "focuswindow address:" + L.dir(dir))
            if (++intentos < 3) { interval = 160; restart() }
        }
    }
    function otraVezSi(o) { Escena.m.dispatch(o); otraVez.orden = o; otraVez.restart() }
    Timer { id: otraVez; property string orden: ""; interval: 150; onTriggered: if (orden) Escena.m.dispatch(orden) }
    function cerrar(d) { if (!Escena.hyprland) { otro("cerrar", d); return } Escena.m.dispatch(lua ? L.cerrar(d) : "closewindow address:" + L.dir(d)) }
    function moverSinSeguir(ws, d) { if (!Escena.hyprland) { otro("moverSinSeguir", ws, d); return } Escena.m.dispatch(lua ? L.mover(ws, d) : "movetoworkspacesilent " + ws + ",address:" + L.dir(d)) }
    // A live option ("decoration:screen_shader"). "hyprctl keyword" doesn't exist with the Lua config:
    // we send "hyprctl eval 'hl.config({ … })'" (built by Lua.js and tested in CI)
    function ajustar(opcion, valor) {
        if (!Escena.hyprland) return
        if (!lua) { Quickshell.execDetached(["hyprctl", "keyword", opcion, valor === "" ? "[[EMPTY]]" : String(valor)]); return }
        const t = L.config(opcion, valor); if (t) Quickshell.execDetached(["hyprctl", "eval", t])
    }
    // end the Hyprland session (when there's no uwsm)
    function salirOrden() { return !Escena.hyprland ? Escena.m.salir : lua ? "hyprctl dispatch 'hl.dsp.exit()'" : "hyprctl dispatch exit" }
    function pantallas(encender) { if (!Escena.hyprland) { otro("pantallas", encender); return } Escena.m.dispatch(lua ? L.pantallas(encender) : (encender ? "dpms on" : "dpms off")) }
}
