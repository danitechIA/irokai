import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../nucleo"

// Esquinas redondeadas de la pantalla (Centro → Diseño → Marco → «Esquinas de la pantalla»): un cuarto de círculo negro
// en cada esquina, por encima de todo y sin recibir clics, para que la pantalla parezca redondeada como en «Grupos» (idea
// suya; dibujo propio). Cuatro ventanitas de r×r px y estáticas: no cuestan nada. Con el marco puesto
// no hacen falta (el marco ya redondea), así que no salen.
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
                // la esquina de la pantalla, menos un cuarto de círculo con el centro en la esquina de dentro
                ShapePath {
                    fillColor: "black"; strokeWidth: -1
                    readonly property real ex: rincon.izq ? 0 : raiz.r       // esquina de la pantalla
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
