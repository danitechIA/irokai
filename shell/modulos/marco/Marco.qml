import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"
import "../barra/Piezas.js" as Piezas

// Screen frame (Centre → Design → Frame): a border in the bar's colour around the whole screen with rounded
// inner corners, as if the desktop were a card inside a frame (idea from "Riel"; our own drawing).
// Four invisible strips reserve the space (windows don't go underneath) and a click-through layer
// paints it. It's static: it only repaints when colours or size change. Hidden when something is fullscreen.
Scope {
    id: raiz
    required property var modelData
    readonly property int g: Ajustes.a.marcoGrosor
    readonly property int r: Math.max(Ajustes.a.marcoRadio, 0)
    readonly property bool lateral: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    // same colour as the menu bar: frame and bar read as one piece
    readonly property color tono: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && Ajustes.a.cristal ? Math.min(0.5, Ajustes.a.barraOpacidad) : Ajustes.a.barraOpacidad)
    readonly property string cara: Piezas.cara(Ajustes.a)
    readonly property bool flota: Piezas.flota(cara)
    readonly property bool muesca: cara === "muesca"           // ("Muesca": the frame stays thin at the top and the notch hangs from it)
    readonly property bool pegada: !flota && cara !== "fina" && !muesca     // the bar paints its own background: the frame doesn't cover it
    // what the bar reserves on its side (same as Barra.qml and BarraLateral.qml)
    readonly property int barra: Ajustes.a.barraAutoOcultar ? g : (lateral ? Ajustes.a.barraAlto + 10 : Ajustes.a.barraAlto) + (flota ? 12 : 0)

    // strips that reserve space on the sides without a bar (the bar reserves its own)
    Variants {
        model: ["arriba", "abajo", "izquierda", "derecha"].filter(l => l !== Ajustes.a.barraPosicion)
        PanelWindow {
            required property string modelData
            screen: raiz.modelData
            anchors { top: modelData !== "abajo"; bottom: modelData !== "arriba"; left: modelData !== "derecha"; right: modelData !== "izquierda" }
            implicitWidth: raiz.g; implicitHeight: raiz.g
            color: "transparent"; mask: Region {}
            WlrLayershell.namespace: "irokai-marco"; WlrLayershell.layer: WlrLayer.Bottom
            exclusiveZone: raiz.g
        }
    }
    // the drawing: the screen rectangle minus the rounded hole inside
    PanelWindow {
        screen: raiz.modelData
        visible: !Rendimiento.pantallaCompleta
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"; mask: Region {}
        WlrLayershell.namespace: "irokai-marco"; WlrLayershell.layer: WlrLayer.Top
        Shape {
            id: forma
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            // inner hole: on the bar's side it starts where the bar ends; outside, nothing is painted under an attached bar
            readonly property string lado: Ajustes.a.barraPosicion
            function dentro(l) { return lado === l && !raiz.muesca ? Math.max(raiz.barra, raiz.g) : raiz.g }
            function fuera(l) { return lado === l && raiz.pegada && !Ajustes.a.barraAutoOcultar ? raiz.barra : 0 }
            readonly property real x0: dentro("izquierda")
            readonly property real x1: width - dentro("derecha")
            readonly property real y0: dentro("arriba")
            readonly property real y1: height - dentro("abajo")
            readonly property real ox0: fuera("izquierda")
            readonly property real ox1: width - fuera("derecha")
            readonly property real oy0: fuera("arriba")
            readonly property real oy1: height - fuera("abajo")
            ShapePath {
                fillColor: raiz.tono; strokeColor: "transparent"; fillRule: ShapePath.OddEvenFill
                startX: forma.ox0; startY: forma.oy0
                PathLine { x: forma.ox1; y: forma.oy0 } PathLine { x: forma.ox1; y: forma.oy1 } PathLine { x: forma.ox0; y: forma.oy1 } PathLine { x: forma.ox0; y: forma.oy0 }
                PathMove { x: forma.x0 + raiz.r; y: forma.y0 }
                PathLine { x: forma.x1 - raiz.r; y: forma.y0 }
                PathArc { x: forma.x1; y: forma.y0 + raiz.r; radiusX: raiz.r; radiusY: raiz.r }
                PathLine { x: forma.x1; y: forma.y1 - raiz.r }
                PathArc { x: forma.x1 - raiz.r; y: forma.y1; radiusX: raiz.r; radiusY: raiz.r }
                PathLine { x: forma.x0 + raiz.r; y: forma.y1 }
                PathArc { x: forma.x0; y: forma.y1 - raiz.r; radiusX: raiz.r; radiusY: raiz.r }
                PathLine { x: forma.x0; y: forma.y0 + raiz.r }
                PathArc { x: forma.x0 + raiz.r; y: forma.y0; radiusX: raiz.r; radiusY: raiz.r }
            }
        }
    }
}
