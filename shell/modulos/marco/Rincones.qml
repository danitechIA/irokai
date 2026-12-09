import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../nucleo"

// Rounded screen corners (Centre → Design → Frame → "Esquinas de la pantalla"): a black quarter circle
// in each corner, above everything and click-through, so the screen looks rounded as in "Grupos" (their
// idea; our own drawing). Four static r×r px windows: they cost nothing. With the frame on
// they aren't needed (the frame already rounds), so they don't appear.
Scope {
    id: raiz
    required property var modelData
    readonly property int r: Ajustes.a.rinconesPantalla
    Variants {
        model: ["ai", "ad", "bi", "bd"]
        PanelWindow {
            id: rincon
            required property string modelData
            readonly property bool arriba: modelData[0] === "a"
            readonly property bool izq: modelData[1] === "i"
            screen: raiz.modelData
            anchors { top: arriba; bottom: !arriba; left: izq; right: !izq }
            implicitWidth: raiz.r; implicitHeight: raiz.r
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"; mask: Region {}
            WlrLayershell.namespace: "irokai-rincones"; WlrLayershell.layer: WlrLayer.Overlay
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                // the screen corner minus a quarter circle centred on the inner corner
                ShapePath {
                    fillColor: "black"; strokeWidth: -1
                    readonly property real ex: rincon.izq ? 0 : raiz.r       // screen corner
                    readonly property real ey: rincon.arriba ? 0 : raiz.r
                    startX: ex; startY: ey
                    PathLine { x: rincon.izq ? raiz.r : 0; y: rincon.arriba ? 0 : raiz.r }
                    PathArc { x: rincon.izq ? 0 : raiz.r; y: rincon.arriba ? raiz.r : 0; radiusX: raiz.r; radiusY: raiz.r
                        direction: (rincon.izq === rincon.arriba) ? PathArc.Counterclockwise : PathArc.Clockwise }
                    PathLine { x: rincon.izq ? 0 : raiz.r; y: rincon.arriba ? 0 : raiz.r }
                }
            }
        }
    }
}
