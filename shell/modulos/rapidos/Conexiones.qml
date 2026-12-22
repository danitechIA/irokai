import QtQuick
import "../../nucleo"
import "../../componentes"

// Network, Bluetooth and sound in a panel of their own, for the quick settings shapes that don't have these views (island,
// side and cards). Paneles.abrir("rapidos", "wifi") comes here by itself when one of those shapes is in use.
Panel {
    id: panel
    nombre: "conexiones"
    desde: Ajustes.a.barraPosicion
    alineacion: 1
    ancho: 380; alto: Math.max(vista.implicitHeight + 32, altoMinimo)
    property real altoMinimo: 0         // (doesn't shrink while it's open: see Rapidos.qml)
    onAbriendo: { altoMinimo = 0; vista.abrir(Paneles.vistasRapidos.indexOf(Paneles.argumento) >= 0 ? Paneles.argumento : "wifi") }
    onAbiertoChanged: if (!abierto) vista.dejarDeBuscar()
    Connections { target: vista; function onImplicitHeightChanged() { if (panel.abierto) panel.altoMinimo = Math.max(panel.altoMinimo, vista.implicitHeight + 32) } }
    Tarjeta { anchors.fill: parent }
    VistaConexion { id: vista; x: 16; y: 16; width: parent.width - 32; onVolver: Paneles.abrir("rapidos") }
}
