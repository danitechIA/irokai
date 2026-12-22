import QtQuick
import Quickshell
import Quickshell.Hyprland

// Hyprland: Quickshell already gives everything live; it's passed through untouched.
Scope {
    id: raiz
    readonly property bool miniaturas: true           // live copies of each window (hyprland-toplevel-export)
    readonly property var monitors: Hyprland.monitors
    readonly property var workspaces: Hyprland.workspaces
    readonly property var toplevels: Hyprland.toplevels
    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property var activeToplevel: Hyprland.activeToplevel
    signal evento(var e)
    Connections { target: Hyprland; function onRawEvent(e) { raiz.evento(e) } }
    function monitorFor(s) { return Hyprland.monitorFor(s) }
    function dispatch(o) { Hyprland.dispatch(o) }
    function refrescar() { Hyprland.refreshToplevels(); Hyprland.refreshMonitors() }
}
