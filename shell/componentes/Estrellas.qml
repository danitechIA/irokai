import QtQuick
import "../nucleo"

// Polvo de estrellas quieto en el fondo de un panel (Centro → Diseño → «Estrellas en los paneles»), como los paneles de
// «Anillos». Puntos fijos, sin animación: no gasta nada al estar abierto. Posiciones pseudoaleatorias con semilla
// (siempre las mismas en el mismo panel).
Item {
    id: e
    property int cuantas: 34
    property int semilla: 7
    property color tono: Paleta.texto
    function azar(i, j) { const x = Math.sin((i + 1) * 12.9898 + (j + 1) * 78.233 + e.semilla * 37.719) * 43758.5453; return x - Math.floor(x) }
    Repeater {
        model: e.cuantas
        Rectangle {
            required property int index
            readonly property real t: 1 + e.azar(index, 3) * 1.8
            x: 14 + e.azar(index, 1) * (e.width - 28); y: 14 + e.azar(index, 2) * (e.height - 28)
            width: t; height: t; radius: t / 2; color: e.tono
            opacity: 0.12 + e.azar(index, 4) * 0.4
        }
    }
}
