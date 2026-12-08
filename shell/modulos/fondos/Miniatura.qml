import QtQuick
import Quickshell.Widgets
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// Imagen de un fondo: la miniatura guardada si existe; si no, el original reducido al vuelo (en otro hilo)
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
    // nítida: la copia a tamaño de pantalla (ya reducida) antes que el original (un PNG de 4K costaba ~0,5 s al centrarse)
    readonly property string fuente: fondo ? ((nitida && !fondo.v) || !fondo.m ? (fondo.v ? fondo.m : (fondo.g || fondo.o)) : fondo.m) : ""
    Image {
        id: img; anchors.fill: parent
        source: raiz.fuente ? Irokai.url(raiz.fuente) : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) Fondos.pedirFotograma(raiz.fondo); cache: false   // (con caché, Qt las guardaba en memoria tras cerrar el selector)
        sourceSize: Qt.size(raiz.nitida ? 960 : 480, raiz.nitida ? 540 : 270)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: raiz.oscuro; Behavior on opacity { NumberAnimation { duration: Estilo.normal } } }
    Icono { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "󰸉"; tam: 32; color: Paleta.suave }
}
