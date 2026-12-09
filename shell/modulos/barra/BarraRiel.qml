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
import "../../nucleo/AppsIconos.js" as AI

// "Rail" bar (barraCara "riel", with barraPosicion izquierda or derecha), used by the "Riel" profile. A
// column in the frame colour, 40 px usable width plus 10 px margin each side: logo at the top, workspaces in a
// capsule (each open app's icon below its workspace), the active window title written vertically, and at the bottom
// the tray, the stacked clock, the status capsule (volume, network, Bluetooth, battery) and a red power button.
// Measurements and colours (primary, secondary, tertiary, container) taken from other desktops; drawing and code are our own.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool der: aj.barraPosicion === "derecha"
    readonly property bool abajo: false   // (vertical: panels don't need to leave room at the bottom; every bar exposes this)
    readonly property int ancho: aj.barraAlto + 10          // 50 → 60: 40 usable + 10 per side
    readonly property int util: ancho - 20
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int grupo: 5
    readonly property int base: Math.floor((Math.max(1, activo) - 1) / grupo) * grupo
    readonly property string letra: Estilo.fuente
    anchors { top: true; bottom: true; left: !der; right: der }
    implicitWidth: ancho
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : ancho
    // "Auto-hide" works in this shape too (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: Paneles.registrar("barra", ventana)
    Component.onDestruction: Paneles.quitarRegistro("barra", ventana)

    // same colour as the frame: bar and frame are one piece
    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }

    Item {
        anchors.fill: parent; anchors.topMargin: 16; anchors.bottomMargin: 16

        // ── top
        Column {
            id: arriba
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
            // logo (opens the launcher, like the one in "Riel")
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: 26
                Icono { anchors.centerIn: parent; text: "󰣇"; tam: 20; color: Paleta.terciario }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "centro" : "lanzador") }
            }
            // workspaces in a capsule
            Rectangle {
                id: capsula
                anchors.horizontalCenter: parent.horizontalCenter
                width: ventana.util; height: lista.height + 8; radius: width / 2
                color: Paleta.capa
                // the active one: a primary circle that slides
                Rectangle {
                    id: marca
                    readonly property var it: rep.count ? rep.itemAt(Math.max(0, Math.min(ventana.grupo - 1, ventana.activo - 1 - ventana.base))) : null
                    x: 4; width: parent.width - 8; radius: width / 2
                    y: it ? lista.y + it.y : 4; height: it ? Math.max(width, it.alto) : width
                    color: Paleta.acento
                    Behavior on y { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                }
                Column {
                    id: lista
                    y: 4; width: parent.width; spacing: 4
                    Repeater {
                        id: rep
                        model: ventana.grupo
                        Item {
                            id: esc
                            required property int index
                            readonly property int num: ventana.base + index + 1
                            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                            readonly property var apps: ws ? ws.toplevels.values.slice(0, 4) : []
                            readonly property bool es: num === ventana.activo
                            readonly property real alto: col.height
                            width: lista.width; height: col.height
                            Column {
                                id: col; width: parent.width; spacing: 2
                                Item { width: parent.width; height: ventana.util - 8
                                    Text { anchors.centerIn: parent
                                        text: esc.es ? "◆" : esc.apps.length ? "●" : "•"
                                        font.pixelSize: esc.es ? 14 : esc.apps.length ? 12 : 13
                                        color: esc.es ? Paleta.sobreAcento : esc.apps.length ? Paleta.texto : Paleta.borde
                                        Behavior on color { ColorAnimation { duration: Estilo.normal } } } }
                                Repeater {
                                    model: esc.apps
                                    IconoM { required property var modelData
                                        anchors.horizontalCenter: parent.horizontalCenter; height: 20
                                        text: AI.de(AI.claseDe(modelData)); tam: 16
                                        color: esc.es ? Paleta.sobreAcento : Paleta.suave }
                                }
                                Item { width: 1; height: esc.apps.length ? 4 : 0 }
                            }
                            Pulsable { anchors.fill: parent; onClicked: Hypr.irEscritorio(esc.num, ventana.monitor) }
                        }
                    }
                }
                WheelHandler { onWheel: (e) => Hypr.irEscritorio(Math.max(Hypr.base(ventana.monitor) + 1, Math.min(Hypr.base(ventana.monitor) + 10, ventana.activo + (e.angleDelta.y > 0 ? -1 : 1))), ventana.monitor) }
            }
        }

        // ── active window: icon and the title, vertical
        Item {
            id: titulo
            readonly property var v: Hyprland.activeToplevel
            readonly property bool aqui: v && v.workspace && v.workspace.id === ventana.activo
            anchors.top: arriba.bottom; anchors.topMargin: 16; anchors.bottom: piezasAbajo.top; anchors.bottomMargin: 16
            anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util
            IconoM { id: icoApp; anchors.horizontalCenter: parent.horizontalCenter; text: titulo.aqui ? AI.de(AI.claseDe(titulo.v)) : "desktop_windows"; tam: 20; color: Paleta.acento }
            Text {
                readonly property real largo: titulo.height - icoApp.height - 8
                x: (parent.width + height) / 2; y: icoApp.height + 8
                width: Math.max(0, largo); elide: Text.ElideRight
                text: titulo.aqui ? (titulo.v.title || "") : "Escritorio"
                font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.acento
                transformOrigin: Item.TopLeft; rotation: 90
            }
        }

        // ── bottom
        Column {
            id: piezasAbajo
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; spacing: 12
            Column {   // tray
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: icoB
                        required property var modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        source: modelData.icon; implicitSize: 18
                        // (QsMenuAnchor isn't an Item: "parent" isn't valid inside it and threw a TypeError on creation)
                        QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.der ? Edges.Left : Edges.Right }
                        Pulsable { anchors.fill: parent
                            onClicked: (m) => { const it = icoB.modelData
                                if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                                else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                    }
                }
            }
            // the clock: calendar icon and hours over minutes, in the tertiary colour
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: reloj.height
                Column { id: reloj; anchors.horizontalCenter: parent.horizontalCenter; spacing: 2
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: "calendar_month"; tam: 18; color: Paleta.terciario }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horas(); font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.terciario }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.minutos(); font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.terciario } }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
            }
            // status in a capsule: volume, network, Bluetooth, battery
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: ventana.util; height: estado.height + 24; radius: width / 2; color: Paleta.capa
                Column {
                    id: estado; anchors.centerIn: parent; spacing: 8
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario
                        text: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : ventana.salida.audio.volume > 0.5 ? "volume_up" : ventana.salida.audio.volume > 0 ? "volume_down" : "volume_mute" }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario
                        text: Red.tipo === "cable" ? "cable" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "wifi_off" }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario; visible: Bluetooth.disponible
                        text: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled" }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario
                        readonly property var b: UPower.displayDevice
                        visible: b && b.isLaptopBattery
                        text: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar")
                        rotation: 0 }
                }
                Pulsable { anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.alternar("rapidos") } }
                WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
            }
            // power
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: 30
                Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: zonaApagar.containsMouse ? Paleta.alfa(Paleta.error, 0.14) : "transparent" }
                IconoM { anchors.centerIn: parent; text: "power_settings_new"; tam: 20; grosor: 700; color: Paleta.error }
                Pulsable { id: zonaApagar; anchors.fill: parent; onClicked: Paneles.alternar("sesion") }
            }
        }
    }
}
