import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// A search pill on the desktop: a click opens the launcher (apps, files, sums, actions), ready to type
Item {
    id: raiz
    property var datos: ({})
    readonly property bool cajaPropia: true
    readonly property bool conImagen: true      // (its own pill, always: darkening it left the text black on black)
    readonly property color ac: Estilo.tono(Cat.tono(datos))
    readonly property string pista: String(Cat.opcion(datos, "pista") || "").trim() || Idioma.t("Busca apps, archivos o haz una cuenta")
    implicitWidth: Cat.opcion(datos, "ancho"); implicitHeight: 56
    Rectangle {
        anchors.fill: parent; radius: Math.min(height / 2, Math.max(Estilo.radio * 1.45, Estilo.radio > 0 ? height / 2 : 0))
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Math.max(0.55, Estilo.opacidadPanel)))
        border.width: 1; border.color: zona.containsMouse ? Paleta.alfa(raiz.ac, 0.7) : Paleta.brilloBorde
        Behavior on border.color { ColorAnimation { duration: Estilo.rapido } }
    }
    Icono { id: lupa; x: 20; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; tam: 20; color: raiz.ac }
    Texto { x: 54; width: parent.width - 54 - 58; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: raiz.pista; font.pixelSize: 14; color: Paleta.suave }
    Rectangle { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; radius: Math.min(18, Estilo.radio * 1.2); color: Paleta.alfa(raiz.ac, zona.containsMouse ? 0.3 : 0.18)
        Texto { anchors.centerIn: parent; text: "色"; font.pixelSize: 17; font.weight: Font.Bold; color: raiz.ac } }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("lanzador", "") }
}
