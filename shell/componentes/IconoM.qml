import QtQuick
import "../nucleo"

// Icono de Material Symbols Rounded por su nombre («power_settings_new», «wifi»…): para las caras que imitan escritorios
// hechos con esos iconos («Riel», «Grupos», «Pastillas», «Burbujas»). Letra incluida en share/fuentes (Apache-2.0).
Text {
    property real tam: 18
    property bool relleno: false
    property int grosor: 400
    color: Paleta.texto
    font.family: "Material Symbols Rounded"
    font.pixelSize: tam
    font.variableAxes: { "FILL": relleno ? 1 : 0, "wght": grosor, "opsz": Math.max(20, Math.min(48, tam)) }
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: Estilo.normal } }
}
