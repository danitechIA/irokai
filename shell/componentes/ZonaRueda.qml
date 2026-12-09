import QtQuick
import "Rueda.js" as R

// MouseArea whose wheel gives steps (+1 up or right, -1 down or left), same with a mouse or a touchpad (see Rueda.js)
MouseArea {
    id: zona
    signal paso(int dir)
    property real acumulado: 0
    onWheel: (r) => {
        const d = r.angleDelta.y !== 0 ? r.angleDelta.y : r.angleDelta.x
        const p = R.pasos(zona.acumulado, d)
        zona.acumulado = p.acum
        for (const s of p.pasos) zona.paso(s)
    }
}
