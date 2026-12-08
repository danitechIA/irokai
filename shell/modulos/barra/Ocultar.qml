import QtQuick
import "../../nucleo"

// «Ocultar la barra» para las formas con diseño propio y las laterales (la de piezas, Barra.qml, lleva el suyo): la ventana
// entera se sale por su borde con un margen negativo y deja una franja de 3 px; al pasar el ratón por ella vuelve, y se
// queda mientras haya un panel abierto. Antes, en estas formas, el ajuste no hacía nada.
// En la barra: Ocultar { id: ocultar; ventana: ventana }
//              margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
//              exclusiveZone: … Ajustes.a.barraAutoOcultar ? 0 : …   ·   y si tiene máscara: ocultar.escondida ? ocultar.franja : …
Item {
    id: oc
    required property var ventana
    anchors.fill: parent
    z: 999      // encima de todo: si no, el resto de la barra se queda el «pasar por encima» y no vuelve (no bloquea clics)
    readonly property bool vertical: !!(ventana.anchors.top && ventana.anchors.bottom)
    readonly property string borde: vertical ? (ventana.anchors.left ? "izq" : "der") : (ventana.anchors.top ? "arriba" : "abajo")
    readonly property bool escondida: Ajustes.a.barraAutoOcultar && !encima.hovered && !aguanta.running && Paneles.abierto === ""
    readonly property int fuera: escondida ? -Math.max(0, (vertical ? ventana.implicitWidth : ventana.implicitHeight) - 3) : 0
    readonly property int mArriba: borde === "arriba" ? fuera : 0
    readonly property int mAbajo: borde === "abajo" ? fuera : 0
    readonly property int mIzq: borde === "izq" ? fuera : 0
    readonly property int mDer: borde === "der" ? fuera : 0
    HoverHandler { id: encima; blocking: false; onHoveredChanged: if (!hovered) aguanta.restart() }
    Timer { id: aguanta; interval: 500 }
    // lo que queda a la vista al esconderse: el canto interior (el que da a la pantalla)
    readonly property Item franja: Item {
        parent: oc
        x: oc.borde === "izq" ? oc.width - 3 : 0; y: oc.borde === "arriba" ? oc.height - 3 : 0
        width: oc.vertical ? 3 : oc.width; height: oc.vertical ? oc.height : 3
    }
}
