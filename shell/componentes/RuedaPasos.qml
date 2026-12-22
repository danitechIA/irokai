import QtQuick
import "Rueda.js" as R

// WheelHandler that gives steps (+1 up or right, -1 down or left), for pieces that can't use a ZonaRueda MouseArea.
// A bare WheelHandler counted every event as a step and, by default, ignores touchpads altogether (see Rueda.js).
WheelHandler {
    id: rueda
    signal paso(int dir)
    property real acumulado: 0
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    orientation: Qt.Vertical
    onWheel: (e) => {
        const p = R.pasos(rueda.acumulado, e.angleDelta.y)
        rueda.acumulado = p.acum
        for (const s of p.pasos) rueda.paso(s)
    }
}
