import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../nucleo"

// One level: icon button (mute, off…), slider and the number, always the same widths so that stacked rows line up.
// Used for volume, microphone, each app, brightness and keyboard backlight.
RowLayout {
    id: raiz
    property string icono
    property real valor: 0
    property bool apagado: false
    property bool activo: false
    property string titulo: ""         // written above the slider (an app's or a monitor's name)
    property string imagen: ""         // next to it, the app's own icon
    signal movido(real v)
    signal iconoPulsado()
    spacing: 8
    Boton { implicitWidth: 34; icono: raiz.icono; activo: raiz.activo; onPulsado: raiz.iconoPulsado() }
    ColumnLayout {
        Layout.fillWidth: true; spacing: 3
        RowLayout { visible: raiz.titulo !== ""; spacing: 6; Layout.fillWidth: true
            IconImage { visible: raiz.imagen !== ""; source: raiz.imagen; implicitSize: 16; asynchronous: true }
            Texto { text: raiz.titulo; font.pixelSize: Estilo.textoPeq; color: Paleta.suave; elide: Text.ElideRight; Layout.fillWidth: true } }
        Deslizador { Layout.fillWidth: true; apagado: raiz.apagado; valor: raiz.valor; onMovido: (v) => raiz.movido(v) }
    }
    Texto {
        text: Math.round(raiz.valor * 100) + " %"; horizontalAlignment: Text.AlignRight; font.pixelSize: Estilo.textoPeq
        // above 100 % the sound may distort
        color: raiz.apagado ? Paleta.suave : raiz.valor > 1.001 ? Paleta.error : Paleta.texto
        Layout.preferredWidth: Math.round(42 * Estilo.escala); Layout.alignment: raiz.titulo ? Qt.AlignBottom : Qt.AlignVCenter; Layout.bottomMargin: raiz.titulo ? 4 : 0
    }
}
