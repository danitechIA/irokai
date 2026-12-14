import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S

// Dock on any edge (bottom, left or right): magnifies on hover, a dot under open apps,
// right-click options. Auto-hide: hides when a window covers it and comes back when the mouse reaches the edge.
PanelWindow {
    id: ventana
    Component.onCompleted: Paneles.registrar("dock", ventana)     // (for the click tests)
    Component.onDestruction: Paneles.quitarRegistro("dock", ventana)
    required property var modelData
    screen: modelData
    visible: Ajustes.a.dockVisible
    readonly property string lado: Ajustes.a.dockPosicion          // abajo | izquierda | derecha
    readonly property bool vert: lado !== "abajo"
    // "Attached dock" ("Muesca"): at the bottom, joined to the edge or the frame, in the frame colour with two outward curves
    readonly property bool pegado: Ajustes.a.dockPegado && lado === "abajo" && Ajustes.a.dockFondo
    readonly property int g: pegado && Ajustes.a.marcoPantalla ? Ajustes.a.marcoGrosor : 0
    readonly property color tono: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && Ajustes.a.cristal ? Math.min(0.5, Ajustes.a.barraOpacidad) : Ajustes.a.barraOpacidad)
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool hayVentanas: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    readonly property bool mostrar: !Ajustes.a.dockAutoOcultar || !hayVentanas || zona.containsMouse || menu.visible
    readonly property int grueso: Math.round(Ajustes.a.dockTam * Ajustes.a.dockLupa) + Ajustes.a.dockMargen + 40
    anchors { bottom: true; left: lado !== "derecha"; right: lado !== "izquierda"; top: vert }
    implicitHeight: vert ? 0 : grueso
    implicitWidth: vert ? grueso + 170 : 0     // (room for the app name on hover; clicks only go to the dock)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "irokai-dock"
    // Only takes clicks where the dock is (or the edge strip when hidden)
    mask: Region { item: ventana.mostrar ? caja : franja }
    Item {
        id: franja
        x: ventana.lado === "derecha" ? parent.width - width : 0
        y: ventana.vert ? 0 : parent.height - height
        width: ventana.vert ? 4 : parent.width; height: ventana.vert ? parent.height : 4
    }

    MouseArea {
        id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton
        Rectangle {
            id: caja
            readonly property int m: ventana.pegado ? 0 : Ajustes.a.dockMargen
            // with many apps the icons shrink to fit on screen (never below 24 px)
            readonly property int n: S.Dock.ids.length + 2
            readonly property real cabe: ((ventana.vert ? ventana.screen.height : ventana.screen.width) - 2 * m - 80) / Math.max(1, n) - 6
            readonly property int tam: Math.max(24, Math.min(Ajustes.a.dockTam, Math.floor(cabe)))
            x: ventana.lado === "abajo" ? (parent.width - width) / 2
             : ventana.lado === "izquierda" ? (ventana.mostrar ? m : -width - 4)
             : (ventana.mostrar ? parent.width - width - m : parent.width + 4)
            y: ventana.lado === "abajo" ? (ventana.mostrar ? parent.height - height - m : parent.height + 4) : (parent.height - height) / 2
            Behavior on x { enabled: ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: ventana.mostrar ? Estilo.curvaEntrada : Estilo.curvaSalida } }
            Behavior on y { enabled: !ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: ventana.mostrar ? Estilo.curvaEntrada : Estilo.curvaSalida } }
            width: ventana.vert ? tam + 20 : fila.width + 20
            height: ventana.vert ? fila.height + 20 : tam + 20 + ventana.g
            Behavior on width { enabled: !ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            color: "transparent"
            Rectangle { visible: ventana.pegado; anchors.fill: parent; color: ventana.tono; topLeftRadius: 18; topRightRadius: 18 }
            Item { visible: ventana.pegado; width: parent.width; height: parent.height - ventana.g
                Orejas { lado: "abajo"; r: 14; color: ventana.tono } }
            Chaflan { visible: !ventana.pegado && Ajustes.a.dockFondo;   // "Fondo del dock" off: only the icons
            anchors.fill: parent; corte: 18; relleno: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? Ajustes.a.dockOpacidad : Math.max(0.92, Ajustes.a.dockOpacidad)); borde: Paleta.velo(0.12); brillo: true }
            Grid {
                id: fila
                // icons grow towards the inside of the screen: anchored to the dock edge that touches the screen edge
                x: ventana.lado === "derecha" ? parent.width - width - 10 : 10
                y: ventana.lado === "abajo" ? parent.height - height - 10 - ventana.g : 10
                columns: ventana.vert ? 1 : 1000
                spacing: 6
                horizontalItemAlignment: ventana.lado === "derecha" ? Grid.AlignRight : ventana.lado === "izquierda" ? Grid.AlignLeft : Grid.AlignHCenter
                verticalItemAlignment: ventana.vert ? Grid.AlignVCenter : Grid.AlignBottom
                Repeater {
                    model: S.Dock.ids
                    Item {
                        id: icono
                        required property string modelData
                        readonly property string idApp: modelData
                        // the live entry (its windows change without rebuilding the icon)
                        readonly property var entrada: S.Dock.porId[idApp] || ({ id: idApp, fijada: false, ventanas: [] })
                        readonly property var app: { const _ = DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(idApp) }   // (again once the app list loads)
                        readonly property real dist: !zona.containsMouse ? 999 : ventana.vert
                            ? Math.abs(zona.mouseY - (caja.y + fila.y + y + height / 2)) : Math.abs(zona.mouseX - (caja.x + fila.x + x + width / 2))
                        readonly property real lupa: Rendimiento.efectos && !ventana.pegado ? 1 + (Ajustes.a.dockLupa - 1) * Math.max(0, 1 - dist / (caja.tam * 2.4)) : 1
                        width: caja.tam * lupa; height: caja.tam * lupa
                        Behavior on width { NumberAnimation { duration: 90 } }
                        // Bounce on launch (as on macOS, "dockAnim"): while the app starts, until its window appears (~3 s max)
                        property bool abriendo: false
                        readonly property int nVentanas: entrada.ventanas.length
                        onNVentanasChanged: if (nVentanas > 0) abriendo = false
                        function lanzada() { if (Ajustes.a.dockAnim && Rendimiento.efectos && nVentanas === 0) { abriendo = true; corta.restart() } }
                        Timer { id: corta; interval: 3200; onTriggered: icono.abriendo = false }
                        property real salto: 0
                        SequentialAnimation on salto {
                            running: icono.abriendo; loops: Animation.Infinite
                            onRunningChanged: if (!running) icono.salto = 0
                            NumberAnimation { to: 1; duration: 260; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 260; easing.type: Easing.InQuad }
                            PauseAnimation { duration: 60 }
                        }
                        IconImage {
                            anchors.fill: parent; anchors.margins: 3
                            // rises towards the inside of the screen, from the dock's edge
                            transform: Translate {
                                y: ventana.lado === "abajo" ? -icono.salto * caja.tam * 0.35 : 0
                                x: ventana.lado === "izquierda" ? icono.salto * caja.tam * 0.35 : ventana.lado === "derecha" ? -icono.salto * caja.tam * 0.35 : 0 }
                            source: S.Irokai.icono(icono.app ? icono.app.icon : icono.idApp, "application-x-executable")
                            scale: area.pressed ? 0.85 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                        }
                        // as on macOS: a small dot if the app is open (brighter if it's active), on the edge side
                        Rectangle {
                            visible: Ajustes.a.dockPuntos && icono.entrada.ventanas.length > 0; width: 4; height: 4; radius: 2
                            x: ventana.lado === "abajo" ? (parent.width - width) / 2 : ventana.lado === "izquierda" ? -7 : parent.width + 3
                            y: ventana.lado === "abajo" ? parent.height + 3 : (parent.height - height) / 2
                            color: icono.entrada.ventanas.indexOf(Hyprland.activeToplevel) >= 0 ? Paleta.texto : Paleta.alfa(Paleta.texto, 0.6)
                        }
                        // name on hover, towards the inside of the screen
                        Rectangle {
                            visible: area.containsMouse && !menu.visible
                            width: nombre.implicitWidth + 20; height: 24; color: "transparent"
                            x: ventana.lado === "abajo" ? (parent.width - width) / 2 : ventana.lado === "izquierda" ? parent.width + 14 : -width - 14
                            y: ventana.lado === "abajo" ? -height - 8 : (parent.height - height) / 2
                            Chaflan { anchors.fill: parent; corte: 8; relleno: Paleta.alfa(Paleta.fondo, 0.92); borde: Paleta.velo(0.12); brillo: true }
                            Texto { id: nombre; anchors.centerIn: parent; text: (icono.app ? icono.app.name : icono.idApp); font.pixelSize: 12; color: Paleta.texto }
                        }
                        MouseArea {
                            id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) menu.abrir(icono.entrada, icono)
                                else if (m.button === Qt.MiddleButton) { if (icono.app) { icono.lanzada(); S.Apps.abrir(icono.app) } }
                                else { icono.lanzada(); S.Dock.pulsar(icono.entrada) }
                            }
                        }
                    }
                }
                Rectangle { visible: Ajustes.a.dockBotonApps; width: ventana.vert ? caja.tam - 14 : 1; height: ventana.vert ? 1 : caja.tam - 14; color: Paleta.velo(0.15) }
                Item {
                    visible: Ajustes.a.dockBotonApps
                    width: caja.tam; height: caja.tam
                    Rectangle { anchors.fill: parent; anchors.margins: 4; radius: 12; color: todas.containsMouse ? Paleta.velo(0.12) : "transparent" }
                    Icono { anchors.centerIn: parent; text: "󰀻"; tam: 24; color: Paleta.texto }
                    MouseArea { id: todas; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("lanzador") }
                }
            }
        }
    }

    // Dock context menu (opens towards the inside of the screen)
    PopupWindow {
        id: menu
        property var entrada: null
        anchor.window: ventana
        implicitWidth: 220; implicitHeight: lista.implicitHeight + 16
        color: "transparent"
        function abrir(e, item) {
            entrada = e
            const p = item.mapToItem(null, item.width / 2, item.height / 2)
            if (ventana.lado === "abajo") { anchor.rect.x = p.x - implicitWidth / 2; anchor.rect.y = p.y - item.height / 2 - implicitHeight - 12 }
            else if (ventana.lado === "izquierda") { anchor.rect.x = p.x + item.width / 2 + 14; anchor.rect.y = p.y - implicitHeight / 2 }
            else { anchor.rect.x = p.x - item.width / 2 - implicitWidth - 14; anchor.rect.y = p.y - implicitHeight / 2 }
            visible = true
        }
        Tarjeta { anchors.fill: parent }
        Column {
            id: lista; x: 8; y: 8; width: parent.width - 16; spacing: 2
            // its windows (when there's more than one): click = go to it, as on macOS/Windows
            Repeater {
                model: menu.entrada && menu.entrada.ventanas.length > 1 ? menu.entrada.ventanas.slice(0, 8) : []
                Boton { required property var modelData; width: lista.width; icono: "󰖯"; texto: modelData.title || "Ventana"
                    onPulsado: { S.Hypr.enfocar(modelData.address); menu.visible = false } }
            }
            Rectangle { visible: menu.entrada && menu.entrada.ventanas.length > 1; width: lista.width; height: 1; color: Paleta.borde }
            // what the app itself offers ("Nueva ventana privada", "Redactar"…), from its .desktop file
            Repeater {
                model: {
                    const d = menu.entrada ? DesktopEntries.heuristicLookup(menu.entrada.id) : null, r = []
                    // ("Nueva ventana" is already below: not repeated)
                    if (d) for (const x of d.actions) if (r.length < 5 && x.name && !/^(nueva ventana|new window)$/i.test(x.name.trim())) r.push(x)
                    return r
                }
                Boton { required property var modelData; width: lista.width; icono: "󰐊"; texto: modelData.name
                    onPulsado: { modelData.execute(); menu.visible = false } }
            }
            Boton { width: parent.width; icono: "󰐕"; texto: "Nueva ventana"; onPulsado: { const d = DesktopEntries.heuristicLookup(menu.entrada.id); if (d) S.Apps.abrir(d); menu.visible = false } }
            Boton { width: parent.width; icono: menu.entrada && menu.entrada.fijada ? "󰐄" : "󰐃"; texto: menu.entrada && menu.entrada.fijada ? "Quitar del dock" : "Fijar en el dock"
                onPulsado: { S.Dock.alternarFijada(menu.entrada.id); menu.visible = false } }
            Boton { width: parent.width; visible: menu.entrada && menu.entrada.fijada; icono: ventana.vert ? "󰁝" : "󰁍"; texto: ventana.vert ? "Mover arriba" : "Mover a la izquierda"; onPulsado: S.Dock.mover(menu.entrada.id, -1) }
            Boton { width: parent.width; visible: menu.entrada && menu.entrada.fijada; icono: ventana.vert ? "󰁅" : "󰁔"; texto: ventana.vert ? "Mover abajo" : "Mover a la derecha"; onPulsado: S.Dock.mover(menu.entrada.id, 1) }
            Boton { width: parent.width; visible: menu.entrada && menu.entrada.ventanas.length > 0; icono: "󰅖"; texto: menu.entrada && menu.entrada.ventanas.length > 1 ? "Cerrar todas" : "Cerrar"
                onPulsado: { for (const v of menu.entrada.ventanas) S.Hypr.cerrar(v.address); menu.visible = false } }
        }
    }
}
