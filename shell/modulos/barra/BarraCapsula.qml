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

// Barra «cápsula» (barraCara «capsula», arriba o abajo): la del perfil «Cápsula». Una sola cápsula flotante
// centrada (680 px como mínimo, radio 12) con un borde de 2 px en degradado vertical del primario a su contrario y el
// fondo al 80 %. A la izquierda la terminal, los escritorios en círculos de 26 px (el activo relleno; los que tienen
// ventanas, con aro; los vacíos, apagados) y el portapapeles; en el centro el lanzador, la hora en grande del primario
// con la fecha pequeña debajo y los avisos; a la derecha actualizaciones, batería, volumen, la bandeja en una ficha
// y el botón de apagar. Iconos de 18 px en botones redondos de 30. Medidas tomadas de mirar otro escritorio: código propio.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int altoCapsula: aj.barraAlto + 10
    readonly property int margenFuera: 11
    readonly property var salida: Pipewire.defaultAudioSink
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: altoCapsula + 2 * margenFuera
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : implicitHeight
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    mask: Region { item: ocultar.escondida ? ocultar.franja : capsula }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // botón redondo de 30 px con un icono de 18 del primario (relleno del primario si está activo)
    component Boton: Rectangle {
        id: bo
        property string icono: ""
        property string cifra: ""
        property bool activo: false
        signal pulsado(int boton)
        width: cifra ? filaB.implicitWidth + 18 : 30; height: 30; radius: 15
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: activo ? Paleta.acento : zB.containsMouse ? Paleta.alfa(Paleta.acento, 0.18) : "transparent"
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
        Row {
            id: filaB
            anchors.centerIn: parent; spacing: 5
            IconoM { text: bo.icono; tam: 18; relleno: true; anchors.verticalCenter: parent.verticalCenter
                color: bo.activo ? Paleta.fondo : Paleta.acento }
            Text { visible: bo.cifra !== ""; text: bo.cifra; anchors.verticalCenter: parent.verticalCenter
                font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Paleta.texto }
        }
        Pulsable { id: zB; anchors.fill: parent; onClicked: (m) => bo.pulsado(m.button) }
    }

    Item {
        id: capsula
        anchors.horizontalCenter: parent.horizontalCenter
        y: ventana.margenFuera
        width: Math.max(680, izq.implicitWidth + centro.implicitWidth + der.implicitWidth + 2 * 18 + 2 * 24)
        height: ventana.altoCapsula
        // el borde en degradado (primario arriba, su contrario abajo) y el relleno al 80 % encima
        Rectangle {
            anchors.fill: parent; radius: 12
            gradient: Gradient { GradientStop { position: 0; color: Paleta.acento } GradientStop { position: 1; color: Paleta.sobreAcento } }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: Qt.darker(Paleta.fondo, 1.08); opacity: ventana.aj.barraOpacidad }   // (antes no bajaba del 80 %: el deslizador casi no hacía nada)

        // ── izquierda
        Row {
            id: izq
            x: 18; height: parent.height; spacing: 6
            Boton { icono: "terminal"; onPulsado: Irokai.ejecutar(["kitty"]) }
            Repeater {
                model: Math.max(5, Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1)   // cinco fijos y, si estás más allá, hasta el tuyo
                Item {
                    id: esc
                    required property int index
                    readonly property int num: index + 1
                    readonly property bool es: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === num
                    readonly property bool ocupado: Hyprland.workspaces.values.some(w => w.id === num && w.toplevels.values.length > 0)
                    width: 26; height: parent.height
                    Rectangle {
                        anchors.centerIn: parent; width: 26; height: 26; radius: 13
                        opacity: esc.es || esc.ocupado || zE.containsMouse ? 1 : 0.45
                        color: esc.es ? Paleta.acento : "transparent"
                        border.color: Paleta.acento; border.width: esc.es ? 0 : 1
                        Behavior on color { ColorAnimation { duration: Estilo.normal } }
                        Text { anchors.centerIn: parent; text: esc.num; font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.bold: true
                            color: esc.es ? Paleta.fondo : Paleta.texto }
                    }
                    Pulsable { id: zE; anchors.fill: parent; onClicked: Hyprland.dispatch("workspace " + esc.num) }
                }
            }
            Boton { icono: "content_paste"; onPulsado: Paneles.abrir("lanzador", ":") }
            WheelHandler { onWheel: (e) => Hyprland.dispatch("workspace " + (e.angleDelta.y > 0 ? "e-1" : "e+1")) }
        }

        // ── centro: lanzador, hora y fecha, avisos
        Row {
            id: centro
            anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; spacing: 14
            Boton { icono: "apps"; activo: Paneles.abierto === "lanzador"; onPulsado: Paneles.alternar("lanzador") }
            Item {
                width: Math.max(hora.implicitWidth, fecha.implicitWidth) + 8; height: parent.height
                Column {
                    anchors.centerIn: parent; spacing: -1
                    Text { id: hora; anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.hora()
                        font.family: Estilo.fuente; font.pixelSize: Math.round(16 * Ajustes.a.barraTexto / 13); font.bold: true; color: Paleta.acento }
                    Text { id: fecha; visible: Ajustes.a.barraFecha !== ""; anchors.horizontalCenter: parent.horizontalCenter; font.family: Estilo.fuente; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); color: Paleta.acento
                        text: Reloj.fechaBarra("ddd, dd MMM", false) }
                }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "clima" : "hoy") }
            }
            Boton { icono: Ajustes.a.noMolestar ? "notifications_paused" : Notificaciones.lista.length ? "notifications_active" : "notifications"
                onPulsado: (b) => { if (b === Qt.RightButton) Ajustes.a.noMolestar = !Ajustes.a.noMolestar; else Paneles.alternar("notificaciones") } }
        }

        // ── derecha
        Row {
            id: der
            anchors.right: parent.right; anchors.rightMargin: 18; height: parent.height; spacing: 6
            Boton { visible: Sistema.actualizaciones > 0; icono: "system_update_alt"; cifra: String(Sistema.actualizaciones)
                onPulsado: Irokai.enTerminal(["actualizar"]) }
            Boton {
                readonly property var b: UPower.displayDevice
                visible: !!b && b.isLaptopBattery
                icono: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar")
                cifra: b ? Math.round(b.percentage * 100) + "%" : ""
                onPulsado: Paneles.alternar("rapidos")
            }
            Boton {
                readonly property var a: ventana.salida && ventana.salida.audio
                icono: !a || a.muted ? "volume_off" : a.volume > 0.5 ? "volume_up" : "volume_down"
                onPulsado: (b) => { if (b === Qt.MiddleButton && a) a.muted = !a.muted; else Paneles.abrir("rapidos", "sonido") }
                WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
            }
            Rectangle {   // la bandeja en una ficha
                visible: SystemTray.items.values.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: filaT.implicitWidth + 12; height: 30; radius: 15; color: Paleta.alfa(Paleta.acento, 0.12)
                Row {
                    id: filaT
                    anchors.centerIn: parent; spacing: 2
                    Repeater {
                        model: SystemTray.items
                        Item {
                            id: icoB
                            required property var modelData
                            width: 24; height: 30
                            IconImage { anchors.centerIn: parent; source: icoB.modelData.icon; implicitSize: 16 }
                            QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                            Pulsable { anchors.fill: parent
                                onClicked: (m) => { const it = icoB.modelData
                                    if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                                    else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                        }
                    }
                }
            }
            Boton { icono: "tune"; onPulsado: Paneles.alternar("centro") }
            Boton { icono: "power_settings_new"; onPulsado: Paneles.alternar("sesion") }
        }
    }
}
