import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat

// Battery: ring with the percentage, whether it's charging and how much time is left (UPower). No battery: "Enchufado".
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property var b: UPower.displayDevice
    readonly property bool hay: b !== null && b.isLaptopBattery
    readonly property real frac: hay ? Math.max(0, Math.min(1, b.percentage)) : 1
    readonly property bool cargando: hay && (b.state === UPowerDeviceState.Charging || b.state === UPowerDeviceState.FullyCharged || !UPower.onBattery)
    readonly property color c: frac < 0.15 && !cargando ? Paleta.error : ac
    function tiempo(s) { if (!(s > 0)) return ""; const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60); return (h ? h + " h " : "") + m + " min" }
    readonly property string detalle: !hay ? "Enchufado" : b.state === UPowerDeviceState.FullyCharged ? "Cargada"
        : cargando ? (tiempo(b.timeToFull) ? "Llena en " + tiempo(b.timeToFull) : "Cargando")
        : (tiempo(b.timeToEmpty) ? "Quedan " + tiempo(b.timeToEmpty) : "Con batería")
    implicitWidth: 230; implicitHeight: 112
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Row {
        anchors.centerIn: parent; spacing: 16
        Item {
            width: 76; height: 76
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Paleta.alfa(raiz.c, 0.18); strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 38; centerY: 38; radiusX: 32; radiusY: 32; startAngle: -90; sweepAngle: 360 } }
                ShapePath { strokeColor: raiz.c; strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 38; centerY: 38; radiusX: 32; radiusY: 32; startAngle: -90; sweepAngle: 360 * raiz.frac
                        Behavior on sweepAngle { NumberAnimation { duration: Estilo.lento; easing.type: Easing.OutCubic } } } }
            }
            Icono { anchors.centerIn: parent; text: raiz.cargando ? "󰂄" : "󰁹"; tam: 24; color: raiz.c }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Texto { text: raiz.hay ? Math.round(raiz.frac * 100) + "%" : "—"; font.pixelSize: 30; font.weight: Estilo.pesoTitulos; font.family: Estilo.fuenteTitulo }
            Texto { text: raiz.detalle; color: Paleta.suave; font.pixelSize: 12 }
        }
    }
}
