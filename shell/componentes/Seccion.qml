import QtQuick
import QtQuick.Layouts
import "../nucleo"

// Section title: the small kanji in its tone and the name in soft grey (like the sections in macOS Settings)
RowLayout {
    id: raiz
    property string titulo
    property string kanji: ""
    property int tono: 0
    spacing: 8
    Texto { visible: raiz.kanji !== ""; text: raiz.kanji; color: Estilo.tono(raiz.tono); font.pixelSize: 14; font.bold: true }
    // lowercase except shortcuts ("Cambiar de app (Super+Tab)", not "(super+tab)")
    Texto { text: Estilo.mayus(raiz.titulo.toLowerCase()).replace(/\b[a-z]+(\+[a-z0-9]+)+\b/g, (m) => m.split("+").map(Estilo.mayus).join("+")); color: Paleta.suave; font.weight: Font.DemiBold; font.pixelSize: Estilo.textoPeq + 1 }
    Item { Layout.fillWidth: true }
}
