import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"

// Esquinas activas (como en macOS): llevar el ratón a una esquina de la pantalla hace algo (Centro → Pantalla y bloqueo).
// Una ventanita de 2×2 px por esquina que tenga algo puesto (ninguna por defecto: sin ellas no cambia nada). Espera un
// momento para no saltar al pasar de largo, y no hace nada con algo a pantalla completa (juegos, vídeos) ni bloqueado.
Scope {
    id: raiz
    required property var modelData
    readonly property var pantalla: modelData
    readonly property var esquinas: [["ai", Ajustes.a.esquinaArribaIzq], ["ad", Ajustes.a.esquinaArribaDer],
                                     ["bi", Ajustes.a.esquinaAbajoIzq], ["bd", Ajustes.a.esquinaAbajoDer]]
                                    .filter(e => e[1] && e[1] !== "nada" && !compartida(e[0])).map(e => e[0] + ":" + e[1])

    // Con dos pantallas juntas, la esquina que toca la otra pantalla se salta (como en macOS): al pasar el ratón de una a
    // otra por el borde de arriba se abría la acción sin querer. d: "ai", "ad", "bi", "bd"
    function compartida(d) {
        const s = pantalla; if (!s) return false
        const der = d[1] === "d", arr = d[0] === "a"
        const puntos = [[der ? s.x + s.width : s.x - 1, arr ? s.y : s.y + s.height - 1],      // al lado
                        [der ? s.x + s.width - 1 : s.x, arr ? s.y - 1 : s.y + s.height]]      // encima / debajo
        return Quickshell.screens.some(o => o !== s && o.name !== s.name && puntos.some(p =>
            p[0] >= o.x && p[0] < o.x + o.width && p[1] >= o.y && p[1] < o.y + o.height))
    }

    function hacer(accion) {
        if (accion === "bloquear") Sesion.bloquear()
        else if (accion === "nomolestar") { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.guardar() }
        else Paneles.alternar(accion)
    }

    Variants {
        model: raiz.esquinas
        PanelWindow {
            id: esquina
            required property string modelData
            readonly property string donde: modelData.split(":")[0]
            readonly property string accion: modelData.split(":")[1]
            screen: raiz.pantalla
            anchors { top: donde[0] === "a"; bottom: donde[0] === "b"; left: donde[1] === "i"; right: donde[1] === "d" }
            implicitWidth: 2; implicitHeight: 2
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "irokai-esquina"
            visible: !Rendimiento.pantallaCompleta && !Sesion.bloqueada
            MouseArea {
                anchors.fill: parent; hoverEnabled: true
                onEntered: espera.restart()
                onExited: espera.stop()
                // una llegada a la esquina = una acción: al abrirse el panel cambia lo que hay bajo el puntero (en las
                // esquinas de arriba deja libre la franja de la barra), la esquina recibía otro «entrar» y a los 250 ms
                // lo volvía a alternar: se abría y se cerraba solo (auditoría 07/12/2026, ratón de verdad)
                property real ultima: 0
                Timer { id: espera; interval: 250
                    onTriggered: { if (Date.now() - parent.ultima < 1200) return; parent.ultima = Date.now(); raiz.hacer(esquina.accion) } }
            }
        }
    }
}
