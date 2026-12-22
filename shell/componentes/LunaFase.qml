import QtQuick
import "../nucleo"

// The moon at a phase f (0 new · 0.5 full · 1 new again), drawn with its real terminator
Item {
    id: lu
    property real f: 0
    property bool marcada: false
    property color claro: Paleta.texto                   // the lit part
    property color oscuro: Paleta.alfa(Paleta.texto, 0.14)  // and the rest of the disc
    property color borde: "transparent"                   // a full moon over a cream wallpaper needs an edge
    onBordeChanged: lienzo.requestPaint()
    onClaroChanged: lienzo.requestPaint()
    onOscuroChanged: lienzo.requestPaint()
    width: 26; height: 26
    implicitWidth: width; implicitHeight: height
    Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: Math.round(9 * Estilo.radioPeq / 12); visible: lu.marcada; color: "transparent"; border.width: 1.5; border.color: Paleta.texto }
    onFChanged: lienzo.requestPaint()
    Canvas {
        id: lienzo
        anchors.fill: parent
        Component.onCompleted: requestPaint()
        onPaint: {
            // only the lit part is painted: from the moon's edge (on the right when waxing) to the terminator, which is
            // half an ellipse of width cos(2πf). (A translucent shadow on top always looked like a half moon.)
            const g = getContext("2d"), r = width / 2, f = lu.f, crece = f < 0.5, k = Math.cos(2 * Math.PI * f), lado = crece ? 1 : -1
            g.reset()
            g.fillStyle = lu.oscuro; g.beginPath(); g.arc(r, r, r, 0, 2 * Math.PI); g.fill()
            g.fillStyle = lu.claro; g.beginPath()
            // (by angle, not by height: that flattened the poles into corners on a big moon)
            const n = Math.max(24, Math.round(r))
            for (let i = 0; i <= n; i++) { const a = Math.PI * i / n; g.lineTo(r + lado * r * Math.sin(a), r - r * Math.cos(a)) }
            for (let i = n; i >= 0; i--) { const a = Math.PI * i / n; g.lineTo(r + lado * k * r * Math.sin(a), r - r * Math.cos(a)) }
            g.closePath(); g.fill()
            if (lu.borde.a > 0) { const l = Math.max(1, r / 32); g.lineWidth = l; g.strokeStyle = lu.borde; g.beginPath(); g.arc(r, r, r - l / 2, 0, 2 * Math.PI); g.stroke() }
        }
    }
}
