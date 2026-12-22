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

// "Taskbar" bar (barraCara "tareas", bottom or top), used by the "Tareas" profile, in the style of the
// Windows 11 taskbar. Full width, 48 px, background colour with a thin inner line. Left: the
// weather (icon, degrees and the city below), which opens the widgets. Centre: the start button (four primary
// squares), search, task view and pinned/open apps, with a small line underneath (long and primary for the
// focused one). Right: the tray, the network · volume · battery group (opens the action centre) and the time with
// the date below (opens notifications). Measurements taken from other desktops; drawing and
// code are our own (nobody's logo).
BarraBase {
    id: ventana
    readonly property bool arriba: aj.barraPosicion === "arriba"
    readonly property bool abajo: !arriba          // (panels look at "abajo" so they don't cover the bar)
    readonly property int alto: aj.barraAlto
    readonly property bool dosLineas: alto >= Math.round(38 * Ajustes.a.barraTexto / 13)      // (a thin bar cut the city and the date in half)
    readonly property string letra: Estilo.fuente
    anchors { top: arriba; bottom: !arriba; left: true; right: true }
    implicitHeight: alto
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : alto

    Rectangle {
        anchors.fill: parent
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.6, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion))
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
        implicitWidth: 40; implicitHeight: Math.min(40, ventana.alto)      // (taller than a thin bar, the line of the open ones fell outside)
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
                Text { font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto; text: tiempo.hay ? Tiempo.grados(Tiempo.datos.actual.temp, true) : "" }
                Text { visible: ventana.dosLineas; font.family: ventana.letra; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); color: Paleta.suave; text: tiempo.hay ? (Tiempo.datos.ciudad || Tiempo.texto(Tiempo.datos.actual.codigo)) : "" } }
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
            model: ScriptModel { values: Dock.ids }
            Hueco {
                id: app
                required property string modelData
                readonly property var entrada: Dock.porId[modelData] || ({ id: modelData, fijada: false, ventanas: [] })
                readonly property var escritorio: { const _ = DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(modelData) }
                readonly property bool enfocada: entrada.ventanas.indexOf(Escena.activeToplevel) >= 0
                readonly property bool llama: !enfocada && entrada.ventanas.some(v => v.urgent)      // orange on Windows, red here: it wants you
                marcado: enfocada
                onPulsado: (b) => { if (b === Qt.MiddleButton) { if (app.escritorio) Apps.abrir(app.escritorio) } else if (b === Qt.LeftButton) Dock.pulsar(app.entrada) }
                IconImage { anchors.centerIn: parent; implicitSize: 24
                    source: Irokai.icono(app.escritorio ? app.escritorio.icon : app.modelData, "application-x-executable") }
                Rectangle { visible: app.entrada.ventanas.length > 0; anchors.horizontalCenter: parent.horizontalCenter
                    y: ventana.arriba ? 1 : parent.height - 4; height: 3; radius: 1.5
                    width: app.enfocada || app.llama ? 16 : 6; color: app.enfocada ? Paleta.acento : app.llama ? Paleta.error : Paleta.alfa(Paleta.texto, 0.55)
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
                    text: Signos.red }
                IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 17; color: Paleta.texto
                    text: Signos.volumen(ventana.salida) }
                IconoM { readonly property var b: UPower.displayDevice; visible: !!b && b.isLaptopBattery; anchors.verticalCenter: parent.verticalCenter; tam: 17; color: Signos.bateriaBaja ? Paleta.error : Paleta.texto
                    text: Signos.bateria }
            }
            RuedaPasos { onPaso: (s) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (s > 0 ? 0.02 : -0.02))) } }
        }
        Hueco {   // time and date, on the right
            implicitWidth: colR.implicitWidth + 18
            marcado: Paneles.abierto === "notificaciones"
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "hoy" : "notificaciones")
            Grid { id: colR; anchors.centerIn: parent; columns: ventana.dosLineas ? 1 : 2; columnSpacing: 8; horizontalItemAlignment: Grid.AlignLeft; layoutDirection: Qt.RightToLeft      // (mirrored: this is the right)
                Text { font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto; text: Reloj.hora() }
                Text { visible: Reloj.conFecha; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                    text: Reloj.fechaBarra("ddd, dd/MM"); font.features: ({ "tnum": 1 }) } }
            Rectangle { visible: Notificaciones.lista.length > 0 && !Notificaciones.silencio; x: parent.width - 7; y: 7; width: 6; height: 6; radius: 3; color: Paleta.acento }
        }
    }
}
