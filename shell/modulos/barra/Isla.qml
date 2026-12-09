import QtQuick
import "../../nucleo"
import "../../componentes"
import "Piezas.js" as Piezas

// A bar block; lights up on hover when clickable
Item {
    id: raiz
    default property alias contenido: fila.data
    property int relleno: 12
    property alias espacio: fila.spacing
    property color color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.6 : 0.92)
    property color neon: Paleta.neon
    property bool resaltado: false
    signal pulsado(int boton)
    property bool clicable: false
    readonly property bool encima: zona.containsMouse
    // Menu bar (macOS style): no background of its own, just a soft highlight on hover or while open
    readonly property bool plano: Piezas.cara(Ajustes.a) !== "islas"   // (pills: the background belongs to the whole area, Barra.qml)
    implicitWidth: fila.implicitWidth + (plano ? 9 : relleno) * 2
    implicitHeight: plano && !Piezas.flota(Piezas.cara(Ajustes.a)) ? Ajustes.a.barraAlto - 8 : plano ? Ajustes.a.barraAlto - 6 : Ajustes.a.barraAlto
    Behavior on implicitWidth { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
    Rectangle {
        visible: raiz.plano; anchors.fill: parent; radius: 6
        color: Paleta.velo(raiz.encima && raiz.clicable ? 0.16 : 0)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
    }
    Chaflan {
        visible: !raiz.plano
        anchors.fill: parent; corte: 100; soportes: false
        relleno: raiz.resaltado ? raiz.neon : raiz.encima && raiz.clicable ? Qt.tint(raiz.color, Paleta.velo(0.08)) : raiz.color
        borde: Paleta.velo(raiz.encima && raiz.clicable ? 0.18 : 0.08)
        brillo: false
    }
    MouseArea {
        id: zona; anchors.fill: parent; enabled: parent.clicable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (m) => parent.pulsado(m.button)
    }
    Row { id: fila; anchors.centerIn: parent; spacing: 10 }
}
