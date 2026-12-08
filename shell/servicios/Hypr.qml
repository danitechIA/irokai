pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "Lua.js" as L

// Órdenes a Hyprland que valen con su configuración en Lua (0.55+, la que pone Irokai) y con la antigua (hyprland.conf).
// Con la de Lua, «dispatch workspace 3» ya no existe: Hyprland espera «hl.dsp.focus({ workspace = 3 })» y la orden
// antigua fallaba sin avisar (01/12/2026: clic en los escritorios de la barra, ventanas del dock y de la vista general,
// apagar la pantalla por inactividad… no hacían nada en el PC real).
Singleton {
    id: raiz
    property bool lua: true
    FileView { path: Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"; printErrors: false; blockLoading: true
        onLoaded: raiz.lua = true; onLoadFailed: raiz.lua = false }
    // la ventana de una app por su nombre («kitty», «Firefox», «org.telegram.desktop»…): para el clic en un aviso
    // sin acción. Devuelve si la encontró
    function enfocarApp(nombre, entrada) {
        const quiero = [entrada, nombre].map(x => String(x || "").toLowerCase()).filter(x => x)
        if (!quiero.length) return false
        const de = (v) => String((v.wayland && v.wayland.appId) || (v.lastIpcObject && v.lastIpcObject.class) || "").toLowerCase()
        const vs = Hyprland.toplevels.values.filter(v => { const a = de(v); return a && quiero.some(q => a === q || a.endsWith("." + q) || q.endsWith("." + a)) })
        if (!vs.length) return false
        enfocar(vs[0].address); return true
    }
    // Se repite a los 150 ms: si lo pide un panel al cerrarse (Super+Tab, vista general…), en el mismo instante el panel aún
    // tiene el teclado y, al irse, Hyprland devolvía el foco a la ventana de antes (03/12/2026: Super+Tab no cambiaba de app)
    // (también al ir a un escritorio desde la vista general: al cerrarse, Hyprland enfocaba la ventana de antes y
    // volvía a su escritorio; 04/12/2026, clic real en «Escritorio 2»)
    function irEscritorio(e) { otraVezSi(lua ? L.escritorio(e) : "workspace " + e) }
    function enfocar(d) { otraVezSi(lua ? L.enfocar(d) : "focuswindow address:" + L.dir(d)) }
    function otraVezSi(o) { Hyprland.dispatch(o); otraVez.orden = o; otraVez.restart() }
    Timer { id: otraVez; property string orden: ""; interval: 150; onTriggered: if (orden) Hyprland.dispatch(orden) }
    function cerrar(d) { Hyprland.dispatch(lua ? L.cerrar(d) : "closewindow address:" + L.dir(d)) }
    function moverSinSeguir(ws, d) { Hyprland.dispatch(lua ? L.mover(ws, d) : "movetoworkspacesilent " + ws + ",address:" + L.dir(d)) }
    // Una opción en vivo («decoration:screen_shader»). «hyprctl keyword» ya no existe con la configuración en Lua:
    // se manda «hyprctl eval 'hl.config({ … })'» (Lua.js lo construye y lo prueba la CI)
    function ajustar(opcion, valor) {
        if (!lua) { Quickshell.execDetached(["hyprctl", "keyword", opcion, valor === "" ? "[[EMPTY]]" : String(valor)]); return }
        const t = L.config(opcion, valor); if (t) Quickshell.execDetached(["hyprctl", "eval", t])
    }
    // cerrar la sesión de Hyprland (si no hay uwsm)
    function salirOrden() { return lua ? "hyprctl dispatch 'hl.dsp.exit()'" : "hyprctl dispatch exit" }
    function pantallas(encender) { Hyprland.dispatch(lua ? L.pantallas(encender) : (encender ? "dpms on" : "dpms off")) }
}
