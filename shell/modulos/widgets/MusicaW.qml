import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Music: card (artwork on the left), vertical (big artwork on top) or compact (a pill).
// Options: spectrum, progress bar, blurred artwork background and hide when nothing is playing.
Item {
    id: raiz
    property var datos: ({})
    readonly property bool conImagen: arte.visible
    readonly property bool pideVelo: !arte.visible
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string v: datos.variante || "tarjeta"
    readonly property bool conEspectro: Cat.opcion(datos, "espectro") && v !== "compacta"
    readonly property bool conProgreso: Cat.opcion(datos, "progreso") && !!p && p.lengthSupported && p.length > 0
    implicitWidth: v === "vertical" ? 260 : v === "compacta" ? 340 : 420
    implicitHeight: v === "vertical" ? 380 : v === "compacta" ? 72 : 150 + Math.round(70 * Math.max(0, Estilo.escala - 1))
    readonly property var p: Musica.actual
    visible: p !== null || !Cat.opcion(datos, "soloConMusica")
    // the visualiser is only requested if the spectrum is shown
    property bool pidiendo: false
    function pedir(si) { if (si !== pidiendo) { Visualizador.usuarios += si ? 1 : -1; pidiendo = si } }
    // and only while visible (with windows on top the widget layer hides and cava stops)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    onConEspectroChanged: pedir(conEspectro && aLaVista)
    onALaVistaChanged: pedir(conEspectro && aLaVista)
    Component.onCompleted: pedir(conEspectro && aLaVista)
    Component.onDestruction: pedir(false)
    // MPRIS doesn't report the position: it's polled every second while playing and the bar is shown
    Timer { running: raiz.conProgreso && !!raiz.p && raiz.p.isPlaying && raiz.visible && raiz.aLaVista; interval: 1000; triggeredOnStart: true; repeat: true; onTriggered: if (raiz.p) raiz.p.positionChanged() }
    function mmss(s) { return Musica.tiempo(s) }

    Tarjeta { id: tarjeta; anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false; radius: raiz.v === "compacta" ? height / 2 : Estilo.radio * 1.45 }
    // Blurred artwork background (like the macOS Control Centre)
    ClippingRectangle {
        id: arte; anchors.fill: parent; radius: tarjeta.radius; color: "transparent"
        visible: Cat.opcion(raiz.datos, "caratulaFondo") && !!raiz.p && !!raiz.p.trackArtUrl && Rendimiento.efectos
        Image { id: arteFondo; anchors.fill: parent; source: parent.visible && raiz.p ? raiz.p.trackArtUrl : ""      // (when the player goes away this was evaluated before visible)
            fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 128); visible: false }
        MultiEffect { anchors.fill: parent; source: arteFondo; blurEnabled: true; blur: 1; blurMax: 48; saturation: 0.2; brightness: Paleta.claro ? 0.35 : -0.25; opacity: Fondo.claroEn(raiz.datos) === Paleta.claro ? 0.55 : 0.85 }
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
        Texto { id: t; text: raiz.p ? raiz.p.trackTitle || "—" : Idioma.t("Sin música"); font.bold: true; font.pixelSize: parent.tam
            // A long title goes by twice per song and rests with "…": moving for ever it redrew the desktop on every frame (5 % of
            // a core), paused or not, and jumped back to the start
            readonly property real sobra: Math.max(0, implicitWidth - parent.width)
            property real corrido: 0
            width: paseo.running ? implicitWidth : parent.width; elide: Text.ElideRight
            horizontalAlignment: parent.centrar && sobra === 0 ? Text.AlignHCenter : Text.AlignLeft
            x: -corrido
            readonly property bool pasea: sobra > 0 && raiz.visible && raiz.aLaVista && Rendimiento.efectos && raiz.p !== null && raiz.p.isPlaying
            onPaseaChanged: empezar()
            onSobraChanged: empezar()
            onTextChanged: empezar()
            property int espera: 0
            property int sentido: 1
            property int vueltas: 0
            function empezar() { corrido = 0; sentido = 1; vueltas = 0; espera = 2000; paseo.running = pasea }
            // one pixel at a time (33 a second): an animation would repaint at the screen's rate, 144 times a second for the same look
            Timer {
                id: paseo; interval: 30; repeat: true
                onTriggered: {
                    if (t.espera > 0) { t.espera -= interval; return }
                    t.corrido = Math.max(0, Math.min(t.sobra, t.corrido + (t.sentido > 0 ? 1 : -5)))
                    if (t.sentido > 0 && t.corrido >= t.sobra) { t.sentido = -1; t.espera = 1500 }
                    else if (t.sentido < 0 && t.corrido <= 0) { t.sentido = 1; t.espera = 2000; if (++t.vueltas >= 2) stop() }
                }
            } }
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
        readonly property real frac: zonaMus.avance
        Rectangle { width: parent.width; height: 3; radius: 2; color: Paleta.alfa(raiz.ac, 0.2)
            Rectangle { height: parent.height; radius: 2; color: raiz.ac; width: parent.width * parent.parent.frac } }
        // click = jump to that point
        ZonaCancion { id: zonaMus; p: raiz.p; width: parent.width; height: 14; y: -5 }
        Texto { y: 5; text: raiz.conProgreso ? raiz.mmss(zonaMus.segundos) : ""; font.pixelSize: 9; color: Paleta.suave }
        Texto { y: 5; anchors.right: parent.right; text: raiz.conProgreso ? raiz.mmss(raiz.p.length) : ""; font.pixelSize: 9; color: Paleta.suave }
    }
    component Controles: RowLayout {
        property int alto: 26
        spacing: 4
        Boton { icono: "󰒮"; implicitHeight: parent.alto; implicitWidth: parent.alto + 8; onPulsado: if (raiz.p) raiz.p.previous() }
        Boton { icono: raiz.p && raiz.p.isPlaying ? "󰏤" : "󰐊"; implicitHeight: parent.alto; implicitWidth: parent.alto + 14; activo: true; onPulsado: if (raiz.p) raiz.p.togglePlaying() }
        Boton { icono: "󰒭"; implicitHeight: parent.alto; implicitWidth: parent.alto + 8; onPulsado: if (raiz.p) raiz.p.next() }
    }

    // Card: artwork on the left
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
            // (beside the buttons: with the spectrum on, which is the default, "Barra de progreso" did nothing on this card)
            RowLayout { Layout.fillWidth: true; spacing: 12
                Controles {}
                Progreso { Layout.fillWidth: true; Layout.topMargin: 6 } }
        }
    }
    // Vertical: big artwork on top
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
    // Compact: a pill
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
