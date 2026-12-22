import QtQuick
import Quickshell
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Piezas.js" as Piezas

// Vertical bar (barraPosicion "izquierda" or "derecha"): seal, workspaces in a column and what's playing at the top;
// the stacked clock (hours over minutes) in the middle; tray, volume, battery, notifications and power at the bottom.
// Attached to the edge with the "menus"/"fina" faces, or floating and rounded with "islas"/"pildoras". Idea from desktops
// with a side bar ("Grupos", "Burbujas"); our own pieces. Same panels as the regular bar: Hoy, quick settings,
// notifications, music and session.
BarraBase {
    id: ventana
    readonly property bool der: aj.barraPosicion === "derecha"
    readonly property bool abajo: false   // (vertical: panels don't need to leave room at the bottom; every bar exposes this)
    readonly property string cara: Piezas.cara(aj)
    readonly property bool flota: Piezas.flota(cara)
    readonly property int ancho: aj.barraAlto + 10
    readonly property var reproductor: Musica.actual
    anchors { top: true; bottom: true; left: !der; right: der }
    implicitWidth: flota ? ancho + 16 : ancho
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : (flota ? ancho + 12 : ancho)
    usaSistema: false      // shows no CPU/RAM numbers

    // background: full-height glass attached to the edge, or a floating capsule
    Rectangle {
        id: fondo
        x: ventana.flota ? 8 : 0; y: ventana.flota ? 8 : 0
        width: ventana.ancho; height: parent.height - 2 * y
        radius: ventana.flota ? Estilo.radio * 1.4 : 0
        // with the screen frame on, the frame paints this strip (one shape with the frame: Marco.qml, pintaBarra)
        visible: ventana.cara !== "fina" && !(ventana.aj.marcoPantalla && !ventana.flota && !ventana.aj.barraAutoOcultar)
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion))
        border.width: ventana.flota ? 1 : 0; border.color: Paleta.brilloBorde
        Rectangle { visible: !ventana.flota && ventana.aj.barraBorde; width: 1; height: parent.height; x: ventana.der ? 0 : parent.width - 1; color: Paleta.velo(0.08) }
    }
    Rectangle {   // thin: a veil fading out from the edge
        id: velaFina; visible: ventana.cara === "fina"; anchors.fill: parent
        readonly property real veloFino: Math.min(1, Fondo.velo(0.55 * ventana.aj.barraOpacidad, ventana.aj.barraPosicion) * 1.15)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Paleta.alfa(Paleta.superficie, ventana.der ? 0 : velaFina.veloFino) }
            GradientStop { position: 1; color: Paleta.alfa(Paleta.superficie, ventana.der ? velaFina.veloFino : 0) } }
    }

    component Boton_: Item {
        id: b
        property string icono
        property color tono: Paleta.texto
        signal pulsado(int boton)
        implicitWidth: ventana.ancho - 8; implicitHeight: ventana.ancho - 12
        Rectangle { anchors.fill: parent; radius: Estilo.radio; color: z_.containsMouse ? Paleta.velo(0.1) : "transparent"
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Icono { anchors.centerIn: parent; text: b.icono; tam: Math.round(ventana.aj.barraAlto * 0.5); color: b.tono }
        MouseArea { id: z_; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; onClicked: (m) => b.pulsado(m.button) }
    }

    Item {
        x: fondo.x; y: fondo.y + 6; width: ventana.ancho; height: fondo.height - 12

        // ── top: seal, workspaces, music
        Column {
            id: arriba
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: Signos.distro; tono: Paleta.acento
                onPulsado: (bt) => Paneles.alternar(bt === Qt.RightButton ? "rueda" : "centro") }
            Escritorios { anchors.horizontalCenter: parent.horizontalCenter; vertical: true; monitor: ventana.monitor; visible: ventana.aj.barraEscritorios !== "nada" }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; visible: ventana.reproductor !== null
                icono: ventana.reproductor && ventana.reproductor.isPlaying ? "󰏤" : "󰝚"; tono: Paleta.neon
                onPulsado: (bt) => { if (bt === Qt.LeftButton) Paneles.alternar("musica"); else if (ventana.reproductor) ventana.reproductor.togglePlaying() } }
        }

        // ── centre: the stacked clock
        Item {   // (the click area sits outside the column: inside it, sized to it, it caused a layout loop)
            anchors.centerIn: parent; width: hora.implicitWidth + 8; height: hora.implicitHeight
            Column {
                id: hora; anchors.centerIn: parent; spacing: -4
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horas(); font.pixelSize: ventana.aj.barraAlto * 0.55; font.weight: Font.DemiBold }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.minutos(); font.pixelSize: ventana.aj.barraAlto * 0.55; color: Paleta.acento }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; visible: EnCurso.tipo !== ""; topPadding: 8; horizontalAlignment: Text.AlignHCenter
                    text: EnCurso.icono + "\n" + EnCurso.corta; color: EnCurso.tono; font.pixelSize: Math.round(ventana.aj.barraAlto * 0.3); font.features: ({ "tnum": 1 }) }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
        }

        // ── bottom: tray, volume, battery, notifications, power
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; spacing: 6
            Repeater {
                model: SystemTray.items
                IconImage {
                    id: icoB
                    required property var modelData
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: modelData.icon; implicitSize: Math.round(ventana.aj.barraAlto * 0.5)
                    QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.der ? Edges.Left : Edges.Right }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => { const it = parent.modelData
                            if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                            else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                }
            }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter
                icono: !ventana.salida || ventana.salida.audio.muted ? "󰖁" : ventana.salida.audio.volume > 0.5 ? "󰕾" : "󰖀"
                onPulsado: (bt) => { if (bt === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted
                                     else Paneles.alternar("rapidos") }
                ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.NoButton
                    onPaso: (s) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + s * 0.05)) } } }
            Item {   // battery (only if there is one)
                anchors.horizontalCenter: parent.horizontalCenter
                visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                implicitWidth: ventana.ancho - 8; implicitHeight: bat.implicitHeight + 4
                Column { id: bat; anchors.centerIn: parent; spacing: 0
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; color: Signos.bateriaBaja ? Paleta.error : Paleta.texto; text: Signos.cargando ? "󰂄" : ["󰂎","󰁺","󰁻","󰁼","󰁽","󰁾","󰁿","󰂀","󰂁","󰂂","󰁹"][Math.round(Signos.bateriaPct / 10)]; tam: 14 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) : ""; font.pixelSize: 10; color: Paleta.suave } }
            }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: Notificaciones.silencio ? "󰂛" : Notificaciones.lista.length ? "󰂞" : "󰂚"
                onPulsado: Paneles.alternar("notificaciones") }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: "󰐥"; tono: Paleta.error; onPulsado: Paneles.alternar("sesion") }
        }
    }
}
