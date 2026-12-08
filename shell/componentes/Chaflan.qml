import QtQuick
import QtQuick.Effects
import "../nucleo"

// Superficie de cristal de Irokai: esquinas redondeadas, relleno translúcido (Hyprland desenfoca detrás),
// borde fino de luz y sombra suave. (Se llama así por historia: todas las piezas la usan.)
Item {
    id: raiz
    property real corte: Estilo.corte                 // radio
    property color relleno: Paleta.alfa(Paleta.fondo, Estilo.opacidadPanel)
    property color borde: Paleta.brilloBorde
    property real grosor: 1
    property bool soportes: false                      // (sin uso en cristal)
    property bool brillo: false                        // sombra suave / halo del acento si es un control activo
    property color colorBrillo: "black"
    property bool cortarTodas: false                   // (sin uso: todas las esquinas son redondas)
    property string pegada: ""                         // arriba | abajo | izquierda | derecha: ese lado con las esquinas rectas
    Rectangle {
        id: forma
        anchors.fill: parent
        radius: Math.min(raiz.corte * 1.35, height / 2, width / 2)
        topLeftRadius: raiz.pegada === "arriba" || raiz.pegada === "izquierda" ? 0 : radius
        topRightRadius: raiz.pegada === "arriba" || raiz.pegada === "derecha" ? 0 : radius
        bottomLeftRadius: raiz.pegada === "abajo" || raiz.pegada === "izquierda" ? 0 : radius
        bottomRightRadius: raiz.pegada === "abajo" || raiz.pegada === "derecha" ? 0 : radius
        color: raiz.relleno
        border.width: raiz.grosor; border.color: raiz.borde
        layer.enabled: raiz.brillo && Rendimiento.efectos && Estilo.sombras
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: raiz.colorBrillo === Qt.color("black") ? Qt.rgba(0, 0, 0, 0.45) : Paleta.alfa(raiz.colorBrillo, 0.45)
            shadowBlur: 0.9; shadowVerticalOffset: 3; blurMax: 32 }
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
    }
}
