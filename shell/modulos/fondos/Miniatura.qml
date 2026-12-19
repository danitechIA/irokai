import QtQuick
import Quickshell.Widgets
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// A wallpaper image: the saved thumbnail if there is one; otherwise the original scaled down on the fly (on another thread)
ClippingRectangle {
    id: raiz
    property var fondo
    onFondoChanged: { marco = fondo && fondo.m ? fondo.m : ""; if (fondo && fondo.v && !fondo.m) Fondos.pedirFotograma(fondo) }
    property string marco: ""   // the thumbnail; for videos, filled in when their frame is ready
    Connections { target: Fondos; function onFotogramaListo(o, r) { if (raiz.fondo && raiz.fondo.o === o) raiz.marco = r } }
    property bool nitida: false
    property real oscuro: 0
    property color borde: "transparent"
    property int radio: Estilo.radio
    radius: radio
    // transparent until an image is there: the plain light card flashed white on every new card (changing category too)
    color: img.status === Image.Ready || imgN.status === Image.Ready ? Paleta.capa : "transparent"
    border.width: 2; border.color: borde
    Behavior on border.color { ColorAnimation { duration: Estilo.normal } }
    // base: the thumbnail, always loaded; the sharp copy fades in on top. Before, a single Image changed source and size
    // when a card became central, went to opacity 0 while reloading and the plain card colour flashed (white) in between
    readonly property string fuenteBase: fondo ? (marco || (fondo.v ? "" : (fondo.g || fondo.o))) : ""
    readonly property string fuenteNitida: fondo && nitida ? (fondo.v ? marco : (fondo.g || fondo.o)) : ""
    Image {
        id: img; anchors.fill: parent
        source: raiz.fuenteBase ? Irokai.url(raiz.fuenteBase) : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) Fondos.pedirFotograma(raiz.fondo)
        // cached only when it's the small saved thumbnail (~0.5 MB each): reopening the picker shows them at once instead of
        // decoding them again; originals stay uncached (with caching, Qt kept them in memory after closing the picker)
        cache: !!(raiz.marco && raiz.fuenteBase === raiz.marco)
        sourceSize: Qt.size(480, 270)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.rapido / 2 } }   // (a 280 ms fade made every card feel late)
    }
    Image {
        id: imgN; anchors.fill: parent
        visible: raiz.nitida && raiz.fuenteNitida !== raiz.fuenteBase
        source: visible ? Irokai.url(raiz.fuenteNitida) : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false
        sourceSize: Qt.size(960, 540)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: raiz.oscuro; Behavior on opacity { NumberAnimation { duration: Estilo.normal } } }
    Icono { anchors.centerIn: parent; visible: img.status !== Image.Ready && imgN.status !== Image.Ready; text: "󰸉"; tam: 32; color: Paleta.suave }
}
