import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../../nucleo"
import "../../compositor"

// Polkit agent: the window that asks for the password when an app needs administrator rights.
// Like the macOS dialog: a centred card, on the screen you are on, with every screen dimmed.
Scope {
    id: raiz
    PolkitAgent { id: agente }
    readonly property var flujo: agente.flow
    readonly property bool pide: agente.isActive && flujo !== null
    // chosen when it opens: with the pointer moving to another screen the card would jump and lose what was typed
    property string donde: ""
    function elegir() { const p = Quickshell.screens.map(s => s.name), f = Escena.focusedMonitor ? Escena.focusedMonitor.name : ""
        if (p.indexOf(donde) < 0 || !pide) donde = p.indexOf(f) >= 0 ? f : (p[0] || "") }
    onPideChanged: if (pide) { donde = ""; elegir() }
    Connections { target: Quickshell; function onScreensChanged() { if (raiz.pide) raiz.elegir() } }       // its screen was unplugged

    Variants {
        model: raiz.pide ? Quickshell.screens : []
        PanelWindow {
            id: ventana
            required property var modelData
            readonly property bool mia: modelData.name === raiz.donde
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Paleta.alfa(Paleta.negro, 0.45)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "irokai-polkit"
            WlrLayershell.keyboardFocus: mia ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            Loader {
                anchors.centerIn: parent; active: ventana.mia
                sourceComponent: PolkitTarjeta { flujo: raiz.flujo
                    Component.onCompleted: { enfocar(); entrar.start() }
                    ParallelAnimation { id: entrar
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Estilo.rapido }
                        NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Estilo.rapido; easing.type: Easing.OutCubic } } }
            }
        }
    }
}
