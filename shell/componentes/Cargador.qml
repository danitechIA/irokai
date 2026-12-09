import QtQuick
import Quickshell
import "../nucleo"

// Loads a panel (on every display) only while it's open, and releases it shortly after it closes
// (letting the animation finish). That way idle memory is just the bar, the dock and the wallpaper.
// Panels opened often (Centre, launcher, app switcher) stay loaded for a while ("mantener", in ms) and open
// instantly next time; "precargar" creates them at startup (the Super+Tab switcher has to appear immediately).
LazyLoader {
    id: raiz
    required property string nombre
    property bool retener: precargar
    property int mantener: 1500
    property bool precargar: false
    active: Paneles.abierto === nombre || retener
    readonly property bool pedido: Paneles.abierto === nombre
    onPedidoChanged: { if (pedido) { suelta.stop(); retener = true } else suelta.restart() }
    Component.onCompleted: Paneles.conocer(nombre)
    property Timer suelta: Timer { interval: raiz.mantener; onTriggered: if (!raiz.precargar) raiz.retener = false }
}
