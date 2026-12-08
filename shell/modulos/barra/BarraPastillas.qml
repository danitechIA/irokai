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

// Barra «pastillas» (barraCara «pastillas», arriba o abajo): la del perfil «Pastillas». Una franja
// redondeada que flota a 4 px de los bordes, del color del fondo, y encima cada pieza en su propia pastilla de la capa:
// a la izquierda el lanzador, los escritorios (puntos; el activo, una pastilla alargada del primario) y la ventana
// activa; en el centro la música (barras, «título • artista» y anterior/pausa/siguiente), la hora «HH:mm • día» y el
// tiempo; a la derecha la bandeja, CPU y RAM, la campana y la pastilla de estado (red, Bluetooth, volumen) que abre el
// centro de control. Medidas tomadas de mirar otros escritorios (48 px, pastillas con 8 px de relleno); dibujo y código propios.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int hueco: 4
    readonly property int alto: aj.barraAlto
    readonly property int pastilla: alto - 14               // 48 → 34
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int base: Math.floor((Math.max(1, activo) - 1) / 10) * 10
    readonly property string letra: Estilo.fuente
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto + hueco
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto + hueco
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    // la franja: flota a 4 px de los bordes
    Rectangle {
        id: franja
        anchors { fill: parent; leftMargin: ventana.hueco; rightMargin: ventana.hueco; topMargin: ventana.abajo ? 0 : ventana.hueco; bottomMargin: ventana.abajo ? ventana.hueco : 0 }
        radius: Estilo.radio
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.55, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
    }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // una pastilla de la capa con 8 px de relleno; se aclara al pasar
    component Pastilla: Item {
        id: pas
        default property alias dentro: filaP.data
        property int relleno: 8
        property bool clicable: true
        property bool marcada: false
        signal pulsado(int boton)
        implicitWidth: filaP.implicitWidth + relleno * 2
        implicitHeight: ventana.pastilla
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: height / 2
            color: pas.marcada ? Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.25)) : zonaP.containsMouse && pas.clicable ? Paleta.capaAlta : Paleta.capa
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Pulsable { id: zonaP; anchors.fill: parent; enabled: pas.clicable; onClicked: (m) => pas.pulsado(m.button) }
        Row { id: filaP; anchors.centerIn: parent; spacing: 6 }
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
        anchors.fill: franja
        // ── izquierda
        Row {
            id: izq
            anchors.left: parent.left; anchors.leftMargin: 7; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            Pastilla {   // lanzador (el sello de la distribución)
                relleno: 9
                onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "centro" : "lanzador")
                Text { anchors.verticalCenter: parent.verticalCenter; text: "󰣇"; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(18 * Ajustes.a.barraTexto / 13); color: Paleta.texto }   // (el sello de Arch, sin pasar a Material)
            }
            Pastilla {   // escritorios: puntos y el activo alargado
                id: pEsc
                clicable: false; relleno: 10
                Item {
                    id: esc
                    readonly property int n: { let m = 0; for (const w of Hyprland.workspaces.values) if (w.id > ventana.base && w.id <= ventana.base + 10) m = Math.max(m, w.id - ventana.base); return Math.max(3, m, ventana.activo - ventana.base) }
                    readonly property int punto: 12
                    readonly property int largo: 28
                    readonly property int sep: 6
                    width: largo + (n - 1) * (punto + sep); height: punto; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: esc.n
                        Item {
                            required property int index
                            readonly property int num: ventana.base + index + 1
                            readonly property bool es: num === ventana.activo
                            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                            readonly property bool ocupado: !!ws && ws.toplevels.values.length > 0
                            x: index * (esc.punto + esc.sep) + (num > ventana.activo ? esc.largo - esc.punto : 0)
                            width: es ? esc.largo : esc.punto; height: esc.punto
                            Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                            Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                            Rectangle { anchors.fill: parent; radius: height / 2
                                color: parent.es ? Paleta.acento : parent.ocupado ? Paleta.alfa(Paleta.texto, 0.5) : Paleta.alfa(Paleta.texto, 0.22)
                                Behavior on color { ColorAnimation { duration: Estilo.normal } } }
                            Pulsable { anchors.fill: parent; anchors.margins: -3; onClicked: (m) => { if (m.button === Qt.RightButton) Paneles.alternar("vista"); else Hypr.irEscritorio(parent.num) } }
                        }
                    }
                    WheelHandler { onWheel: (e) => Hypr.irEscritorio(Math.max(1, ventana.activo + (e.angleDelta.y > 0 ? -1 : 1))) }
                }
            }
            Pastilla {   // la ventana activa: icono, app • título
                readonly property var v: Hyprland.activeToplevel
                readonly property bool aqui: v && v.workspace && v.workspace.id === ventana.activo
                visible: aqui; clicable: false; relleno: 10
                Ico { text: parent.parent.aqui ? AI.de(AI.claseDe(parent.parent.v)) : ""; tam: 16 }
                Letra {
                    readonly property var v: parent.parent.v
                    readonly property string app: v && v.wayland ? (v.wayland.appId || "") : ""
                    width: Math.min(implicitWidth, 300); elide: Text.ElideRight
                    text: v ? (app ? app.split(".").pop() + " • " : "") + (v.title || "") : ""
                }
            }
        }

        // ── centro
        Row {
            id: centro
            anchors.centerIn: parent; spacing: 4
            Pastilla {   // música
                visible: !!ventana.reproductor
                relleno: 8
                onPulsado: Paneles.alternar("hoy")
                Item {   // las barritas que bailan
                    width: 18; height: 14; anchors.verticalCenter: parent.verticalCenter
                    Row { anchors.centerIn: parent; spacing: 2
                        Repeater { model: 5
                            Rectangle { required property int index
                                readonly property real v: Visualizador.valores.length ? Visualizador.valores[index * 8 + 4] || 0 : 0
                                anchors.verticalCenter: parent.verticalCenter; width: 2; radius: 1; color: Paleta.texto
                                height: ventana.reproductor && ventana.reproductor.isPlaying ? 3 + 11 * v : [5, 9, 12, 8, 4][index]
                                Behavior on height { NumberAnimation { duration: 80 } } } } }
                    Component.onCompleted: Visualizador.usuarios++
                    Component.onDestruction: Visualizador.usuarios--
                }
                Letra { width: Math.min(implicitWidth, 170); elide: Text.ElideRight
                    text: ventana.reproductor ? (ventana.reproductor.trackTitle || "Sin título") + (ventana.reproductor.trackArtist ? " • " + ventana.reproductor.trackArtist : "") : "" }
                Item { width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                    Ico { anchors.centerIn: parent; text: "skip_previous"; tam: 16 }
                    Pulsable { anchors.fill: parent; onClicked: ventana.reproductor.previous() } }
                Item { width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.fill: parent; radius: 12; color: Paleta.acento }
                    Ico { anchors.centerIn: parent; text: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow"; tam: 16; relleno: true; color: Paleta.sobreAcento }
                    Pulsable { anchors.fill: parent; onClicked: ventana.reproductor.togglePlaying() } }
                Item { width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                    Ico { anchors.centerIn: parent; text: "skip_next"; tam: 16 }
                    Pulsable { anchors.fill: parent; onClicked: ventana.reproductor.next() } }
            }
            Pastilla {   // hora • fecha
                relleno: 12
                onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "hoy")
                Letra { text: Reloj.hora() }
                Letra { visible: Ajustes.a.barraFecha !== ""; text: "•"; color: Paleta.suave }
                Letra { visible: Ajustes.a.barraFecha !== ""; text: Reloj.fechaBarra("ddd d") }
            }
            Pastilla {   // tiempo
                readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
                visible: hay; relleno: 10
                onPulsado: Paneles.alternar("hoy")
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(16 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
                Letra { text: parent.parent.hay ? Tiempo.datos.actual.temp + "°C" : "" }
            }
        }

        // ── derecha
        Row {
            id: der
            anchors.right: parent.right; anchors.rightMargin: 7; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            Pastilla {   // bandeja
                visible: SystemTray.items.values.length > 0; clicable: false; relleno: 10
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
            Pastilla {   // portapapeles
                relleno: 9
                onPulsado: Paneles.abrir("lanzador", ":")
                Ico { text: "content_paste"; tam: 16 }
            }
            Pastilla {   // CPU
                relleno: 10
                onPulsado: Paneles.alternar("sistema")
                Ico { text: "memory"; tam: 16 }
                Letra { text: Math.round(Sistema.cpu * 100) + "%" }
            }
            Pastilla {   // RAM
                relleno: 10
                onPulsado: Paneles.alternar("sistema")
                Ico { text: "developer_board"; tam: 16 }
                Letra { text: Math.round(Sistema.ram * 100) + "%" }
            }
            Pastilla {   // avisos: la campana con un punto si hay sin leer
                relleno: 9
                marcada: Paneles.abierto === "notificaciones"
                onPulsado: Paneles.alternar("notificaciones")
                Item { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                    Ico { anchors.centerIn: parent; text: Notificaciones.silencio ? "notifications_off" : "notifications"; tam: 17 }
                    Rectangle { visible: !Notificaciones.silencio && Notificaciones.lista.length > 0; x: 11; y: 1; width: 7; height: 7; radius: 4; color: Paleta.error } }
            }
            Pastilla {   // batería (portátiles)
                readonly property var b: UPower.displayDevice
                visible: b && b.isLaptopBattery; relleno: 10
                onPulsado: Paneles.alternar("rapidos")
                Ico { tam: 16; text: !parent.parent.b ? "" : parent.parent.b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (parent.parent.b.percentage > 0.95 ? "full" : Math.max(0, Math.round(parent.parent.b.percentage * 6)) + "_bar") }
                Letra { text: parent.parent.b ? Math.round(parent.parent.b.percentage * 100) + "%" : "" }
            }
            Pastilla {   // estado: red, Bluetooth y volumen → centro de control
                relleno: 11
                marcada: Paneles.abierto === "rapidos"
                onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.alternar("rapidos") }
                Row { spacing: 8; anchors.verticalCenter: parent.verticalCenter
                    Ico { tam: 16; text: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "signal_wifi_off" }
                    Ico { visible: Bluetooth.disponible; tam: 16; text: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled" }
                    Ico { tam: 16; text: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : ventana.salida.audio.volume > 0.5 ? "volume_up" : ventana.salida.audio.volume > 0 ? "volume_down" : "volume_mute" }
                }
                WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
            }
        }
    }
}
