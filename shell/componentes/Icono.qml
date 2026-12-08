import QtQuick
import "../nucleo"
import "../nucleo/IconosMaterial.js" as M

// Iconos con la Nerd Font (sin imágenes: nítidos y baratos). Con «Iconos: Material» (Centro → Diseño → Letra) los mismos
// iconos salen con Material Symbols Rounded, los de «Riel», «Grupos», «Pastillas» o «Burbujas» (nucleo/IconosMaterial.js);
// el que no está en la tabla sigue con la Nerd Font. «relleno» los pinta llenos (como los activos de esos escritorios).
// Es un Item con un Text dentro: así el glifo que pone quien lo usa («text») se puede cambiar por el nombre del icono.
Item {
    id: raiz
    property string text: ""
    property real tam: 16
    property color color: Paleta.texto
    property bool relleno: false
    property int horizontalAlignment: Text.AlignHCenter
    readonly property string material: Ajustes.a.iconos === "material" ? M.nombre(text) : ""
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Text {
        id: t
        anchors.fill: parent
        text: raiz.material || raiz.text
        color: raiz.color
        font.pixelSize: raiz.material ? Math.round(raiz.tam * 1.15) : raiz.tam
        font.family: raiz.material ? "Material Symbols Rounded" : Estilo.fuenteIconos
        font.variableAxes: raiz.material ? { "FILL": raiz.relleno ? 1 : 0, "opsz": Math.max(20, Math.min(48, raiz.tam)) } : ({})
        horizontalAlignment: raiz.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        renderType: Text.NativeRendering
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
    }
}
