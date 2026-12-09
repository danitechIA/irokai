import QtQuick
import QtQuick.Shapes
import "../nucleo"

// The two outward-curving corners of a panel attached to the frame or the bar (like the drawers in "Riel"): they join
// the panel to the edge so it reads as one piece. Drawn outside the card, on both sides of the attached edge.
Item {
    id: raiz
    property string lado: ""          // arriba | abajo | izquierda | derecha
    property real r: 20
    property color color: Paleta.fondo
    anchors.fill: parent
    visible: lado !== "" && r > 0
    // one ear: an r×r square with its "c" corner (cx, cy at 0 or r) solid, touching the panel and the edge, and an arc
    // centred on the opposite corner
    component Una: Shape {
        id: u
        property real cx: 0
        property real cy: 0
        readonly property real r: raiz.r
        readonly property real ox: r - cx
        readonly property real oy: r - cy
        // from (ox, cy) to (cx, oy) around (ox, oy): direction from the cross product (y pointing down)
        readonly property bool horario: ((ox - ox) * (oy - oy) - (cy - oy) * (cx - ox)) > 0
        width: r; height: r
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: raiz.color; strokeColor: "transparent"
            startX: u.cx; startY: u.cy
            PathLine { x: u.ox; y: u.cy }
            PathArc { x: u.cx; y: u.oy; radiusX: u.r; radiusY: u.r; direction: u.horario ? PathArc.Clockwise : PathArc.Counterclockwise }
            PathLine { x: u.cx; y: u.cy }
        }
    }
    readonly property real w: width
    readonly property real h: height
    Una {
        x: raiz.lado === "arriba" || raiz.lado === "abajo" ? -raiz.r : raiz.lado === "izquierda" ? 0 : raiz.w - raiz.r
        y: raiz.lado === "arriba" ? 0 : raiz.lado === "abajo" ? raiz.h - raiz.r : -raiz.r
        cx: raiz.lado === "arriba" || raiz.lado === "abajo" || raiz.lado === "derecha" ? raiz.r : 0
        cy: raiz.lado === "arriba" ? 0 : raiz.r
    }
    Una {
        x: raiz.lado === "arriba" || raiz.lado === "abajo" ? raiz.w : raiz.lado === "izquierda" ? 0 : raiz.w - raiz.r
        y: raiz.lado === "arriba" ? 0 : raiz.lado === "abajo" ? raiz.h - raiz.r : raiz.h
        cx: raiz.lado === "derecha" ? raiz.r : 0
        cy: raiz.lado === "abajo" ? raiz.r : 0
    }
}
