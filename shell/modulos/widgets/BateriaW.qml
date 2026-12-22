import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat

// Battery: ring with the percentage, whether it's charging and how much time is left (UPower), and below it the mouse, headphones,
// keyboard… that report theirs. On a desktop computer, only those; with nothing at all, "Enchufado".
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
    function tiempo(s) { return s > 0 ? Idioma.duracion(Math.max(1, s / 60)) : "" }
    readonly property string detalle: !hay ? Idioma.t("Sin batería") : b.state === UPowerDeviceState.FullyCharged ? Idioma.t("Cargada")
        : cargando ? (tiempo(b.timeToFull) ? Idioma.t("Llena en ") + tiempo(b.timeToFull) : Idioma.t("Cargando"))
        : (tiempo(b.timeToEmpty) ? Idioma.t("Quedan ") + tiempo(b.timeToEmpty) : Idioma.t("Con batería"))
    readonly property var otros: !Cat.opcion(datos, "perifericos") ? [] : UPower.devices.values.filter(d => d.ready && d.isPresent && !d.isLaptopBattery && d.percentage > 0
        && d.type !== UPowerDeviceType.LinePower && d.type !== UPowerDeviceType.Battery).slice(0, 6)
    function dibujo(t) {
        const T = UPowerDeviceType
        return t === T.Mouse || t === T.Touchpad ? "󰍽" : t === T.Keyboard ? "󰌌" : t === T.Headset || t === T.Headphones || t === T.Speakers || t === T.OtherAudio ? "󰋋"
            : t === T.GamingInput ? "󰊴" : t === T.Phone ? "󰄜" : t === T.Pen || t === T.Tablet ? "󰏫" : "󰂯"
    }
    readonly property bool conAnillo: hay || otros.length === 0
    implicitWidth: otros.length ? 250 : 230; implicitHeight: (conAnillo ? 112 : 20) + (otros.length ? otros.length * 30 + (conAnillo ? 4 : 10) : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Row {
        visible: raiz.conAnillo; anchors.horizontalCenter: parent.horizontalCenter; y: 18; spacing: 16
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
            Icono { anchors.centerIn: parent; text: !raiz.hay ? "󰚥" : raiz.cargando ? "󰂄" : "󰁹"; tam: 24; color: raiz.c }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Texto { text: raiz.hay ? Math.round(raiz.frac * 100) + "%" : Idioma.t("Enchufado"); width: Math.min(implicitWidth, 112); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; font.pixelSize: raiz.hay ? 30 : 20; font.weight: Estilo.pesoTitulos; font.family: Estilo.fuenteTitulo }
            Texto { text: raiz.detalle; color: Paleta.suave; font.pixelSize: 12 }
        }
    }
    Column {
        x: 18; y: raiz.conAnillo ? 108 : 14; width: parent.width - 36
        Repeater {
            model: raiz.otros
            Item {
                id: o
                required property var modelData
                readonly property color c: modelData.percentage < 0.15 ? Paleta.error : raiz.ac
                width: parent.width; height: 30
                Icono { anchors.verticalCenter: parent.verticalCenter; text: raiz.dibujo(o.modelData.type); tam: 16; color: o.c }
                Texto { x: 26; width: parent.width - 26 - 96; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: o.modelData.model || Idioma.t("Dispositivo"); font.pixelSize: 12 }
                Rectangle { anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } width: 48; height: 6; radius: 3; color: Paleta.alfa(o.c, 0.18)
                    Rectangle { width: Math.max(6, 48 * Math.min(1, o.modelData.percentage)); height: 6; radius: 3; color: o.c } }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Math.round(o.modelData.percentage * 100) + "%"; font.pixelSize: 11; color: Paleta.suave }
            }
        }
    }
}
