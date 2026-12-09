import QtQuick
import Quickshell.Widgets
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// A wallpaper image: the saved thumbnail if there is one; otherwise the original scaled down on the fly (on another thread)
ClippingRectangle {
    id: raiz
    property var fondo
    onFondoChanged: if (fondo && fondo.v && !fondo.m) Fondos.pedirFotograma(fondo)
    property bool nitida: false
    property real oscuro: 0
    property color borde: "transparent"
    property int radio: Estilo.radio
    radius: radio
    color: Paleta.capa
    border.width: 2; border.color: borde
    Behavior on border.color { ColorAnimation { duration: Estilo.normal } }
    // sharp: the screen-sized copy (already scaled down) before the original (a 4K PNG took ~0.5 s when centred)
    readonly property string fuente: fondo ? ((nitida && !fondo.v) || !fondo.m ? (fondo.v ? fondo.m : (fondo.g || fondo.o)) : fondo.m) : ""
    Image {
        id: img; anchors.fill: parent
        source: raiz.fuente ? Irokai.url(raiz.fuente) : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) Fondos.pedirFotograma(raiz.fondo); cache: false   // (with caching, Qt kept them in memory after closing the picker)
        sourceSize: Qt.size(raiz.nitida ? 960 : 480, raiz.nitida ? 540 : 270)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: raiz.oscuro; Behavior on opacity { NumberAnimation { duration: Estilo.normal } } }
    Icono { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "󰸉"; tam: 32; color: Paleta.suave }
}
