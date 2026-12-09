import QtQuick
import "../nucleo"

Text {
    color: Paleta.texto
    font.family: Estilo.fuente
    font.pixelSize: Estilo.texto
    // plain text: with Qt's AutoText a song or window title containing "<img src=http…>" was rendered as HTML
    // (and the image downloaded). Anyone who wants formatting asks for it (notifications, already sanitised)
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.hintingPreference: Font.PreferNoHinting
    font.features: { "tnum": 1 }   // tabular figures: the clock and percentages don't wobble
    Behavior on color { ColorAnimation { duration: Estilo.normal } }
}
