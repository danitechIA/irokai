import QtQuick
import "../nucleo"
import "../nucleo/IconosMaterial.js" as M

// Material Symbols Rounded icon by name ("power_settings_new", "wifi"…): for the faces that imitate desktops
// built with those icons ("Riel", "Grupos", "Pastillas", "Burbujas"). The font ships in share/fuentes (Apache-2.0).
// Without the font, its Nerd Font twin: it used to write the name itself ("location_on") over the text next to it.
Item {
    id: raiz
    property string text: ""
    property real tam: 18
    property bool relleno: false
    property int grosor: 400
    property color color: Paleta.texto
    property int horizontalAlignment: Text.AlignHCenter
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Text {
        id: t
        anchors.fill: parent
        text: Estilo.hayMaterial || !raiz.text ? raiz.text : M.alReves(raiz.text)
        color: raiz.color
        font.family: Estilo.hayMaterial ? "Material Symbols Rounded" : Estilo.fuenteIconos
        font.pixelSize: raiz.tam
        font.variableAxes: Estilo.hayMaterial ? { "FILL": raiz.relleno ? 1 : 0, "wght": raiz.grosor, "opsz": Math.max(20, Math.min(48, raiz.tam)) } : ({})
        horizontalAlignment: raiz.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        // Qt's own distance-field drawing punches holes where the outlines of this variable font overlap (the unread bell)
        renderType: Text.NativeRendering
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
    }
}
