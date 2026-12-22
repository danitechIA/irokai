import QtQuick
import QtQuick.Layouts
import "../nucleo"

// A row you choose from a list (Wi-Fi network, Bluetooth device, sound output, VPN): icon, name, what state it's in
// and, at the end, a mark or a small button. They used to be centred buttons: long names ran out of the panel and the
// state was glued to the name.
Rectangle {
    id: raiz
    property string icono
    property string titulo
    property string estado: ""
    property bool activo: false
    property string marca: ""           // small icon at the end (a padlock…)
    property string accion: ""          // small button at the end ("Desconectar")
    signal pulsado()
    signal accionado()
    property bool olvidable: false      // "Olvidar" on hover (asks once more before doing it)
    property bool seguro: false
    signal olvidado()
    HoverHandler { id: sobre; onHoveredChanged: if (!hovered) raiz.seguro = false }
    Timer { interval: 4000; running: raiz.seguro && !sobre.hovered; onTriggered: raiz.seguro = false }      // (asked with the keyboard and left there)
    implicitHeight: Math.max(44, textos.implicitHeight + 14); implicitWidth: 200
    radius: Estilo.radioPeq
    color: activo ? Paleta.alfa(Paleta.acento, zona.containsMouse ? 0.26 : 0.18) : Paleta.velo(zona.containsMouse ? 0.1 : 0.04)
    Behavior on color { ColorAnimation { duration: Estilo.rapido } }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pulsado() }
    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
        spacing: 12
        Icono { text: raiz.icono; tam: 18; color: raiz.activo ? Paleta.acento : Paleta.texto; Layout.preferredWidth: Math.round(20 * Estilo.escala); horizontalAlignment: Text.AlignHCenter }   // (each glyph has its own width: the names didn't line up)
        ColumnLayout {
            id: textos
            Layout.fillWidth: true; spacing: 0
            Texto { text: raiz.titulo; font.weight: raiz.activo ? Font.DemiBold : Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
            Texto { visible: text !== ""; text: raiz.estado; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave; elide: Text.ElideRight; Layout.fillWidth: true }
        }
        Icono { visible: raiz.marca !== ""; text: raiz.marca; tam: 14; color: Paleta.suave; Layout.rightMargin: 6 }
        Boton { visible: raiz.olvidable && (sobre.hovered || Paneles.conTeclado); implicitHeight: 28; activo: raiz.seguro; colorActivo: Paleta.error;
            icono: raiz.seguro ? "" : "󰆴"; texto: raiz.seguro ? Idioma.t("¿Olvidar?") : ""
            onPulsado: { if (raiz.seguro) raiz.olvidado(); raiz.seguro = !raiz.seguro } }
        Boton { visible: raiz.accion !== ""; texto: raiz.accion; implicitHeight: 28; onPulsado: raiz.accionado() }
    }
}
