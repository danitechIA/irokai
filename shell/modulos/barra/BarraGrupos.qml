import QtQuick
import QtQuick.Shapes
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

// "Groups" bar (barraCara "grupos", top or bottom), used by the "Grupos" profile. Full width, 40 px, in the
// background colour. Left: launcher button and the active window (small grey class above, title below).
// Centre: three rounded groups (12 px, 4 px of air above and below): resources as rings + the song,
// workspaces 1-10 (occupied ones joined in a ribbon, the active one a primary circle) and time • date with
// utility buttons. Right: the tray and a pill of indicators that opens quick settings.
// Wheel on the left half: brightness; on the right: volume. Measurements taken from other desktops; drawing and code are our own.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int base: Math.floor((Math.max(1, activo) - 1) / 10) * 10
    readonly property int lado: 23            // the screen's corner rounding
    readonly property string letra: Estilo.fuente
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

    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // group: layer background with 4 px of air above and below
    component Grupo: Item {
        default property alias dentro: fila.data
        property int relleno: 5
        property real anchoFijo: -1
        implicitWidth: anchoFijo > 0 ? anchoFijo : fila.implicitWidth + relleno * 2
        height: ventana.alto
        Rectangle { anchors.fill: parent; anchors.topMargin: 4; anchors.bottomMargin: 4; radius: 12; color: Paleta.capa }
        Row { id: fila; x: parent.relleno; anchors.verticalCenter: parent.verticalCenter; spacing: 4 }
    }
    // 20 px progress ring with an icon inside
    component Anillo: Item {
        id: anillo
        property real valor: 0
        property string icono
        property bool aviso: false
        width: 20; height: 20; anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Paleta.alfa(Paleta.secundarioCaja, 1); strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 10; centerY: 10; radiusX: 9; radiusY: 9; startAngle: 0; sweepAngle: 360 } }
            ShapePath { strokeColor: anillo.aviso ? Paleta.error : Paleta.sobreSecundarioCaja; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 10; centerY: 10; radiusX: 9; radiusY: 9; startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, anillo.valor)) } }
        }
        Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: Paleta.secundarioCaja }
        IconoM { anchors.centerIn: parent; text: anillo.icono; tam: 12; grosor: 600; color: Paleta.sobreSecundarioCaja }
    }
    component Recurso: Row {
        property real valor: 0
        property string icono
        property bool aviso: false
        spacing: 2; height: ventana.alto
        Anillo { valor: parent.valor; icono: parent.icono; aviso: parent.aviso }
        Text { anchors.verticalCenter: parent.verticalCenter; width: 22; horizontalAlignment: Text.AlignHCenter
            text: Math.round(parent.valor * 100); font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
    }
    component Util: Item {
        property string icono
        signal pulsado()
        width: 26; height: 26; anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: 13; color: zonaU.containsMouse ? Paleta.capaAlta : "transparent" }
        IconoM { anchors.centerIn: parent; text: parent.icono; tam: 17; color: Paleta.texto }
        Pulsable { id: zonaU; anchors.fill: parent; onClicked: parent.pulsado() }
    }

    // ── left: wheel = brightness; click = launcher
    Item {
        id: izquierda
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: centro.left }
        Pulsable { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: Paneles.alternar("lanzador") }
        WheelHandler { onWheel: (e) => Pantalla.fijarBrillo(Math.max(0.01, Math.min(1, Pantalla.brillo + (e.angleDelta.y > 0 ? 0.05 : -0.05)))) }
        Row {
            x: ventana.lado; anchors.verticalCenter: parent.verticalCenter; spacing: 10
            Item {
                width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 15; color: zonaLogo.containsMouse ? Paleta.capaAlta : "transparent" }
                IconoM { anchors.centerIn: parent; text: "auto_awesome"; tam: 19; relleno: true; color: Paleta.texto }
                Pulsable { id: zonaLogo; anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "centro" : "lanzador") }
            }
            Column {
                readonly property var v: Hyprland.activeToplevel
                readonly property bool aqui: v && v.workspace && v.workspace.id === ventana.activo
                anchors.verticalCenter: parent.verticalCenter; spacing: -4
                width: Math.max(0, izquierda.width - ventana.lado - 60)
                Text { width: parent.width; elide: Text.ElideRight; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                    text: parent.aqui ? (parent.v.wayland ? (parent.v.wayland.appId || "") : (parent.v.lastIpcObject.class || "")) : "Escritorio" }
                Text { width: parent.width; elide: Text.ElideRight; font.family: ventana.letra; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                    text: parent.aqui ? (parent.v.title || "") : "Escritorio " + ventana.activo }
            }
        }
    }

    // ── centre
    Row {
        id: centro
        anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; spacing: 4
        // resources and song
        Grupo {
            anchoFijo: 360
            Recurso { icono: "memory"; valor: Sistema.ram; aviso: Sistema.ram > 0.9 }
            Recurso { icono: "planner_review"; valor: Sistema.cpu; aviso: Sistema.cpu > 0.9 }
            Recurso { icono: "thermostat"; valor: Math.min(1, Sistema.temperatura / 100); aviso: Sistema.temperatura > 85 }
            Item { width: 6; height: 1 }
            Anillo { icono: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "music_note"
                valor: ventana.reproductor && ventana.reproductor.length > 0 ? ventana.reproductor.position / ventana.reproductor.length : 0
                Pulsable { anchors.fill: parent; onClicked: if (ventana.reproductor) ventana.reproductor.togglePlaying() } }
            Text {
                anchors.verticalCenter: parent.verticalCenter; width: 360 - 10 - x - 4; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                text: ventana.reproductor && ventana.reproductor.trackTitle ? ventana.reproductor.trackTitle + (ventana.reproductor.trackArtist ? " • " + ventana.reproductor.trackArtist : "") : "Sin música"
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("musica") }
            }
            Timer { running: ventana.reproductor && ventana.reproductor.isPlaying; repeat: true; interval: 1000; onTriggered: if (ventana.reproductor) ventana.reproductor.positionChanged() }
        }
        // workspaces
        Grupo {
            id: gEsc
            relleno: 4
            Item {
                id: esc
                readonly property int celda: 26
                readonly property var ocupados: { const o = []; for (let i = 0; i < 10; i++) { const w = Hyprland.workspaces.values.find(x => x.id === ventana.base + i + 1); o.push(!!w && w.toplevels.values.length > 0) } return o }
                // (the secondary container barely differs from the layer on many palettes; a primary veil does)
                readonly property color cinta: Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.22))
                width: celda * 10; height: celda; anchors.verticalCenter: parent.verticalCenter
                // the ribbon of occupied workspaces (consecutive ones joined)
                Repeater {
                    model: 10
                    Item {
                        required property int index
                        visible: esc.ocupados[index]
                        x: index * esc.celda; width: esc.celda; height: esc.celda
                        Rectangle { anchors.fill: parent; radius: width / 2; color: esc.cinta }
                        Rectangle { visible: index > 0 && esc.ocupados[index - 1]; width: parent.width / 2; height: parent.height; color: esc.cinta }
                        Rectangle { visible: index < 9 && esc.ocupados[index + 1]; x: parent.width / 2; width: parent.width / 2; height: parent.height; color: esc.cinta }
                    }
                }
                // the active one
                Rectangle {
                    x: (ventana.activo - 1 - ventana.base) * esc.celda + 2; y: 2; width: esc.celda - 4; height: width; radius: width / 2; color: Paleta.acento
                    Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                }
                Repeater {
                    model: 10
                    Item {
                        required property int index
                        readonly property int num: ventana.base + index + 1
                        x: index * esc.celda; width: esc.celda; height: esc.celda
                        Text { anchors.centerIn: parent; text: parent.index + 1; font.family: ventana.letra; font.pixelSize: parent.index >= 9 ? 12 : 13
                            color: parent.num === ventana.activo ? Paleta.sobreAcento : esc.ocupados[index] ? Paleta.sobreSecundarioCaja : Paleta.alfa(Paleta.texto, 0.45)
                            Behavior on color { ColorAnimation { duration: Estilo.normal } } }
                        Pulsable { anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.RightButton) Paneles.alternar("vista"); else Hypr.irEscritorio(parent.num, ventana.monitor) } }
                    }
                }
                WheelHandler { onWheel: (e) => Hypr.irEscritorio(Math.max(ventana.base + 1, Math.min(ventana.base + 10, ventana.activo + (e.angleDelta.y > 0 ? -1 : 1))), ventana.monitor) }
            }
        }
        // time • date, utilities and battery
        Grupo {
            relleno: 10
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Text { anchors.verticalCenter: parent.verticalCenter; text: Reloj.hora(); font.family: ventana.letra; font.pixelSize: Math.round(17 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
                Text { visible: Ajustes.a.barraFecha !== ""; anchors.verticalCenter: parent.verticalCenter; text: "•"; font.family: ventana.letra; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
                Text { visible: Ajustes.a.barraFecha !== ""; anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                    text: Reloj.fechaBarra("dddd, dd/MM") }
                TapHandler { onTapped: Paneles.alternar("rapidos") }     // (anchors.fill doesn't work inside a Row)
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            Item { width: 6; height: 1 }
            Util { icono: "screenshot_region"; onPulsado: Captura.editar() }
            Util { icono: "colorize"; onPulsado: Quickshell.execDetached(["hyprpicker", "-a", "-n"]) }
            Util { icono: Paleta.claro ? "dark_mode" : "light_mode"; onPulsado: Irokai.ejecutar(["tema", "alternar"]) }
            Row {
                readonly property var b: UPower.displayDevice
                visible: b && b.isLaptopBattery; spacing: 2; anchors.verticalCenter: parent.verticalCenter
                IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 16; color: Paleta.texto
                    text: parent.b && parent.b.state === UPowerDeviceState.Charging ? "bolt" : "battery_full" }
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.b ? Math.round(parent.b.percentage * 100) + "%" : ""; font.family: ventana.letra; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
            }
        }
    }

    // ── right: wheel = volume; click = quick settings
    Item {
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; left: centro.right }
        Pulsable { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: Paneles.alternar("rapidos") }
        WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
        Row {
            anchors.right: parent.right; anchors.rightMargin: ventana.lado; anchors.verticalCenter: parent.verticalCenter; spacing: 5
            Row {   // tray
                anchors.verticalCenter: parent.verticalCenter; spacing: 12; rightPadding: 6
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
            // the indicator pill
            Item {
                id: indicadores
                readonly property bool abierto: Paneles.abierto === "rapidos"
                readonly property color tinta: abierto ? Paleta.sobreSecundarioCaja : Paleta.texto
                width: filaInd.width + 20; height: filaInd.height + 10; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: height / 2; color: indicadores.abierto ? Paleta.secundarioCaja : zonaInd.containsMouse ? Paleta.capa : "transparent"
                    Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                Row {
                    id: filaInd; anchors.centerIn: parent; spacing: 15
                    IconoM { visible: !!ventana.salida && ventana.salida.audio.muted; text: "volume_off"; tam: 19; color: indicadores.tinta }
                    IconoM { visible: !!Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio.muted; text: "mic_off"; tam: 19; color: indicadores.tinta }
                    Row { visible: Notificaciones.silencio || Notificaciones.lista.length > 0; spacing: 2
                        IconoM { text: Notificaciones.silencio ? "notifications_paused" : "notifications"; tam: 19; color: indicadores.tinta }
                        Text { visible: !Notificaciones.silencio; anchors.verticalCenter: parent.verticalCenter; text: Notificaciones.lista.length; font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: indicadores.tinta } }
                    IconoM { tam: 19; color: indicadores.tinta
                        text: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "signal_wifi_off" }
                    IconoM { visible: Bluetooth.disponible; tam: 19; color: indicadores.tinta
                        text: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled" }
                }
                Pulsable { id: zonaInd; anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "rapidos") }
            }
        }
    }
}
