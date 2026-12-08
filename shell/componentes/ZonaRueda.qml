import QtQuick
import "Rueda.js" as R

// MouseArea cuya rueda da pasos (+1 arriba o a la derecha, -1 abajo o a la izquierda), igual con ratón que con touchpad (ver Rueda.js)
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
