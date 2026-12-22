import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"

// Hot corners (as on macOS): moving the mouse into a screen corner does something (Centre → Display and lock).
// A 2×2 px window per corner that has an action (none by default, so nothing changes without them). Waits a
// moment so a passing mouse doesn't trigger it, and does nothing with something fullscreen (games, videos) or while locked.
Scope {
    id: raiz
    required property var modelData
    readonly property var pantalla: modelData
    readonly property var esquinas: [["ai", Ajustes.a.esquinaArribaIzq], ["ad", Ajustes.a.esquinaArribaDer],
                                     ["bi", Ajustes.a.esquinaAbajoIzq], ["bd", Ajustes.a.esquinaAbajoDer]]
                                    .filter(e => e[1] && e[1] !== "nada" && !compartida(e[0])).map(e => e[0] + ":" + e[1])

    // With two displays side by side, the corner touching the other display is skipped (as on macOS): moving the mouse from
    // one to the other along the top edge fired the action by accident. d: "ai", "ad", "bi", "bd"
    function compartida(d) {
        const s = pantalla; if (!s) return false
        const der = d[1] === "d", arr = d[0] === "a"
        const puntos = [[der ? s.x + s.width : s.x - 1, arr ? s.y : s.y + s.height - 1],      // beside
                        [der ? s.x + s.width - 1 : s.x, arr ? s.y - 1 : s.y + s.height]]      // above / below
        return Quickshell.screens.some(o => o !== s && o.name !== s.name && puntos.some(p =>
            p[0] >= o.x && p[0] < o.x + o.width && p[1] >= o.y && p[1] < o.y + o.height))
    }

    function hacer(accion) {
        if (accion === "bloquear") Sesion.bloquear()
        else if (accion === "nomolestar") { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0; Ajustes.guardar() }
        else Paneles.alternar(accion)
    }

    Variants {
        model: raiz.esquinas
        PanelWindow {
            id: esquina
            required property string modelData
            readonly property string donde: modelData.split(":")[0]
            readonly property string accion: modelData.split(":")[1]
            screen: raiz.pantalla
            anchors { top: donde[0] === "a"; bottom: donde[0] === "b"; left: donde[1] === "i"; right: donde[1] === "d" }
            implicitWidth: 2; implicitHeight: 2
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "irokai-esquina"
            visible: !Rendimiento.pantallaCompleta && !Sesion.bloqueada && Paneles.abierto !== "captura" && Paneles.abierto !== "anotar"    // (dragging into a corner while drawing closed the editor)
            MouseArea {
                anchors.fill: parent; hoverEnabled: true
                onEntered: espera.restart()
                onExited: espera.stop()
                // one arrival at the corner = one action: opening the panel changes what's under the pointer (top corners
                // leave the bar strip free), the corner got another "enter" and 250 ms later toggled it
                // again, so the panel opened and closed by itself
                property real ultima: 0
                Timer { id: espera; interval: 250
                    onTriggered: { if (Date.now() - parent.ultima < 1200) return; parent.ultima = Date.now(); raiz.hacer(esquina.accion) } }
            }
        }
    }
}
