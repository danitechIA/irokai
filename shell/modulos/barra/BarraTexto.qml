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

// "Text" bar (barraCara "texto", top or bottom), used by the "Texto" profile. Thin (26 px), no boxes or
// pills: just monospace text and 13 px icons on a strip in the background colour. Left: the Irokai
// logo (opens the launcher), workspace numbers (the active one in the text colour, the rest dimmed) and
// a triangle when updates are available. Centre: caffeine if on, the mic if muted, "Miércoles 17:33" and the
// weather. Right: the arrow that expands the tray and the Bluetooth, volume, network and battery icons, no numbers.
// Measurements taken from other desktops; drawing and code are our own, no logo of theirs.
PanelWindow {
    id: ventana
    required property var modelData
    readonly property var monitor: Hyprland.monitorFor(modelData)
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property string mono: Estilo.fuenteMono
    property bool bandejaAbierta: false
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto
    // "Auto-hide" works in this shape too (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, ventana.aj.barraOpacidad) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // 27 px slot with a 13 px icon; the icon brightens on hover
    component Ico: Item {
        id: ic
        property string icono: ""
        property bool apagado: false
        signal pulsado(int boton)
        width: 27; height: ventana.alto
        IconoM { anchors.centerIn: parent; text: ic.icono; tam: 14
            color: zI.containsMouse ? Paleta.texto : ic.apagado ? Paleta.suave : Paleta.alfa(Paleta.texto, 0.85) }
        Pulsable { id: zI; anchors.fill: parent; onClicked: (m) => ic.pulsado(m.button) }
    }
    component Letra: Text {
        font.family: ventana.mono; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.alfa(Paleta.texto, 0.85)
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }

    // ── left: logo, workspaces and updates
    Row {
        x: 6; height: parent.height
        Item {   // the look's kanji as the logo (opens the launcher; right click, the power menu)
            width: 30; height: parent.height
            Letra { anchors.centerIn: parent; text: Sistema.kanji || "色"; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: zL.containsMouse ? Paleta.acento : Paleta.texto }
            Pulsable { id: zL; anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "sesion" : "lanzador") }
        }
        Repeater {
            model: Math.max(4, Hypr.ultimo(ventana.monitor))
            Item {
                required property int index
                readonly property int num: Hypr.base(ventana.monitor) + index + 1
                readonly property bool es: ventana.monitor && ventana.monitor.activeWorkspace && ventana.monitor.activeWorkspace.id === num
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                width: 22; height: ventana.alto
                Letra { anchors.centerIn: parent; text: (parent.num - 1) % 10 + 1
                    color: parent.es ? Paleta.texto : parent.ws ? Paleta.alfa(Paleta.texto, 0.6) : Paleta.alfa(Paleta.texto, 0.3)
                    font.weight: parent.es ? Font.Bold : Font.Normal }
                Pulsable { anchors.fill: parent; onClicked: Hypr.irEscritorio(parent.num, ventana.monitor) }
            }
        }
        Ico { visible: Sistema.actualizaciones > 0; icono: "change_history"; onPulsado: Irokai.enTerminal(["actualizar"]) }
        WheelHandler { onWheel: (e) => Hypr.irEscritorio(e.angleDelta.y > 0 ? "m-1" : "m+1", ventana.monitor) }
    }

    // ── centre: caffeine and mic (when active), day and time, and the weather
    Row {
        anchors.centerIn: parent; height: parent.height
        Ico { visible: Pantalla.cafeina; icono: "coffee"; onPulsado: Pantalla.cafeina = false }
        Ico { visible: !!ventana.entrada && !!ventana.entrada.audio && ventana.entrada.audio.muted; icono: "mic_off"
            onPulsado: ventana.entrada.audio.muted = false }
        Item {
            width: hora.implicitWidth + 16; height: parent.height
            Letra { id: hora; anchors.centerIn: parent
                text: [Reloj.fechaBarra("dddd"), Reloj.hora()].filter(x => x).join(" ") }
            Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
        }
        Item {
            readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
            visible: hay; width: 27; height: parent.height
            Text { anchors.centerIn: parent; text: parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
                font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.alfa(Paleta.texto, 0.85) }
            Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("clima") }
        }
    }

    // ── right: collapsible tray and system icons
    Row {
        anchors.right: parent.right; anchors.rightMargin: 6; height: parent.height
        Ico { visible: SystemTray.items.values.length > 0; icono: ventana.bandejaAbierta ? "chevron_right" : "chevron_left"
            onPulsado: ventana.bandejaAbierta = !ventana.bandejaAbierta }
        Repeater {
            model: ventana.bandejaAbierta ? SystemTray.items : []
            Item {
                id: icoB
                required property var modelData
                width: 27; height: ventana.alto
                IconImage { anchors.centerIn: parent; source: icoB.modelData.icon; implicitSize: 14 }
                QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                Pulsable { anchors.fill: parent
                    onClicked: (m) => { const it = icoB.modelData
                        if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                        else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
            }
        }
        Ico { visible: Bluetooth.disponible; apagado: !Bluetooth.encendido
            icono: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
            onPulsado: (b) => { if (b === Qt.RightButton) Bluetooth.alternar(); else Paneles.abrir("rapidos", "bluetooth") } }
        Ico {
            icono: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : ventana.salida.audio.volume > 0.5 ? "volume_up" : ventana.salida.audio.volume > 0 ? "volume_down" : "volume_mute"
            onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.abrir("rapidos", "sonido") }
            WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
        }
        Ico { icono: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? "wifi" : "wifi_off"; apagado: Red.tipo === "ninguna"
            onPulsado: Paneles.abrir("rapidos", "wifi") }
        Ico {
            readonly property var b: UPower.displayDevice
            visible: !!b && b.isLaptopBattery
            icono: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar")
            onPulsado: Paneles.alternar("rapidos")
        }
        Ico { icono: "power_settings_new"; onPulsado: Paneles.alternar("sesion") }
    }
}
