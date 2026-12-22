import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Lyrics (Super+Shift+M): full-screen karaoke over the blurred artwork; the current line large and sharp
Panel {
    id: panel
    cristalSolo: false     // not a card: it covers the screen (Panel.qml, "Behind the panel")
    nombre: "letras"
    desde: "centro"; oscurecer: 0.75; margen: 0
    ancho: screen.width; alto: screen.height
    // (created already open: without this it only decremented on close and the counter went negative)
    property bool pide: false
    function pedir(si) { if (si !== pide) { Letras.usuarios += si ? 1 : -1; pide = si } }
    onAbiertoChanged: pedir(abierto)
    Component.onCompleted: pedir(abierto)
    Component.onDestruction: pedir(false)
    readonly property var p: Musica.actual
    caja.Keys.onPressed: (k) => k.accepted = Musica.tecla(k)
    onAbriendo: caja.forceActiveFocus()
    // the background is always dark (0.75 dim + blurred, darkened artwork), so the text is always light. With the
    // light theme it came out dark grey on dark and was unreadable
    readonly property color tinta: "#f4f4f4"
    readonly property color tintaSuave: Qt.rgba(1, 1, 1, 0.62)

    // the blurred artwork as background; without artwork, the desktop wallpaper
    Image { id: portada; anchors.fill: parent; source: panel.p && panel.p.trackArtUrl ? panel.p.trackArtUrl : (Fondo.actual ? Irokai.url(Fondo.actual) : ""); fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true; sourceSize: Qt.size(400, 400) }
    MultiEffect { anchors.fill: parent; source: portada; blurEnabled: true; blur: 1; blurMax: 64; brightness: -0.35; saturation: 0.2; opacity: portada.status === Image.Ready ? 0.85 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.lento } } }

    ColumnLayout {
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
        Texto { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: panel.ancho - 160; elide: Text.ElideRight; text: panel.p ? panel.p.trackTitle : Idioma.t("Nada sonando"); color: panel.tinta; font.pixelSize: Math.round(22 * Estilo.escala); font.weight: Font.Bold }
        Texto { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: panel.ancho - 160; elide: Text.ElideRight; text: panel.p ? panel.p.trackArtist : ""; color: panel.tintaSuave; font.pixelSize: Math.round(16 * Estilo.escala) }
    }
    // Synced lyrics: the list scrolls smoothly to keep the current line centred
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
            font.pixelSize: Math.round((index === Letras.actual ? 38 : 26) * Estilo.escala); font.weight: index === Letras.actual ? Font.Bold : Font.Medium
            color: index === Letras.actual ? panel.tinta : Paleta.alfa(panel.tinta, Math.max(0.2, 0.55 - dist * 0.1))
            topPadding: 10; bottomPadding: 10
            Behavior on font.pixelSize { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Estilo.normal } }
            // click a line = jump there
            MouseArea { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(parent.width, parent.contentWidth + 40); height: parent.height; enabled: !!panel.p && panel.p.canSeek
                cursorShape: Qt.PointingHandCursor; onClicked: { panel.p.position = parent.modelData.t; Letras.posicion = parent.modelData.t } }
        }
    }
    // Unsynced: the whole text, scrollable
    Flickable {
        anchors.fill: parent; anchors.topMargin: 150; anchors.bottomMargin: 110
        visible: !lista.visible && Letras.sinSincronizar !== ""
        contentHeight: plano.implicitHeight; clip: true
        Texto { id: plano; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: Letras.sinSincronizar; color: panel.tinta; font.pixelSize: Math.round(20 * Estilo.escala); lineHeight: 1.4 }
    }
    Column {
        anchors.centerIn: parent; visible: !lista.visible && Letras.sinSincronizar === ""; spacing: Math.round(10 * Estilo.aire)
        Icono { anchors.horizontalCenter: parent.horizontalCenter; tam: 48; color: Paleta.alfa(panel.tinta, 0.35)
            text: !panel.p ? "󰝛" : Letras.estado === "buscando" ? "󰔟" : "󰎈" }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; color: panel.tintaSuave; font.pixelSize: Math.round(18 * Estilo.escala)
            text: !panel.p ? Idioma.t("Pon música para ver la letra") : Letras.estado === "buscando" ? Idioma.t("Buscando la letra…") : Idioma.t("No hay letra para esta canción") }
    }
    // (full screen with nothing playing gave no hint of how to get out)
    Texto { anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
        color: Paleta.alfa(panel.tinta, 0.45); font.pixelSize: Estilo.textoPeq; text: lista.visible && panel.p && panel.p.canSeek ? Idioma.t("Pulsa una frase para ir a ella · Espacio pausa · ← → canción · Esc cierra") : Idioma.t("Esc para cerrar") }
    RowLayout {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(8 * Estilo.aire)
        visible: panel.p !== null
        Boton { sobreOscuro: true; icono: "󰒮"; onPulsado: panel.p.previous() }
        Boton { sobreOscuro: true; icono: panel.p && panel.p.isPlaying ? "󰏤" : "󰐊"; activo: true; implicitWidth: 52; onPulsado: panel.p.togglePlaying() }
        Boton { sobreOscuro: true; icono: "󰒭"; onPulsado: panel.p.next() }
    }
}
