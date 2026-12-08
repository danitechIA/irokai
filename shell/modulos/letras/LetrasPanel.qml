import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Letras (Super+Shift+M): karaoke a pantalla completa sobre la carátula desenfocada; la línea actual, grande y nítida
Panel {
    id: panel
    cristalSolo: false     // no es una tarjeta: tapa la pantalla (Panel.qml, «Detrás del panel»)
    nombre: "letras"
    desde: "centro"; oscurecer: 0.75; margen: 0
    ancho: screen.width; alto: screen.height
    // (se crea ya abierto: sin esto solo restaba al cerrarse y el contador quedaba en negativo)
    property bool pide: false
    function pedir(si) { if (si !== pide) { Letras.usuarios += si ? 1 : -1; pide = si } }
    onAbiertoChanged: pedir(abierto)
    Component.onCompleted: pedir(abierto)
    Component.onDestruction: pedir(false)
    readonly property var p: Musica.actual
    // el fondo siempre es oscuro (oscurecer 0,75 + carátula desenfocada y con menos brillo): letra clara siempre. Con el
    // tema claro salía gris oscuro sobre oscuro y no se leía (04/12/2026)
    readonly property color tinta: "#f4f4f4"
    readonly property color tintaSuave: Qt.rgba(1, 1, 1, 0.62)

    // la carátula desenfocada de fondo; sin carátula, el fondo de escritorio
    Image { id: portada; anchors.fill: parent; source: panel.p && panel.p.trackArtUrl ? panel.p.trackArtUrl : (Fondo.actual ? Irokai.url(Fondo.actual) : ""); fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true; sourceSize: Qt.size(400, 400) }
    MultiEffect { anchors.fill: parent; source: portada; blurEnabled: true; blur: 1; blurMax: 64; brightness: -0.35; saturation: 0.2; opacity: portada.status === Image.Ready ? 0.85 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.lento } } }

    ColumnLayout {
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
        Texto { Layout.alignment: Qt.AlignHCenter; text: panel.p ? panel.p.trackTitle : "Nada sonando"; color: panel.tinta; font.pixelSize: 22; font.weight: Font.Bold }
        Texto { Layout.alignment: Qt.AlignHCenter; text: panel.p ? panel.p.trackArtist : ""; color: panel.tintaSuave; font.pixelSize: 16 }
    }
    // Letra sincronizada: la lista se desplaza suave para que la línea actual quede en el centro
    ListView {
        id: lista
        anchors.fill: parent; anchors.topMargin: 150; anchors.bottomMargin: 110
        visible: Letras.lineas.length > 0
        model: Letras.lineas
        interactive: false; clip: true
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: height / 2 - 30; preferredHighlightEnd: height / 2 + 30
        highlightMoveDuration: 450
        currentIndex: Math.max(0, Letras.actual)
        delegate: Texto {
            required property var modelData
            required property int index
            readonly property int dist: Math.abs(index - Letras.actual)
            width: lista.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            text: modelData.texto
            font.pixelSize: index === Letras.actual ? 38 : 26; font.weight: index === Letras.actual ? Font.Bold : Font.Medium
            color: index === Letras.actual ? panel.tinta : Paleta.alfa(panel.tinta, Math.max(0.2, 0.55 - dist * 0.1))
            topPadding: 10; bottomPadding: 10
            Behavior on font.pixelSize { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Estilo.normal } }
        }
    }
    // Sin sincronizar: el texto entero, desplazable
    Flickable {
        anchors.fill: parent; anchors.topMargin: 150; anchors.bottomMargin: 110
        visible: !lista.visible && Letras.sinSincronizar !== ""
        contentHeight: plano.implicitHeight; clip: true
        Texto { id: plano; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: Letras.sinSincronizar; color: panel.tinta; font.pixelSize: 20; lineHeight: 1.4 }
    }
    Column {
        anchors.centerIn: parent; visible: !lista.visible && Letras.sinSincronizar === ""; spacing: Math.round(10 * Estilo.aire)
        Icono { anchors.horizontalCenter: parent.horizontalCenter; tam: 48; color: Paleta.alfa(panel.tinta, 0.35)
            text: !panel.p ? "󰝛" : Letras.estado === "buscando" ? "󰔟" : "󰎈" }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; color: panel.tintaSuave; font.pixelSize: 18
            text: !panel.p ? "Pon música para ver la letra" : Letras.estado === "buscando" ? "Buscando la letra…" : "No hay letra para esta canción" }
    }
    // (a pantalla completa y sin nada sonando no había ninguna pista de cómo salir)
    Texto { anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        color: Paleta.alfa(panel.tinta, 0.45); font.pixelSize: Estilo.textoPeq; text: "Esc para cerrar" }
    RowLayout {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(8 * Estilo.aire)
        visible: panel.p !== null
        Boton { sobreOscuro: true; icono: "󰒮"; onPulsado: panel.p.previous() }
        Boton { sobreOscuro: true; icono: panel.p && panel.p.isPlaying ? "󰏤" : "󰐊"; activo: true; implicitWidth: 52; onPulsado: panel.p.togglePlaying() }
        Boton { sobreOscuro: true; icono: "󰒭"; onPulsado: panel.p.next() }
    }
}
