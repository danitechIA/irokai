import QtQuick
import Quickshell
import "../nucleo"

// Carga un panel (en todas las pantallas) solo mientras está abierto, y lo suelta un poco después de cerrarse
// (deja terminar la animación). Así la memoria en reposo es solo la de la barra, el dock y el fondo.
// Los que se abren a menudo (Centro, lanzador, cambiador de apps) se quedan cargados un rato («mantener», en ms) y se
// abren al instante la siguiente vez; «precargar» los crea ya al arrancar (el cambiador de Super+Tab: tiene que salir ya).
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
