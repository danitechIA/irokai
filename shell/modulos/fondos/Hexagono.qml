import QtQuick
import QtQuick.Shapes
import "../../nucleo"
import "../../servicios"

// Pointy-top hexagon (they tile as a honeycomb with offset rows), filled with the wallpaper image (no files generated)
Item {
    id: raiz
    property var fondo
    onFondoChanged: { marco = fondo && fondo.m ? fondo.m : ""; if (fondo && fondo.v && !fondo.m) Fondos.pedirFotograma(fondo) }
    property string marco: ""   // the thumbnail; for videos, filled in when their frame is ready
    Connections { target: Fondos; function onFotogramaListo(o, r) { if (raiz.fondo && raiz.fondo.o === o) raiz.marco = r } }
    property bool elegido: false
    Image {
        id: img; anchors.fill: parent; visible: false
        source: raiz.marco ? Irokai.url(raiz.marco) : (raiz.fondo && !raiz.fondo.v ? Irokai.url(raiz.fondo.o) : "")
        fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) Fondos.pedirFotograma(raiz.fondo); sourceSize: Qt.size(202, 233); cache: !!raiz.marco   // (small thumbnails only: instant on reopening)
        // (at its own size: 180×208 times 1.12 when selected. At 360×416 the 480×270 thumbnail was UPSCALED to 739×416 to
        // crop it: ~300 ms of CPU opening the honeycomb and four times the texture memory)
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillItem: img
            fillColor: Paleta.capa
            strokeWidth: raiz.elegido ? 3 : 1
            strokeColor: raiz.elegido ? Paleta.neon : Paleta.alfa(Paleta.borde, 0.6)
            startX: raiz.width / 2; startY: 0
            PathLine { x: raiz.width; y: raiz.height / 4 }
            PathLine { x: raiz.width; y: raiz.height * 3 / 4 }
            PathLine { x: raiz.width / 2; y: raiz.height }
            PathLine { x: 0; y: raiz.height * 3 / 4 }
            PathLine { x: 0; y: raiz.height / 4 }
            PathLine { x: raiz.width / 2; y: 0 }
        }
    }
}
