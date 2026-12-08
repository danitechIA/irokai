import QtQuick
import QtQuick.Shapes
import "../../nucleo"
import "../../servicios"

// Hexágono con punta arriba y abajo (encajan en panal con las filas desplazadas), relleno con la imagen del fondo (sin generar archivos)
Item {
    id: raiz
    property var fondo
    onFondoChanged: if (fondo && fondo.v && !fondo.m) Fondos.pedirFotograma(fondo)
    property bool elegido: false
    Image {
        id: img; anchors.fill: parent; visible: false
        source: raiz.fondo && raiz.fondo.m ? Irokai.url(raiz.fondo.m) : (raiz.fondo && !raiz.fondo.v ? Irokai.url(raiz.fondo.o) : "")
        fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) Fondos.pedirFotograma(raiz.fondo); sourceSize: Qt.size(202, 233); cache: false
        // (a su tamaño: 180×208 por 1,12 al elegirlo. Con 360×416 la miniatura de 480×270 se AMPLIABA a 739×416 para
        //  recortarla: ~300 ms de CPU al abrir el panal y cuatro veces más memoria de textura, 04/12/2026)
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
