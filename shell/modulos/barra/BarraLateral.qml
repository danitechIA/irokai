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

// Barra vertical (barraPosicion «izquierda» o «derecha»): sello, escritorios en columna y lo que suena arriba; la hora
// apilada (horas sobre minutos) en el centro; bandeja, volumen, batería, avisos y apagar abajo. Pegada al borde con la
// cara «menús»/«fina» o flotante y redondeada con «islas»/«píldoras». Idea de los escritorios con barra lateral («Grupos»,
// «Burbujas»); piezas propias. Mismos paneles que la barra de siempre: Hoy, ajustes rápidos, avisos, música y sesión.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool der: aj.barraPosicion === "derecha"
    readonly property bool abajo: false   // (vertical: los paneles no tienen que dejar hueco abajo; lo miran todas las barras)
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
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: Paneles.registrar("barra", ventana)
    Component.onDestruction: Paneles.quitarRegistro("barra", ventana)

    // fondo: cristal a todo el alto pegado al borde, o una cápsula flotante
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
    Rectangle {   // fina: velo que se desvanece desde el borde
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

        // ── arriba: sello, escritorios, música
        Column {
            id: arriba
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; icono: "󰣇"; tono: Paleta.acento
                onPulsado: (bt) => Paneles.alternar(bt === Qt.RightButton ? "rueda" : "centro") }
            Column {   // escritorios: punto por escritorio, el activo se estira hacia abajo
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                readonly property int ultimo: Hyprland.workspaces.values.reduce((m, w) => w.id > 0 ? Math.max(m, w.id) : m, 1)
                readonly property int activo: ventana.monitor && ventana.monitor.activeWorkspace ? ventana.monitor.activeWorkspace.id : 1
                Repeater {
                    id: esc
                    model: Math.max(ventana.aj.barraEscritoriosMin, Math.min(10, parent.ultimo))
                    Rectangle {
                        required property int index
                        readonly property int num: index + 1
                        readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                        readonly property bool activo: num === parent.activo
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 8; height: activo ? 26 : 8; radius: 4
                        color: activo ? Paleta.acento : ws !== undefined && ws.toplevels.values.length > 0 ? Paleta.alfa(Paleta.texto, 0.7) : Paleta.alfa(Paleta.texto, 0.22)
                        Behavior on height { enabled: Ajustes.a.escritoriosMuelle; SpringAnimation { spring: 3.5; damping: 0.32 } }
                        MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: Hypr.irEscritorio(parent.num) }
                    }
                }
            }
            Boton_ { anchors.horizontalCenter: parent.horizontalCenter; visible: ventana.reproductor !== null
                icono: ventana.reproductor && ventana.reproductor.isPlaying ? "󰏤" : "󰝚"; tono: Paleta.neon
                onPulsado: (bt) => { if (bt === Qt.LeftButton) Paneles.alternar("musica"); else if (ventana.reproductor) ventana.reproductor.togglePlaying() } }
        }

        // ── centro: la hora apilada
        Item {   // (la zona de clic fuera de la columna: dentro de ella, con su tamaño, hacía un bucle de colocación)
            anchors.centerIn: parent; width: hora.implicitWidth + 8; height: hora.implicitHeight
            Column {
                id: hora; anchors.centerIn: parent; spacing: -4
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horas(); font.pixelSize: ventana.aj.barraAlto * 0.55; font.weight: Font.DemiBold }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.minutos(); font.pixelSize: ventana.aj.barraAlto * 0.55; color: Paleta.acento }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
        }

        // ── abajo: bandeja, volumen, batería, avisos, apagar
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
            Item {   // batería (solo si hay)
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
