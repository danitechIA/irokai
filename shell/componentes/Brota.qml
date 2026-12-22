import QtQuick
import "../nucleo"

// Content of a right-click menu: it grows a little from where it was opened (transformOrigin) instead of popping up in one frame.
Item {
    id: raiz
    property real paso: 1
    function brotar() { crece.restart() }
    opacity: Math.min(1, paso * 1.5); scale: 0.9 + 0.1 * paso
    NumberAnimation { id: crece; target: raiz; property: "paso"; from: 0; to: 1; duration: Math.round(Estilo.normal * 0.6); easing.type: Easing.OutCubic }
}
