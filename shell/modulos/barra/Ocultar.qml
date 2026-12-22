import QtQuick
import "../../nucleo"

// Auto-hide for the bar shapes with their own design and the side bars (the piece-based one, Barra.qml, has its own): the
// whole window slides out through its edge with a negative margin and leaves a 3 px strip; hovering it brings the
// bar back, and it stays while a panel is open.
// In the bar: Ocultar { id: ocultar; ventana: ventana }
// margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
// exclusiveZone: … ocultar.sinSitio ? 0 : …   ·   and with a mask: ocultar.escondida ? ocultar.franja : …
Item {
    id: oc
    required property var ventana
    anchors.fill: parent
    z: 999      // on top of everything: otherwise the rest of the bar keeps the hover and it never comes back (doesn't block clicks)
    readonly property bool vertical: !!(ventana.anchors.top && ventana.anchors.bottom)
    readonly property string borde: vertical ? (ventana.anchors.left ? "izq" : "der") : (ventana.anchors.top ? "arriba" : "abajo")
    // Never born hidden: a bar created halfway through a change of desktop (auto-hide about to be turned off, the old height)
    // kept that first negative margin for good and stayed half outside the screen
    property bool listo: false
    Timer { running: true; interval: 400; onTriggered: oc.listo = true }
    // Same with the space it reserves: going to 0 before the window was on screen was lost, and "Lienzo" kept an empty strip on top
    readonly property bool sinSitio: listo && Ajustes.a.barraAutoOcultar
    readonly property bool escondida: listo && Ajustes.a.barraAutoOcultar && !encima.hovered && !aguanta.running && Paneles.abierto === ""
    readonly property int fuera: escondida ? -Math.max(0, (vertical ? ventana.implicitWidth : ventana.implicitHeight) - 3) : 0
    readonly property int mArriba: borde === "arriba" ? fuera : 0
    readonly property int mAbajo: borde === "abajo" ? fuera : 0
    readonly property int mIzq: borde === "izq" ? fuera : 0
    readonly property int mDer: borde === "der" ? fuera : 0
    HoverHandler { id: encima; blocking: false; onHoveredChanged: if (!hovered) aguanta.restart() }
    Timer { id: aguanta; interval: 500 }
    // what stays visible when hidden: the inner edge (the one facing the screen)
    readonly property Item franja: Item {
        parent: oc
        x: oc.borde === "izq" ? oc.width - 3 : 0; y: oc.borde === "arriba" ? oc.height - 3 : 0
        width: oc.vertical ? 3 : oc.width; height: oc.vertical ? oc.height : 3
    }
}
