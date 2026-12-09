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

// "Taskbar" bar (barraCara "tareas", bottom or top), used by the "Tareas" profile, in the style of the
// Windows 11 taskbar. Full width, 48 px, background colour with a thin inner line. Left: the
// weather (icon, degrees and the city below), which opens the widgets. Centre: the start button (four primary
// squares), search, task view and pinned/open apps, with a small line underneath (long and primary for the
// focused one). Right: the tray, the network · volume · battery group (opens the action centre) and the time with
// the date below (opens notifications). Measurements taken from other desktops; drawing and
// code are our own (nobody's logo).
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool arriba: aj.barraPosicion === "arriba"
    readonly property bool abajo: !arriba          // (panels look at "abajo" so they don't cover the bar)
    readonly property int alto: aj.barraAlto
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property string letra: Estilo.fuente
    anchors { top: arriba; bottom: !arriba; left: true; right: true }
    implicitHeight: alto
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto
    // "Auto-hide" works in this shape too (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    Rectangle {
        anchors.fill: parent
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.6, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
        Rectangle { width: parent.width; height: 1; y: ventana.arriba ? parent.height - 1 : 0; color: Paleta.alfa(Paleta.texto, 0.08) }
    }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // clickable slot: a light box on hover (a bit more when pressed), radius 4
    component Hueco: Item {
        id: h
        default property alias dentro: centroH.data
        property bool marcado: false
        signal pulsado(int boton)
        implicitWidth: 40; implicitHeight: 40
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: 4
            color: zH.pressed ? Paleta.alfa(Paleta.texto, 0.05) : zH.containsMouse || h.marcado ? Paleta.alfa(Paleta.texto, 0.09) : "transparent"
            border.width: h.marcado || zH.containsMouse ? 1 : 0; border.color: Paleta.alfa(Paleta.texto, 0.06)
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Item { id: centroH; anchors.fill: parent; scale: zH.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: 90 } } }
        Pulsable { id: zH; anchors.fill: parent; onClicked: (m) => h.pulsado(m.button) }
    }
    component Ico: IconoM {
        anchors.centerIn: parent
        tam: 20; color: Paleta.texto
    }

    // ── left: weather
    Hueco {
        id: tiempo
        readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
        visible: hay
        x: 6; implicitWidth: filaT.implicitWidth + 16
        marcado: Paneles.abierto === "hoy"
        onPulsado: Paneles.alternar("hoy")
        Row {
            id: filaT
            anchors.centerIn: parent; spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: tiempo.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
                font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(22 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
                Text { font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto; text: tiempo.hay ? Tiempo.datos.actual.temp + "°C" : "" }
                Text { font.family: ventana.letra; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); color: Paleta.suave; text: tiempo.hay ? (Tiempo.datos.ciudad || Tiempo.texto(Tiempo.datos.actual.codigo)) : "" } }
        }
    }

    // ── centre: start, search, task view and apps
    Row {
        anchors.centerIn: parent; spacing: 4
        Hueco {   // start: four primary squares
            marcado: Paneles.abierto === "lanzador"
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "sesion" : "lanzador")
            Grid { anchors.centerIn: parent; columns: 2; spacing: 2
                Repeater { model: 4
                    Rectangle { required property int index; width: 9; height: 9; radius: 1.5
                        color: index === 0 ? Qt.lighter(Paleta.acento, 1.15) : index === 3 ? Qt.darker(Paleta.acento, 1.12) : Paleta.acento } } }
        }
        Hueco { onPulsado: Paneles.alternar("lanzador"); Ico { text: "search" } }
        Hueco { marcado: Paneles.abierto === "vista"; onPulsado: Paneles.alternar("vista"); Ico { text: "filter_none" } }
        Repeater {
            model: Dock.ids
            Hueco {
                id: app
                required property string modelData
                readonly property var entrada: Dock.porId[modelData] || ({ id: modelData, fijada: false, ventanas: [] })
                readonly property var escritorio: { const _ = DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(modelData) }
                readonly property bool enfocada: entrada.ventanas.indexOf(Hyprland.activeToplevel) >= 0
                marcado: enfocada
                onPulsado: (b) => { if (b === Qt.MiddleButton) { if (app.escritorio) Apps.abrir(app.escritorio) } else if (b === Qt.LeftButton) Dock.pulsar(app.entrada) }
                IconImage { anchors.centerIn: parent; implicitSize: 24
                    source: Irokai.icono(app.escritorio ? app.escritorio.icon : app.modelData, "application-x-executable") }
                Rectangle { visible: app.entrada.ventanas.length > 0; anchors.horizontalCenter: parent.horizontalCenter
                    y: ventana.arriba ? 1 : parent.height - 4; height: 3; radius: 1.5
                    width: app.enfocada ? 16 : 6; color: app.enfocada ? Paleta.acento : Paleta.alfa(Paleta.texto, 0.55)
                    Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } } }
            }
        }
    }

    // ── right: tray, network · volume · battery, and the clock
    Row {
        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
        Repeater {
            model: SystemTray.items
            Hueco {
                id: icoB
                required property var modelData
                implicitWidth: 28
                IconImage { anchors.centerIn: parent; source: icoB.modelData.icon; implicitSize: 16 }
                QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.arriba ? Edges.Bottom : Edges.Top }
                onPulsado: (b) => { const it = icoB.modelData
                    if (b === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                    else if (b === Qt.MiddleButton) it.secondaryActivate(); else it.activate() }
            }
        }
        Hueco {   // network, volume and battery: a single slot, as on Windows
            implicitWidth: filaE.implicitWidth + 20
            marcado: Paneles.abierto === "rapidos"
            onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.alternar("rapidos") }
            Row { id: filaE; anchors.centerIn: parent; spacing: 10
                IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 17; color: Paleta.texto
                    text: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "signal_wifi_off" }
                IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 17; color: Paleta.texto
                    text: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : ventana.salida.audio.volume > 0.5 ? "volume_up" : ventana.salida.audio.volume > 0 ? "volume_down" : "volume_mute" }
                IconoM { readonly property var b: UPower.displayDevice; visible: !!b && b.isLaptopBattery; anchors.verticalCenter: parent.verticalCenter; tam: 17; color: Paleta.texto
                    text: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar") }
            }
            WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.02 : -0.02))) } }
        }
        Hueco {   // time and date, on the right
            implicitWidth: colR.implicitWidth + 18
            marcado: Paneles.abierto === "notificaciones"
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "hoy" : "notificaciones")
            Column { id: colR; anchors.centerIn: parent; spacing: 0
                Text { anchors.right: parent.right; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto; text: Reloj.hora() }
                Text { visible: Ajustes.a.barraFecha !== ""; anchors.right: parent.right; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                    text: Reloj.fechaBarra("ddd, dd/MM") } }
            Rectangle { visible: Notificaciones.lista.length > 0 && !Notificaciones.silencio; x: parent.width - 7; y: 7; width: 6; height: 6; radius: 3; color: Paleta.acento }
        }
    }
}
