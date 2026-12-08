import QtQuick
import "../nucleo"

Text {
    color: Paleta.texto
    font.family: Estilo.fuente
    font.pixelSize: Estilo.texto
    // texto tal cual: con el AutoText de Qt, un título de canción o de ventana con «<img src=http…>» se dibujaba como HTML
    // (y se bajaba la imagen). Quien quiera formato lo pide (las notificaciones, ya limpias)
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.hintingPreference: Font.PreferNoHinting
    font.features: { "tnum": 1 }   // cifras de igual ancho: la hora y los % no bailan
    Behavior on color { ColorAnimation { duration: Estilo.normal } }
}
