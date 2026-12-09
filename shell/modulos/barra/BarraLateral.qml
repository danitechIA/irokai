import QtQuick
import Quickshell
import Quickshell.Hyprland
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
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool der: aj.barraPosicion === "derecha"
    readonly property bool abajo: false   // (vertical: panels don't need to leave room at the bottom; every bar exposes this)
    readonly property string cara: Piezas.cara(aj)
    readonly property bool flota: Piezas.flota(cara)
    readonly property int ancho: aj.barraAlto + 10
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    anchors { top: true; bottom: true; left: !der; right: der }
    implicitWidth: flota ? ancho + 16 : ancho
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : (flota ? ancho + 12 : ancho)
    // "Auto-hide" works in this shape too (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: Paneles.registrar("barra", ventana)
    Component.onDestruction: Paneles.quitarRegistro("barra", ventana)

    // background: full-height glass attached to the edge, or a floating capsule
    Rectangle {
        id: fondo
        x: ventana.flota ? 8 : 0; y: ventana.flota ? 8 : 0
        width: ventana.ancho; height: parent.height - 2 * y
        radius: ventana.flota ? Estilo.radio * 1.4 : 0
        visible: ventana.cara !== "fina"
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
        border.width: ventana.flota ? 1 : 0; border.color: Paleta.brilloBorde
        Rectangle { visible: !ventana.flota && ventana.aj.barraBorde; width: 1; height: parent.height; x: ventana.der ? 0 : parent.width - 1; color: Paleta.velo(0.08) }
    }
    Rectangle {   // thin: a veil fading out from the edge
        visible: ventana.cara === "fina"; anchors.fill: parent
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Paleta.alfa(Paleta.superficie, ventana.der ? 0 : 0.55 * ventana.aj.barraOpacidad) }
            GradientStop { position: 1; color: Paleta.alfa(Paleta.superficie, ventana.der ? 0.55 * ventana.aj.barraOpacidad : 0) } }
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
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: "󰣇"; tono: Paleta.acento
                onPulsado: (bt) => Paneles.alternar(bt === Qt.RightButton ? "rueda" : "centro") }
            Column {   // workspaces: one dot each, the active one stretches downwards
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                readonly property int ultimo: Hypr.ultimo(ventana.monitor)
                readonly property int activo: ventana.monitor && ventana.monitor.activeWorkspace ? ventana.monitor.activeWorkspace.id : 1
                Repeater {
                    id: esc
                    model: Math.max(ventana.aj.barraEscritoriosMin, Math.min(10, parent.ultimo))
                    Rectangle {
                        required property int index
                        readonly property int num: Hypr.base(ventana.monitor) + index + 1
                        readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                        readonly property bool activo: num === parent.activo
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 8; height: activo ? 26 : 8; radius: 4
                        color: activo ? Paleta.acento : ws !== undefined && ws.toplevels.values.length > 0 ? Paleta.alfa(Paleta.texto, 0.7) : Paleta.alfa(Paleta.texto, 0.22)
                        Behavior on height { enabled: Ajustes.a.escritoriosMuelle; SpringAnimation { spring: 3.5; damping: 0.32 } }
                        MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: Hypr.irEscritorio(parent.num, ventana.monitor) }
                    }
                }
            }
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
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: UPower.displayDevice && UPower.displayDevice.state === UPowerDeviceState.Charging ? "󰂄" : "󰁹"; tam: 14 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) : ""; font.pixelSize: 10; color: Paleta.suave } }
            }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: Notificaciones.silencio ? "󰂛" : Notificaciones.lista.length ? "󰂞" : "󰂚"
                onPulsado: Paneles.alternar("notificaciones") }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: "󰐥"; tono: Paleta.error; onPulsado: Paneles.alternar("sesion") }
        }
    }
}
