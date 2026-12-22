import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../compositor"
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
    // Inner corners concentric with the windows: radius = window rounding + outer gap, so the strip of wallpaper between
    // a window and the frame is equally wide along the sides and around the corners (a smaller radius pinched it in the
    // corners and showed a wedge of wallpaper). "Redondeo de dentro del marco" (marcoRadio) is the minimum.
    property int ventanaRadio: 0
    property int ventanaHueco: 0
    readonly property int r: Math.max(Ajustes.a.marcoRadio, 0, ventanaRadio + ventanaHueco)
    Process {
        id: leerHypr
        running: Escena.hyprland
        command: ["sh", "-c", "hyprctl -j getoption decoration:rounding; hyprctl -j getoption general:gaps_out"]
        stdout: StdioCollector { onStreamFinished: {
            const t = this.text, rad = /"int":\s*(\d+)/.exec(t), gap = /"css":\s*"(\d+)/.exec(t)
            raiz.ventanaRadio = rad ? +rad[1] : 0; raiz.ventanaHueco = gap ? +gap[1] : 0
        } }
    }
    // a new look or style changes the gaps and rounding: read them again
    Connections { target: Escena; function onRawEvent(e) { if (Escena.hyprland && e.name === "configreloaded") leerHypr.running = true } }
    readonly property bool lateral: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    // same colour as the menu bar: frame and bar read as one piece
    // When the frame paints the bar's strip too (pintaBarra) it isn't halved for glass: Hyprland blurs the bar's layer but
    // not this one, so half-transparent it just showed the raw wallpaper (worst in the corners). Otherwise (shapes that
    // paint themselves, like "Riel") it keeps matching the bar's glass.
    readonly property color tono: Paleta.alfa(Paleta.fondo, !detras && Rendimiento.vidrio && Ajustes.a.cristal ? Math.min(0.5, Ajustes.a.barraOpacidad) : Ajustes.a.barraOpacidad)
    readonly property string cara: Piezas.cara(Ajustes.a)
    readonly property bool flota: Piezas.flota(cara)
    readonly property bool muesca: cara === "muesca"           // ("Muesca": the frame stays thin at the top and the notch hangs from it)
    readonly property bool pegada: !flota && cara !== "fina" && !muesca     // the bar paints its own background: the frame doesn't cover it
    // attached piece-based bar (top "menus" or the side bar): the frame paints the bar's strip too and the bar drops its own
    // background (Barra.qml, BarraLateral.qml), so bar and frame are ONE continuous shape in one colour, with no seam and no
    // wallpaper showing between them. Shapes with their own design ("riel", "pastillas"…) keep painting themselves.
    readonly property bool pintaBarra: pegada && !Ajustes.a.barraAutoOcultar && (lateral ? cara !== "riel" : cara === "menus" && !Ajustes.a.barraMargen && !Ajustes.a.barraMargenLados)
    // the frame also fills the strip behind "fina" and the floating bars: there it must go under the bar too, or it hides it
    readonly property bool detras: pintaBarra || (!pegada && !muesca && !Ajustes.a.barraAutoOcultar)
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
        // under the bar when it paints the bar's strip (otherwise it would cover the bar's icons); windows never reach it
        // anyway: the strips above reserve the space
        WlrLayershell.namespace: "irokai-marco"; WlrLayershell.layer: raiz.detras ? WlrLayer.Bottom : WlrLayer.Top
        // the two ends of a bar that paints itself: the frame's strips can be placed before the bar (Hyprland, sway), so it starts
        // g px in and the wallpaper showed in both corners (22/12/2026). Apart from the Shape: a second hole in it, touching the
        // first, sometimes got painted over the bar
        Repeater {
            model: raiz.pegada && !raiz.pintaBarra && !Ajustes.a.barraAutoOcultar ? 2 : 0
            Rectangle {
                required property int index
                readonly property string lado: Ajustes.a.barraPosicion
                color: raiz.tono
                width: raiz.lateral ? raiz.barra : raiz.g; height: raiz.lateral ? raiz.g : raiz.barra
                x: raiz.lateral ? (lado === "derecha" ? parent.width - width : 0) : index * (parent.width - width)
                y: raiz.lateral ? index * (parent.height - height) : (lado === "abajo" ? parent.height - height : 0)
            }
        }
        Shape {
            id: forma
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            // inner hole: on the bar's side it starts where the bar ends; outside, nothing is painted under an attached bar
            readonly property string lado: Ajustes.a.barraPosicion
            function dentro(l) { return lado === l && !raiz.muesca ? Math.max(raiz.barra, raiz.g) : raiz.g }
            function fuera(l) { return lado === l && raiz.pegada && !raiz.pintaBarra && !Ajustes.a.barraAutoOcultar ? raiz.barra : 0 }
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
