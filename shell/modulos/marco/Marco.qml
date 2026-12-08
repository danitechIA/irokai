import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"
import "../barra/Piezas.js" as Piezas

// Marco de pantalla (Centro → Diseño → Marco): un borde del color de la barra alrededor de toda la pantalla con las
// esquinas de dentro redondeadas, como si el escritorio fuera una tarjeta dentro de un marco (idea de «Riel»; dibujo
// propio). Cuatro franjas invisibles reservan el sitio (las ventanas no quedan debajo) y una capa que no recibe clics lo
// pinta. Es estático: no se repinta salvo al cambiar colores o tamaño. Se esconde con algo a pantalla completa.
Scope {
    id: raiz
    required property var modelData
    readonly property int g: Ajustes.a.marcoGrosor
    readonly property int r: Math.max(Ajustes.a.marcoRadio, 0)
    readonly property bool lateral: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    // mismo color que la barra de menús: marco y barra parecen una sola pieza
    readonly property color tono: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && Ajustes.a.cristal ? Math.min(0.5, Ajustes.a.barraOpacidad) : Ajustes.a.barraOpacidad)
    readonly property string cara: Piezas.cara(Ajustes.a)
    readonly property bool flota: Piezas.flota(cara)
    readonly property bool muesca: cara === "muesca"           // («Muesca»: el marco sigue fino arriba y la muesca cuelga de él)
    readonly property bool pegada: !flota && cara !== "fina" && !muesca     // la barra pinta su propio fondo: el marco no la tapa
    // lo que reserva la barra en su lado (igual que Barra.qml y BarraLateral.qml)
    readonly property int barra: Ajustes.a.barraAutoOcultar ? g : (lateral ? Ajustes.a.barraAlto + 10 : Ajustes.a.barraAlto) + (flota ? 12 : 0)

    // franjas que reservan el sitio en los lados sin barra (la barra ya reserva el suyo)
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
    // el dibujo: rectángulo de la pantalla menos el hueco redondeado de dentro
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
            // hueco de dentro: el lado de la barra empieza donde acaba ella; por fuera, bajo una barra pegada no se pinta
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
