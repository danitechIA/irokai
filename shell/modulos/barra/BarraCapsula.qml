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

// "Capsule" bar (barraCara "capsula", top or bottom), used by the "Cápsula" profile. A single floating capsule,
// centred (at least 680 px, radius 12), with a 2 px border in a vertical gradient from primary to its complement and the
// fill at 80 %. Left: terminal, workspaces as 26 px circles (active filled; with windows, ringed; empty, dimmed)
// and the clipboard. Centre: launcher, a large primary clock with the date below, and notifications. Right:
// updates, battery, volume, the tray in a tab, and the power button. 18 px icons in round 30 px buttons.
// Measurements taken from looking at another desktop; our own code.
BarraBase {
    id: ventana
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int altoCapsula: aj.barraAlto + 10
    readonly property int margenFuera: 11
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: altoCapsula + 2 * margenFuera
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : implicitHeight
    mask: Region { item: ocultar.escondida ? ocultar.franja : capsula }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // round 30 px button with an 18 px primary icon (filled with primary when active)
    component Boton: Rectangle {
        id: bo
        property string icono: ""
        property string cifra: ""
        property bool activo: false
        property bool alerta: false   // little battery left
        signal pulsado(int boton)
        width: cifra ? filaB.implicitWidth + 18 : 30; height: 30; radius: 15
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: activo ? Paleta.acento : zB.containsMouse ? Paleta.alfa(Paleta.acento, 0.18) : "transparent"
        Behavior on color { ColorAnimation { duration: Estilo.normal } }
        Row {
            id: filaB
            anchors.centerIn: parent; spacing: 5
            IconoM { text: bo.icono; tam: 18; relleno: true; anchors.verticalCenter: parent.verticalCenter
                color: bo.alerta ? Paleta.error : bo.activo ? Paleta.fondo : Paleta.acento }
            Text { visible: bo.cifra !== ""; text: bo.cifra; anchors.verticalCenter: parent.verticalCenter
                font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: bo.alerta ? Paleta.error : Paleta.texto }
        }
        Pulsable { id: zB; anchors.fill: parent; onClicked: (m) => bo.pulsado(m.button) }
    }

    Item {
        id: capsula
        anchors.horizontalCenter: parent.horizontalCenter
        y: ventana.margenFuera
        width: Math.max(680, izq.implicitWidth + centro.implicitWidth + der.implicitWidth + 2 * 18 + 2 * 24)
        height: ventana.altoCapsula
        // the gradient border (primary on top, its complement at the bottom) with the 80 % fill on top
        Rectangle {
            anchors.fill: parent; radius: 12
            gradient: Gradient { GradientStop { position: 0; color: Paleta.acento } GradientStop { position: 1; color: Paleta.sobreAcento } }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: Qt.darker(Paleta.fondo, 1.08); opacity: Fondo.velo(ventana.aj.barraOpacidad, ventana.aj.barraPosicion) }   // (clamping at 80 % made the slider almost useless)

        // ── left
        Row {
            id: izq
            x: 18; height: parent.height; spacing: 6
            Boton { icono: "terminal"; onPulsado: Irokai.ejecutar(["_terminal"]) }
            Repeater {
                model: Hypr.cuantos(ventana.monitor, 5)   // five fixed ones and, if you use more, up to the last one
                Item {
                    id: esc
                    required property int index
                    readonly property int num: Hypr.base(ventana.monitor) + index + 1
                    readonly property bool es: ventana.monitor && ventana.monitor.activeWorkspace && ventana.monitor.activeWorkspace.id === num
                    readonly property bool ocupado: Escena.workspaces.values.some(w => w.id === num && w.toplevels.values.length > 0)
                    readonly property bool llama: ventana.reclama(num)
                    width: 26; height: parent.height
                    Rectangle {
                        anchors.centerIn: parent; width: 26; height: 26; radius: 13
                        opacity: esc.es || esc.llama || esc.ocupado || zE.containsMouse ? 1 : 0.45
                        color: esc.es ? Paleta.acento : esc.llama ? Paleta.alfa(Paleta.error, 0.3) : "transparent"
                        border.color: esc.llama ? Paleta.error : Paleta.acento; border.width: esc.es ? 0 : 1
                        Behavior on color { ColorAnimation { duration: Estilo.normal } }
                        Text { anchors.centerIn: parent; text: (esc.num - 1) % 10 + 1; font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.bold: true
                            color: esc.es ? Paleta.fondo : Paleta.texto }
                    }
                    Pulsable { id: zE; anchors.fill: parent; onClicked: Hypr.irEscritorio(esc.num, ventana.monitor) }
                }
            }
            Boton { icono: "content_paste"; onPulsado: Paneles.abrir("lanzador", ":") }
            RuedaPasos { onPaso: (s) => Hypr.irEscritorio(s > 0 ? "m-1" : "m+1", ventana.monitor) }
        }

        // ── centre: launcher, time and date, notifications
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
                    Text { id: fecha; visible: Reloj.conFecha; anchors.horizontalCenter: parent.horizontalCenter; font.family: Estilo.fuente; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); color: Paleta.acento
                        text: Reloj.fechaBarra("ddd, dd MMM"); font.features: ({ "tnum": 1 }) }
                }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "clima" : "hoy") }
            }
            Boton { icono: Signos.avisos
                onPulsado: (b) => { if (b === Qt.RightButton) { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } else Paneles.alternar("notificaciones") } }
        }

        // ── right
        Row {
            id: der
            anchors.right: parent.right; anchors.rightMargin: 18; height: parent.height; spacing: 6
            Boton { visible: Sistema.actualizaciones > 0; icono: "system_update_alt"; cifra: String(Sistema.actualizaciones)
                onPulsado: Irokai.enTerminal(["actualizar"]) }
            Boton {
                readonly property var b: UPower.displayDevice
                visible: !!b && b.isLaptopBattery
                icono: Signos.bateria; alerta: Signos.bateriaBaja
                cifra: b ? Math.round(b.percentage * 100) + "%" : ""
                onPulsado: Paneles.alternar("rapidos")
            }
            Boton {
                readonly property var a: ventana.salida && ventana.salida.audio
                icono: Signos.volumen(ventana.salida)
                onPulsado: (b) => { if (b === Qt.MiddleButton && a) a.muted = !a.muted; else Paneles.abrir("rapidos", "sonido") }
                RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) }
            }
            Rectangle {   // the tray in a tab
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
