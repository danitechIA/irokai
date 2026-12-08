import QtQuick
import QtQuick.Shapes
import "../nucleo"

// Las dos esquinas curvas hacia fuera de un panel pegado al marco o a la barra (como los cajones de «Riel»): unen el
// panel con el borde para que parezcan una sola pieza. Se dibujan fuera de la tarjeta, a los dos lados del borde pegado.
Item {
    id: raiz
    property string lado: ""          // arriba | abajo | izquierda | derecha
    property real r: 20
    property color color: Paleta.fondo
    anchors.fill: parent
    visible: lado !== "" && r > 0
    // una oreja: cuadrado de r con la esquina «c» (cx, cy en 0 o r) maciza, pegada al panel y al borde, y un arco
    // con centro en la esquina contraria
    component Una: Shape {
        id: u
        property real cx: 0
        property real cy: 0
        readonly property real r: raiz.r
        readonly property real ox: r - cx
        readonly property real oy: r - cy
        // de (ox, cy) a (cx, oy) alrededor de (ox, oy): sentido según el producto vectorial (y hacia abajo)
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
