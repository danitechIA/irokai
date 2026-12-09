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

// "Bubbles" bar (barraCara "burbujas", top or bottom), used by the "Burbujas" profile. No strip:
// each group is a free-floating bubble in the background colour, with its pieces inside in primary-tinted
// pills. Left: the seal (opens "Hoy"), music (round artwork, artist and title on two lines, pause in a primary
// pill, and next) and workspaces (the active one a primary circle). Centre: pinned and open apps. Right: screenshot,
// keyboard and brightness; weather ("12°C" + a primary circle); "day, dd/mm" + the time in a primary pill;
// volume and network in a fully primary bubble; and the side panel button (quick settings).
// Measurements taken from looking at other desktops; drawing and code are our own.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int hueco: 5
    readonly property int alto: aj.barraAlto                 // the bubble
    readonly property int pastilla: alto - 8                 // its content
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int base: Math.floor((Math.max(1, activo) - 1) / 10) * 10
    readonly property string letra: Estilo.fuente
    readonly property color fondoBurbuja: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && aj.cristal ? Math.min(0.6, aj.barraOpacidad) : aj.barraOpacidad)
    readonly property color tenida: Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.16))
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto + hueco
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto + hueco
    // "Auto-hide" works in this shape too (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // the bubble: fully rounded background, 4 px padding
    component Burbuja: Item {
        id: bur
        default property alias dentro: filaB.data
        property int relleno: 4
        property bool llena: false          // all primary
        property bool clicable: false
        signal pulsado(int boton)
        implicitWidth: filaB.implicitWidth + relleno * 2
        implicitHeight: ventana.alto
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: height / 2
            color: bur.llena ? (zonaB.containsMouse && bur.clicable ? Qt.lighter(Paleta.acento, 1.08) : Paleta.acento) : ventana.fondoBurbuja
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Pulsable { id: zonaB; anchors.fill: parent; enabled: bur.clicable; onClicked: (m) => bur.pulsado(m.button) }
        Row { id: filaB; anchors.centerIn: parent; spacing: 4 }
    }
    // inner pill: primary-tinted, or fully primary when "fuerte"
    component Gota: Item {
        id: go
        default property alias dentro: filaG.data
        property int relleno: 10
        property bool fuerte: false
        property bool plana: false          // no background (only the hover highlight)
        property bool clicable: true
        signal pulsado(int boton)
        implicitWidth: Math.max(implicitHeight, filaG.implicitWidth + relleno * 2)
        implicitHeight: ventana.pastilla
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: height / 2
            color: go.fuerte ? (zonaG.containsMouse && go.clicable ? Qt.lighter(Paleta.acento, 1.08) : Paleta.acento)
                 : go.plana ? (zonaG.containsMouse && go.clicable ? Paleta.alfa(Paleta.texto, 0.08) : "transparent")
                 : zonaG.containsMouse && go.clicable ? Qt.tint(ventana.tenida, Paleta.alfa(Paleta.texto, 0.06)) : ventana.tenida
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Pulsable { id: zonaG; anchors.fill: parent; enabled: go.clicable; onClicked: (m) => go.pulsado(m.button) }
        Row { id: filaG; anchors.centerIn: parent; spacing: 6 }
    }
    component Letra: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto
    }
    component Ico: IconoM {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        tam: 17; color: Paleta.texto
    }

    Item {
        anchors { fill: parent; leftMargin: ventana.hueco; rightMargin: ventana.hueco; topMargin: ventana.abajo ? 0 : ventana.hueco; bottomMargin: ventana.abajo ? ventana.hueco : 0 }

        // ── left
        Row {
            id: izq
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: 5
            Burbuja {   // the seal: opens "Hoy" (the left side panel)
                Gota {
                    relleno: 0; implicitWidth: implicitHeight
                    onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "lanzador" : "hoy")
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "󰣇"; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(17 * Ajustes.a.barraTexto / 13); color: Paleta.texto }   // (the Arch seal, not swapped for Material)
                }
            }
            Burbuja {   // music: artwork, artist / title, pause and next
                visible: !!ventana.reproductor
                Gota {
                    relleno: 4; clicable: true
                    onPulsado: Paneles.alternar("musica")
                    Item { width: ventana.pastilla - 6; height: width; anchors.verticalCenter: parent.verticalCenter
                        ClippingRectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capaAlta
                            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 64
                                source: ventana.reproductor ? (ventana.reproductor.trackArtUrl || "") : "" }
                            RotationAnimator on rotation { from: 0; to: 360; duration: 12000; loops: Animation.Infinite
                                running: !!ventana.reproductor && ventana.reproductor.isPlaying && Rendimiento.efectos } } }
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: -2
                        Text { font.family: ventana.letra; font.pixelSize: Math.round(10 * Ajustes.a.barraTexto / 13); color: Paleta.suave; width: Math.min(implicitWidth, 130); elide: Text.ElideRight
                            text: ventana.reproductor ? (ventana.reproductor.trackArtist || "") : "" }
                        Text { font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto; width: Math.min(implicitWidth, 130); elide: Text.ElideRight
                            text: ventana.reproductor ? (ventana.reproductor.trackTitle || "Sin título") : "" } }
                    Item { width: 36; height: ventana.pastilla - 8; anchors.verticalCenter: parent.verticalCenter
                        Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.acento }
                        Ico { anchors.centerIn: parent; text: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow"; tam: 15; relleno: true; color: Paleta.sobreAcento }
                        Pulsable { anchors.fill: parent; onClicked: ventana.reproductor.togglePlaying() } }
                    Item { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                        Ico { anchors.centerIn: parent; text: "skip_next"; tam: 15; relleno: true }
                        Pulsable { anchors.fill: parent; onClicked: ventana.reproductor.next() } }
                }
            }
            Burbuja {   // workspaces: the active one a primary circle with a dot
                Row {
                    id: esc
                    spacing: 2; anchors.verticalCenter: parent.verticalCenter
                    readonly property int n: { let m = 0; for (const w of Hyprland.workspaces.values) if (w.id > ventana.base && w.id <= ventana.base + 10) m = Math.max(m, w.id - ventana.base); return Math.max(1, m, ventana.activo - ventana.base) }
                    Repeater {
                        model: esc.n
                        Item {
                            required property int index
                            readonly property int num: ventana.base + index + 1
                            readonly property bool es: num === ventana.activo
                            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                            readonly property bool ocupado: !!ws && ws.toplevels.values.length > 0
                            width: ventana.pastilla; height: width; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { anchors.centerIn: parent; width: parent.es ? parent.width : parent.ocupado ? 10 : 6; height: width; radius: width / 2
                                color: parent.es ? Paleta.acento : parent.ocupado ? Paleta.alfa(Paleta.texto, 0.6) : Paleta.alfa(Paleta.texto, 0.3)
                                Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Estilo.normal } } }
                            Rectangle { visible: parent.es; anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Paleta.sobreAcento }
                            Pulsable { anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.RightButton) Paneles.alternar("vista"); else Hypr.irEscritorio(parent.num, ventana.monitor) } }
                        }
                    }
                    WheelHandler { onWheel: (e) => Hypr.irEscritorio(Math.max(ventana.base + 1, Math.min(ventana.base + 10, ventana.activo + (e.angleDelta.y > 0 ? -1 : 1))), ventana.monitor) }
                }
            }
        }

        // ── centre: apps (pinned and open)
        Burbuja {
            anchors.centerIn: parent
            visible: Dock.ids.length > 0
            relleno: 6
            Repeater {
                model: Dock.ids
                Item {
                    id: app
                    required property string modelData
                    readonly property var entrada: Dock.porId[modelData] || ({ id: modelData, fijada: false, ventanas: [] })
                    readonly property var escritorio: { const _ = DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(modelData) }
                    readonly property bool enfocada: entrada.ventanas.indexOf(Hyprland.activeToplevel) >= 0
                    width: ventana.pastilla + 2; height: width; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.fill: parent; radius: width / 2
                        color: app.enfocada ? ventana.tenida : zonaA.containsMouse ? Paleta.alfa(Paleta.texto, 0.08) : "transparent" }
                    IconImage { anchors.centerIn: parent; implicitSize: parent.width - 8
                        source: Irokai.icono(app.escritorio ? app.escritorio.icon : app.modelData, "application-x-executable") }
                    Rectangle { visible: app.entrada.ventanas.length > 0; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 3
                        width: app.enfocada ? 10 : 4; height: 3; radius: 2; color: app.enfocada ? Paleta.acento : Paleta.alfa(Paleta.texto, 0.5) }
                    Pulsable { id: zonaA; anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.LeftButton) Dock.pulsar(app.entrada) } }
                }
            }
        }

        // ── right
        Row {
            id: der
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 5
            Burbuja {   // tray
                visible: SystemTray.items.values.length > 0; relleno: 12
                Row { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: SystemTray.items
                        IconImage {
                            id: icoB
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            source: modelData.icon; implicitSize: 16
                            QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                            Pulsable { anchors.fill: parent
                                onClicked: (m) => { const it = icoB.modelData
                                    if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                                    else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                        }
                    }
                }
            }
            Burbuja {   // utilities: screenshot, keyboard and brightness
                Gota {
                    relleno: 8
                    clicable: false
                    Row { spacing: 2; anchors.verticalCenter: parent.verticalCenter
                        Gota { plana: true; relleno: 0; implicitWidth: implicitHeight - 4; onPulsado: Captura.editar()
                            Ico { text: "screenshot_region"; tam: 16 } }
                        Gota { plana: true; relleno: 0; implicitWidth: implicitHeight - 4; onPulsado: Paneles.alternar("atajos")
                            Ico { text: "keyboard"; tam: 16 } }
                        Gota { plana: true; relleno: 0; implicitWidth: implicitHeight - 4; onPulsado: Pantalla.alternarLuz()
                            Ico { text: Pantalla.nocheAhora ? "nightlight" : "light_mode"; tam: 16 }
                            WheelHandler { onWheel: (e) => Pantalla.fijarBrillo(Math.max(0.01, Math.min(1, Pantalla.brillo + (e.angleDelta.y > 0 ? 0.05 : -0.05)))) } }
                    }
                }
            }
            Burbuja {   // weather: "12°C" in primary and the icon in a primary circle
                readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
                visible: hay
                Gota {
                    relleno: 0; onPulsado: Paneles.alternar("hoy")
                    Row { spacing: 6; anchors.verticalCenter: parent.verticalCenter
                        Item { width: 4; height: 1 }
                        Letra { text: Tiempo.hay && Tiempo.datos ? Tiempo.datos.actual.temp + "°C" : ""; color: Paleta.acento }
                        Item { width: ventana.pastilla; height: width; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.acento }
                            Text { anchors.centerIn: parent; text: Tiempo.hay && Tiempo.datos ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
                                font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.sobreAcento } }
                    }
                }
            }
            Burbuja {   // "day, dd/mm" and the time in a primary pill
                Gota {
                    relleno: 0; onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "hoy")
                    Row { spacing: 8; anchors.verticalCenter: parent.verticalCenter
                        Item { width: 4; height: 1 }
                        Letra { visible: Ajustes.a.barraFecha !== ""; text: Reloj.fechaBarra("ddd, dd/MM") }
                        Item { width: horaG.implicitWidth + 20; height: ventana.pastilla; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.acento }
                            Letra { id: horaG; anchors.centerIn: parent; text: Reloj.hora(); font.weight: Font.DemiBold; color: Paleta.sobreAcento } }
                    }
                }
            }
            Burbuja {   // battery (laptops)
                readonly property var b: UPower.displayDevice
                visible: b && b.isLaptopBattery
                Gota {
                    onPulsado: Paneles.alternar("rapidos")
                    Ico { tam: 16; text: { const b = UPower.displayDevice; return !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar") } }
                    Letra { text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) + "%" : "" }
                }
            }
            Burbuja {   // volume and network: a fully primary bubble
                llena: true; clicable: true; relleno: 12
                onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.alternar("rapidos") }
                Row { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                    Ico { tam: 16; color: Paleta.sobreAcento; text: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : ventana.salida.audio.volume > 0.5 ? "volume_up" : "volume_down" }
                    Ico { tam: 16; color: Paleta.sobreAcento; text: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "signal_wifi_off" }
                    Ico { visible: Bluetooth.disponible && Bluetooth.conectado; tam: 16; color: Paleta.sobreAcento; text: "bluetooth_connected" }
                }
                WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
            }
            Burbuja {   // the side panel (quick settings)
                Gota {
                    relleno: 0; implicitWidth: implicitHeight
                    fuerte: Paneles.abierto === "rapidos"
                    onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "rapidos")
                    Ico { text: "right_panel_open"; tam: 17; color: parent.parent.fuerte ? Paleta.sobreAcento : Paleta.texto }
                }
            }
        }
    }
}
