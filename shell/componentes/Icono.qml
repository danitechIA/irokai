import QtQuick
import "../nucleo"
import "../nucleo/IconosMaterial.js" as M

// Icons from the Nerd Font (no images: crisp and cheap). With "Icons: Material" (Centre → Design → Font) the same
// icons are drawn with Material Symbols Rounded, like "Riel", "Grupos", "Pastillas" or "Burbujas" (nucleo/IconosMaterial.js);
// anything not in the table stays on the Nerd Font. "relleno" draws them filled (like the active ones on those desktops).
// It's an Item wrapping a Text, so the glyph the caller sets ("text") can be swapped for the icon name.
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
