import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../nucleo"
import "../servicios"

// Music card: artwork, title, artist, a draggable progress bar and controls
Rectangle {
    id: raiz
    readonly property var p: Musica.actual
    visible: p !== null
    implicitHeight: 112
    radius: Estilo.radio; color: Paleta.velo(0.06); clip: true
    Image { id: portada; anchors.fill: parent; source: raiz.p ? raiz.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true; sourceSize: Qt.size(200, 200) }
    MultiEffect { anchors.fill: parent; source: portada; visible: Rendimiento.efectos && portada.status === Image.Ready; blurEnabled: true; blur: 1; blurMax: 40; opacity: 0.35; brightness: -0.2 }
    // position: Mpris doesn't notify every second, so refresh while visible
    Timer { running: raiz.visible && raiz.p && raiz.p.isPlaying; interval: 1000; repeat: true; onTriggered: if (raiz.p) raiz.p.positionChanged() }
    RowLayout {
        anchors.fill: parent; anchors.margins: 12; spacing: 14
        ClippingRectangle {
            implicitWidth: 88; implicitHeight: 88; radius: Estilo.radioPeq; color: Paleta.capaAlta
            Image { anchors.fill: parent; source: raiz.p ? raiz.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(176, 176) }
            Icono { anchors.centerIn: parent; visible: !raiz.p || !raiz.p.trackArtUrl; text: "󰝚"; tam: 34; color: Paleta.suave }
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            Texto { text: raiz.p ? raiz.p.trackTitle || Idioma.t("Sin título") : ""; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
            Texto { text: raiz.p ? raiz.p.trackArtist || raiz.p.identity : ""; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight }
            Item {
                Layout.fillWidth: true; implicitHeight: 16; visible: raiz.p && raiz.p.lengthSupported && raiz.p.length > 0
                Deslizador { anchors.fill: parent; valor: zonaMus.avance       // (the wheel still reaches it)
                    onMovido: (v) => { if (raiz.p && raiz.p.canSeek) raiz.p.position = v * raiz.p.length } }
                ZonaCancion { id: zonaMus; p: raiz.p; anchors.fill: parent }
            }
            RowLayout {
                spacing: 4
                Boton { icono: "󰒟"; implicitHeight: 30; visible: raiz.p && raiz.p.shuffleSupported; activo: raiz.p && raiz.p.shuffle; onPulsado: raiz.p.shuffle = !raiz.p.shuffle }
                Boton { icono: "󰒮"; implicitHeight: 30; onPulsado: raiz.p.previous() }
                Boton { icono: raiz.p && raiz.p.isPlaying ? "󰏤" : "󰐊"; implicitHeight: 30; activo: true; onPulsado: raiz.p.togglePlaying() }
                Boton { icono: "󰒭"; implicitHeight: 30; onPulsado: raiz.p.next() }
                Item { Layout.fillWidth: true }
                Texto { text: raiz.p ? raiz.p.identity : ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            }
        }
    }
}
