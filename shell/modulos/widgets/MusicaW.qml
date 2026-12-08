import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Música: tarjeta (carátula a la izquierda), vertical (carátula grande arriba) o compacta (una píldora).
// Opciones: espectro, barra de progreso, carátula desenfocada de fondo y ocultar sin música.
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string v: datos.variante || "tarjeta"
    readonly property bool conEspectro: Cat.opcion(datos, "espectro") && v !== "compacta"
    readonly property bool conProgreso: Cat.opcion(datos, "progreso") && !!p && p.lengthSupported && p.length > 0
    implicitWidth: v === "vertical" ? 260 : v === "compacta" ? 340 : 420
    implicitHeight: v === "vertical" ? 380 : v === "compacta" ? 72 : 150
    readonly property var p: Musica.actual
    visible: p !== null || !Cat.opcion(datos, "soloConMusica")
    // el visualizador solo se pide si se ve el espectro
    property bool pidiendo: false
    function pedir(si) { if (si !== pidiendo) { Visualizador.usuarios += si ? 1 : -1; pidiendo = si } }
    // y solo mientras se ve (con ventanas encima la capa de widgets se esconde y cava se para)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    onConEspectroChanged: pedir(conEspectro && aLaVista)
    onALaVistaChanged: pedir(conEspectro && aLaVista)
    Component.onCompleted: pedir(conEspectro && aLaVista)
    Component.onDestruction: pedir(false)
    // MPRIS no avisa de la posición: se pregunta cada segundo mientras suena y hay barra
    Timer { running: raiz.conProgreso && raiz.p.isPlaying && raiz.visible; interval: 1000; repeat: true; onTriggered: raiz.p.positionChanged() }
    function mmss(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }

    Tarjeta { id: tarjeta; anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false; radius: raiz.v === "compacta" ? height / 2 : Estilo.radio * 1.45 }
    // Carátula desenfocada de fondo (como en el Centro de control de macOS)
    ClippingRectangle {
        anchors.fill: parent; radius: tarjeta.radius; color: "transparent"
        visible: Cat.opcion(raiz.datos, "caratulaFondo") && !!raiz.p && !!raiz.p.trackArtUrl && Rendimiento.efectos
        Image { id: arteFondo; anchors.fill: parent; source: parent.visible && raiz.p ? raiz.p.trackArtUrl : ""   // (al irse el reproductor, esto se evaluaba antes que visible); fillMode: Image.PreserveAspectCrop
            asynchronous: true; sourceSize: Qt.size(128, 128); visible: false }
        MultiEffect { anchors.fill: parent; source: arteFondo; blurEnabled: true; blur: 1; blurMax: 48; saturation: 0.2; brightness: -0.25; opacity: 0.55 }
    }

    component Caratula: Item {
        property real corte: 14
        Chaflan { anchors.fill: parent; corte: parent.corte; relleno: Paleta.negro3; borde: raiz.ac; brillo: raiz.p && raiz.p.isPlaying }
        ClippingRectangle { anchors.fill: parent; anchors.margins: 4; color: "transparent"; radius: raiz.v === "compacta" ? width / 2 : 0
            Image { anchors.fill: parent; source: raiz.p ? raiz.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(320, 320) } }
        Icono { anchors.centerIn: parent; visible: !raiz.p || !raiz.p.trackArtUrl; text: "󰝚"; tam: Math.max(18, parent.width / 3); color: raiz.ac }
    }
    component Titulo: Item {
        property int tam: 17
        implicitHeight: t.implicitHeight; clip: true
        Texto { id: t; text: raiz.p ? raiz.p.trackTitle || "—" : "Sin música"; font.bold: true; font.pixelSize: parent.tam
            x: t.implicitWidth <= t.parent.width && t.parent.centrar ? (t.parent.width - t.implicitWidth) / 2 : 0
            NumberAnimation on x { running: t.implicitWidth > t.parent.width && raiz.visible && raiz.aLaVista; loops: Animation.Infinite
                from: 0; to: -(t.implicitWidth - t.parent.width + 20); duration: Math.max(4000, t.implicitWidth * 30) } }
        property bool centrar: false
    }
    component Espectro: Row {
        property int n: 32
        property real alto: 28
        spacing: 2; height: alto; visible: raiz.conEspectro
        Repeater {
            model: parent.n
            Rectangle {
                required property int index
                width: 5; anchors.bottom: parent.bottom
                height: 2 + (parent.alto - 2) * (Visualizador.valores[index] || 0)
                color: Estilo.tono(Math.floor(index / 11) + raiz.nTono); opacity: 0.9
                Behavior on height { NumberAnimation { duration: 60 } }
            }
        }
    }
    component Progreso: Item {
        visible: raiz.conProgreso; implicitHeight: 16
        readonly property real frac: raiz.conProgreso ? Math.min(1, raiz.p.position / raiz.p.length) : 0
        Rectangle { width: parent.width; height: 3; radius: 2; color: Paleta.alfa(raiz.ac, 0.2)
            Rectangle { height: parent.height; radius: 2; color: raiz.ac; width: parent.width * parent.parent.frac } }
        Texto { y: 5; text: raiz.conProgreso ? raiz.mmss(raiz.p.position) : ""; font.pixelSize: 9; color: Paleta.suave }
        Texto { y: 5; anchors.right: parent.right; text: raiz.conProgreso ? raiz.mmss(raiz.p.length) : ""; font.pixelSize: 9; color: Paleta.suave }
    }
    component Controles: RowLayout {
        property int alto: 26
        spacing: 4
        Boton { icono: "󰒮"; implicitHeight: parent.alto; implicitWidth: parent.alto + 8; onPulsado: if (raiz.p) raiz.p.previous() }
        Boton { icono: raiz.p && raiz.p.isPlaying ? "󰏤" : "󰐊"; implicitHeight: parent.alto; implicitWidth: parent.alto + 14; activo: true; onPulsado: if (raiz.p) raiz.p.togglePlaying() }
        Boton { icono: "󰒭"; implicitHeight: parent.alto; implicitWidth: parent.alto + 8; onPulsado: if (raiz.p) raiz.p.next() }
    }

    // Tarjeta: carátula a la izquierda
    RowLayout {
        visible: raiz.v === "tarjeta"
        anchors.fill: parent; anchors.margins: 14; spacing: 14
        Caratula { implicitWidth: 120; implicitHeight: 120 }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 4
            Texto { text: (raiz.p ? raiz.p.identity : ""); font.pixelSize: 10; color: raiz.ac }
            Titulo { Layout.fillWidth: true }
            Texto { text: raiz.p ? raiz.p.trackArtist : ""; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight }
            Espectro { Layout.fillWidth: true; Layout.preferredHeight: 28 }
            Progreso { Layout.fillWidth: true; visible: raiz.conProgreso && !raiz.conEspectro }
            Controles {}
        }
    }
    // Vertical: carátula grande arriba
    ColumnLayout {
        visible: raiz.v === "vertical"
        anchors.fill: parent; anchors.margins: 16; spacing: 6
        Caratula { Layout.alignment: Qt.AlignHCenter; implicitWidth: 190; implicitHeight: 190; corte: 18 }
        Titulo { Layout.fillWidth: true; Layout.topMargin: 4; tam: 16; centrar: true }
        Texto { Layout.fillWidth: true; text: raiz.p ? raiz.p.trackArtist : ""; color: Paleta.suave; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
        Espectro { Layout.alignment: Qt.AlignHCenter; n: 32; alto: 22 }
        Progreso { Layout.fillWidth: true }
        Controles { Layout.alignment: Qt.AlignHCenter; alto: 30 }
    }
    // Compacta: una píldora
    RowLayout {
        visible: raiz.v === "compacta"
        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 14; spacing: 10
        Caratula { implicitWidth: 52; implicitHeight: 52; corte: 8 }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            Titulo { Layout.fillWidth: true; tam: 14 }
            Texto { text: raiz.p ? raiz.p.trackArtist : ""; color: Paleta.suave; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
            Item { Layout.fillWidth: true; implicitHeight: 6; visible: raiz.conProgreso
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; radius: 1; color: Paleta.alfa(raiz.ac, 0.2)
                    Rectangle { height: 2; radius: 1; color: raiz.ac; width: raiz.conProgreso ? parent.width * Math.min(1, raiz.p.position / raiz.p.length) : 0 } } }
        }
        Controles { alto: 24 }
    }
}
