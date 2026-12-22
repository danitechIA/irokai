import QtQuick
import "../nucleo"

Text {
    color: Paleta.texto
    font.family: Estilo.fuente
    font.pixelSize: Estilo.texto
    // plain text: with Qt's AutoText a song or window title containing "<img src=http…>" was rendered as HTML
    // (and the image downloaded). Anyone who wants formatting asks for it (notifications, already sanitised)
    textFormat: Text.PlainText
    // desktop widgets with "Outline": dark edge around the letters (Widgets.qml puts contornoTexto on each widget's Loader;
    // found once, walking up the parents, then bound)
    property bool contorno: false
    // (a Loader only reparents its item after it completes, so look again when the parent changes; the walk ends at the
    // first ancestor that has it or at the window, cheap and only on (re)parenting)
    property Item escalador: null
    function buscarContorno() { escalador = Estilo.escalado(this); for (let p = parent; p; p = p.parent) if (p.contornoTexto !== undefined) { const q = p; contorno = Qt.binding(() => q.contornoTexto); return } }
    Component.onCompleted: buscarContorno()
    onParentChanged: buscarContorno()
    style: contorno ? Text.Outline : Text.Normal
    styleColor: Qt.rgba(0, 0, 0, 0.9)
    renderType: contorno || (escalador && escalador.letraLibre) ? Text.QtRendering : Text.NativeRendering
    font.hintingPreference: Font.PreferNoHinting
    font.features: { "tnum": 1 }   // tabular figures: the clock and percentages don't wobble
    Behavior on color { ColorAnimation { duration: Estilo.normal } }
}
