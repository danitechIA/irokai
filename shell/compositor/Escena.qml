pragma Singleton
import QtQuick
import Quickshell
import "Traducir.js" as T

// The compositor, whichever it is: displays, workspaces and windows with the field names Quickshell uses for Hyprland.
// The rest of the shell only talks to this (and to servicios/Hypr.qml for actions), never to Quickshell.Hyprland.
// IROKAI_COMPOSITOR=hyprland|niri|sway|wayfire|generico forces one.
Singleton {
    id: raiz
    readonly property string motor: sinCanal ? "generico" : T.motor((n) => Quickshell.env(n) || "")
    property bool sinCanal: false                 // Wayfire without its IPC plugins
    readonly property bool hyprland: motor === "hyprland"
    readonly property string nombre: ({ hyprland: "Hyprland", niri: "niri", sway: "sway", wayfire: "Wayfire" })[motor]
        || String(Quickshell.env("XDG_CURRENT_DESKTOP") || "Wayland").split(":")[0]
    readonly property var m: cargador.item
    LazyLoader { id: cargador; active: true
        source: ({ hyprland: "MotorHyprland.qml", niri: "MotorNiri.qml", sway: "MotorSway.qml", wayfire: "MotorWayfire.qml" })[raiz.motor] || "MotorGenerico.qml" }

    readonly property var _nada: ({ values: [] })
    readonly property var monitors: m ? m.monitors : _nada
    readonly property var workspaces: m ? m.workspaces : _nada
    readonly property var toplevels: m ? m.toplevels : _nada
    readonly property var focusedMonitor: m ? m.focusedMonitor : null
    readonly property var focusedWorkspace: m ? m.focusedWorkspace : null
    readonly property var activeToplevel: m ? m.activeToplevel : null
    readonly property bool miniaturas: !!m && m.miniaturas
    readonly property bool exactos: !!m && m.exactos === true       // there are only the workspaces it lists (Hyprland and sway create them on going there)
    readonly property bool mueve: !m || m.mueve !== false           // it can send a window to another workspace or display
    function monitorFor(s) { return m ? m.monitorFor(s) : null }
    function refrescar() { if (m) m.refrescar() }
    // {name, data}, as Hyprland sends them; the other engines send "activelayout" and "configreloaded"
    signal rawEvent(var e)
    Connections { target: raiz.m; ignoreUnknownSignals: true; function onEvento(e) { raiz.rawEvent(e) }
        function onImposible() { raiz.sinCanal = true } }
}
