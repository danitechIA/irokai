import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../compositor"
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
    contentItem.opacity: Mudanza.asomo
    visible: Ajustes.a.dockVisible
    readonly property string lado: Ajustes.a.dockPosicion          // abajo | izquierda | derecha
    readonly property bool vert: lado !== "abajo"
    // "Attached dock" ("Muesca"): at the bottom, joined to the edge or the frame, in the frame colour with two outward curves
    readonly property bool pegado: Ajustes.a.dockPegado && lado === "abajo" && Ajustes.a.dockFondo
    // how it's drawn: one glass (cristal), a tile per app (losetas) or a low shelf the icons stand on (estante)
    // (upright there is nothing to stand on: half a shelf cut the icons down the middle, so there it's the whole glass)
    readonly property string cara: pegado || !Ajustes.a.dockFondo ? "" : vert && Ajustes.a.dockCara === "estante" ? "cristal" : Ajustes.a.dockCara
    readonly property color relleno: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? Ajustes.a.dockOpacidad : Math.max(0.92, Ajustes.a.dockOpacidad))
    readonly property int g: pegado && Ajustes.a.marcoPantalla ? Ajustes.a.marcoGrosor : 0
    readonly property color tono: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && Ajustes.a.cristal ? Math.min(0.5, Ajustes.a.barraOpacidad) : Ajustes.a.barraOpacidad)
    readonly property var monitor: Escena.monitorFor(modelData)
    readonly property bool hayVentanas: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    readonly property bool mostrar: !Ajustes.a.dockAutoOcultar || !hayVentanas || zona.containsMouse || menu.visible
    // the enlarged icon, the margins and, at the bottom, the name above it (its top was cut off)
    readonly property int grueso: Math.round(Ajustes.a.dockTam * Ajustes.a.dockLupa) + Ajustes.a.dockMargen + g + 22 + Math.max(18, Math.round(Estilo.textoPeq * 1.6) + 10)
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
            property bool asentado: false
            // while an icon grows, the row itself is the animation: easing the background on top left it behind, with the last button outside
            Timer { id: naciendo; interval: Estilo.normal + 60 }
            Timer { interval: 2500; running: true; onTriggered: caja.asentado = true }
            readonly property int m: ventana.pegado ? 0 : Ajustes.a.dockMargen
            // with many apps the icons shrink to fit on screen (never below 24 px)
            readonly property int n: S.Dock.ids.length + 2
            readonly property real cabe: ((ventana.vert ? ventana.screen.height : ventana.screen.width) - 2 * m - 80) / Math.max(1, n) - 6
            readonly property int tam: Math.max(24, Math.min(Ajustes.a.dockTam, Math.floor(cabe)))
            // length of the row with nothing enlarged (apps, separator and the "all apps" button)
            readonly property real reposo: S.Dock.ids.length * (tam + fila.spacing) - fila.spacing + (Ajustes.a.dockBotonApps ? tam + 1 + 2 * fila.spacing : 0)
            x: ventana.lado === "abajo" ? (parent.width - width) / 2
             : ventana.lado === "izquierda" ? (ventana.mostrar ? m : -width - 4)
             : (ventana.mostrar ? parent.width - width - m : parent.width + 4)
            y: ventana.lado === "abajo" ? (ventana.mostrar ? parent.height - height - m : parent.height + 4) : (parent.height - height) / 2
            Behavior on x { enabled: ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: ventana.mostrar ? Estilo.curvaEntrada : Estilo.curvaSalida } }
            Behavior on y { enabled: !ventana.vert; NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: ventana.mostrar ? Estilo.curvaEntrada : Estilo.curvaSalida } }
            width: ventana.vert ? tam + 20 : fila.width + 20
            height: ventana.vert ? fila.height + 20 : tam + 20 + ventana.g
            Behavior on width { enabled: !ventana.vert && !naciendo.running; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: ventana.vert && !naciendo.running; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            color: "transparent"
            Rectangle { visible: ventana.pegado; anchors.fill: parent; color: ventana.tono; topLeftRadius: Estilo.radio; topRightRadius: Estilo.radio }
            Item { visible: ventana.pegado; width: parent.width; height: parent.height - ventana.g
                Orejas { lado: "abajo"; r: Math.round(14 * Estilo.radio / 18); color: ventana.tono } }
            Chaflan {
                visible: ventana.cara === "cristal" || ventana.cara === "estante"     // ("Fondo del dock" off: only the icons)
                readonly property real parte: ventana.cara === "estante" ? 0.5 : 1    // the shelf: only the half next to the screen edge
                width: ventana.vert ? parent.width * parte : parent.width; height: ventana.vert ? parent.height : parent.height * parte
                x: ventana.lado === "derecha" ? parent.width - width : 0; y: ventana.lado === "abajo" ? parent.height - height : 0
                corte: parte < 1 ? Math.min(Estilo.radio, Math.round((ventana.vert ? width : height) / 2.5)) : Estilo.radio
                relleno: ventana.relleno; borde: Paleta.velo(0.12); brillo: true
            }
            Grid {
                id: fila
                // icons grow towards the inside of the screen: anchored to the dock edge that touches the screen edge
                x: ventana.lado === "derecha" ? parent.width - width - 10 : 10
                y: ventana.lado === "abajo" ? parent.height - height - 10 - ventana.g : 10
                columns: ventana.vert ? 1 : 1000
                spacing: ventana.cara === "losetas" ? 10 : 6
                horizontalItemAlignment: ventana.lado === "derecha" ? Grid.AlignRight : ventana.lado === "izquierda" ? Grid.AlignLeft : Grid.AlignHCenter
                verticalItemAlignment: ventana.vert ? Grid.AlignVCenter : Grid.AlignBottom
                Repeater {
                    // (a plain list rebuilt every icon when one app came or went; this one only adds or removes that icon)
                    model: ScriptModel { values: S.Dock.ids }
                    Item {
                        id: icono
                        required property string modelData
                        readonly property string idApp: modelData
                        // the live entry (its windows change without rebuilding the icon)
                        readonly property var entrada: S.Dock.porId[idApp] || ({ id: idApp, fijada: false, ventanas: [] })
                        readonly property var app: { const _ = DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(idApp) }   // (again once the app list loads)
                        // from the mouse to where the icon is AT REST, as on macOS. Measured to its enlarged position, growing moved it, which
                        // changed the distance, which changed its size again (an endless loop on every mouse move, and shaking icons)
                        required property int index
                        readonly property real dist: !zona.containsMouse ? 999
                            : Math.abs((ventana.vert ? zona.mouseY - zona.height / 2 : zona.mouseX - zona.width / 2) + caja.reposo / 2 - index * (caja.tam + fila.spacing) - caja.tam / 2)
                        readonly property real lupa: Rendimiento.efectos && !ventana.pegado ? 1 + (Ajustes.a.dockLupa - 1) * Math.max(0, 1 - dist / (caja.tam * 2.4)) : 1
                        // a new app makes room for itself (not at startup, when they all arrive together)
                        property real nace: caja.asentado ? 0 : 1
                        Component.onCompleted: { if (caja.asentado) naciendo.restart(); nace = 1 }
                        Behavior on nace { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                        width: caja.tam * lupa * (ventana.vert ? 1 : nace); height: caja.tam * lupa * (ventana.vert ? nace : 1)
                        Behavior on width { NumberAnimation { duration: 90 } }
                        // Bounce on launch (as on macOS, "dockAnim"): while the app starts, until its window appears (~3 s max)
                        property bool abriendo: false
                        readonly property int nVentanas: entrada.ventanas.length
                        onNVentanasChanged: if (nVentanas > 0) abriendo = false
                        function lanzada() { if (Ajustes.a.dockAnim && Rendimiento.efectos && nVentanas === 0) { abriendo = true; corta.restart() } }
                        Timer { id: corta; interval: 3200; onTriggered: icono.abriendo = false }
                        // a window of this app wants you (a call, a question…): two jumps and its mark in red until you look at it
                        readonly property bool llama: !activa && entrada.ventanas.some(v => v.urgent)
                        property bool llamando: false
                        onLlamaChanged: if (llama && Ajustes.a.dockAnim && Rendimiento.efectos) { llamando = true; calla.restart() }
                        Timer { id: calla; interval: 1100; onTriggered: icono.llamando = false }
                        property real salto: 0
                        SequentialAnimation on salto {
                            running: icono.abriendo || icono.llamando; loops: Animation.Infinite
                            onRunningChanged: if (!running) icono.salto = 0
                            NumberAnimation { to: 1; duration: 260; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 260; easing.type: Easing.InQuad }
                            PauseAnimation { duration: 60 }
                        }
                        readonly property bool activa: entrada.ventanas.indexOf(Escena.activeToplevel) >= 0
                        Chaflan {      // its own tile
                            visible: ventana.cara === "losetas"; anchors.fill: parent; anchors.margins: -3; corte: Estilo.radioPeq
                            relleno: ventana.relleno; borde: icono.activa && Ajustes.a.dockPuntos ? Paleta.alfa(Paleta.acento, 0.7) : Paleta.velo(0.12); brillo: true
                        }
                        Rectangle {    // "Fondo" mark: a soft square behind the open ones, tinted on the active one
                            visible: opacity > 0; anchors.fill: parent; anchors.margins: -1; radius: Estilo.radioPeq
                            opacity: Ajustes.a.dockPuntos && Ajustes.a.dockMarca === "fondo" && icono.nVentanas > 0 ? 1 : 0
                            color: icono.activa ? Paleta.alfa(Paleta.acento, 0.32) : icono.llama ? Paleta.alfa(Paleta.error, 0.38) : Paleta.velo(0.12)
                            Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
                            Behavior on color { ColorAnimation { duration: Estilo.normal } }
                        }
                        IconImage {
                            anchors.fill: parent; anchors.margins: ventana.cara === "losetas" ? 5 : 3
                            // rises towards the inside of the screen, from the dock's edge
                            transform: Translate {
                                y: ventana.lado === "abajo" ? -icono.salto * caja.tam * 0.35 : 0
                                x: ventana.lado === "izquierda" ? icono.salto * caja.tam * 0.35 : ventana.lado === "derecha" ? -icono.salto * caja.tam * 0.35 : 0 }
                            source: S.Irokai.icono(icono.app ? icono.app.icon : icono.idApp, "application-x-executable")
                            scale: area.pressed ? 0.85 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                        }
                        // as on macOS: a small dot if the app is open (brighter if it's active), on the edge side
                        // one dot per window (three at most); the active app's first one stretches in the accent colour
                        Grid {
                            id: puntos
                            readonly property bool activa: icono.activa
                            readonly property bool raya: Ajustes.a.dockMarca === "raya"     // one line, long on the active app
                            visible: Ajustes.a.dockPuntos && Ajustes.a.dockMarca !== "fondo" && icono.nVentanas > 0; columns: ventana.vert ? 1 : 3; spacing: 3
                            x: ventana.lado === "abajo" ? (parent.width - width) / 2 : ventana.lado === "izquierda" ? -7 : parent.width + 3
                            y: ventana.lado === "abajo" ? parent.height + 3 : (parent.height - height) / 2
                            Repeater { model: puntos.raya ? 1 : Math.min(3, icono.nVentanas)
                                Rectangle {
                                    required property int index
                                    readonly property bool larga: (puntos.activa || icono.llama) && index === 0
                                    readonly property int largo: puntos.raya ? Math.round(caja.tam * (larga ? 0.6 : 0.3)) : larga ? 12 : 4
                                    width: ventana.vert ? grosor : largo; height: ventana.vert ? largo : grosor; radius: 2
                                    readonly property int grosor: puntos.raya ? 3 : 4
                                    color: icono.llama ? Paleta.error : larga ? Paleta.acento : Paleta.alfa(Paleta.texto, 0.6)
                                    Behavior on width { NumberAnimation { duration: Estilo.rapido } }
                                    Behavior on height { NumberAnimation { duration: Estilo.rapido } }
                                } }
                        }
                        // what it has told you since you last looked at it
                        Rectangle {
                            readonly property int n: S.Dock.avisos[icono.idApp] || 0
                            visible: scale > 0; scale: n > 0 ? 1 : 0; Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                            property string texto; onNChanged: if (n > 0) texto = n > 9 ? "9+" : String(n)     // (keeps the last number while it shrinks away)
                            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: -3
                            height: Math.max(15, Math.round(caja.tam * 0.36)); width: Math.max(height, globo.implicitWidth + 8); radius: height / 2; color: Paleta.acento
                            Component.onCompleted: if (n > 0) texto = n > 9 ? "9+" : String(n)
                            Text { id: globo; anchors.centerIn: parent; text: parent.texto; color: Paleta.sobreAcento; font.family: Estilo.fuente; font.bold: true; font.pixelSize: Math.round(parent.height * 0.62) }
                        }
                        // wheel: through the app's windows (with a single one, it brings it to the front)
                        RuedaPasos { onPaso: (s) => S.Dock.recorrer(icono.entrada, -s) }
                        // name on hover, towards the inside of the screen
                        Rectangle {
                            visible: area.containsMouse && !menu.visible
                            width: nombre.implicitWidth + 20; height: nombre.implicitHeight + 10; color: "transparent"
                            x: ventana.lado === "abajo" ? (parent.width - width) / 2 : ventana.lado === "izquierda" ? parent.width + 14 : -width - 14
                            y: ventana.lado === "abajo" ? -height - 8 : (parent.height - height) / 2
                            Chaflan { anchors.fill: parent; corte: Math.round(8 * Estilo.radioPeq / 12); relleno: Paleta.alfa(Paleta.fondo, 0.92); borde: Paleta.velo(0.12); brillo: true }
                            Texto { id: nombre; anchors.centerIn: parent; text: (icono.app ? icono.app.name : S.Apps.nombre(icono.idApp)); font.pixelSize: Estilo.textoPeq; color: Paleta.texto }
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
                // (as tall as the icons, so the line ends up in the middle: the row lines everything up along the edge)
                Item { visible: Ajustes.a.dockBotonApps; width: ventana.vert ? caja.tam : 1; height: ventana.vert ? 1 : caja.tam
                    Rectangle { anchors.centerIn: parent; width: ventana.vert ? caja.tam - 14 : 1; height: ventana.vert ? 1 : caja.tam - 14; color: Paleta.velo(0.15) } }
                Item {
                    visible: Ajustes.a.dockBotonApps
                    width: caja.tam; height: caja.tam
                    Chaflan { visible: ventana.cara === "losetas"; anchors.fill: parent; anchors.margins: -3; corte: Estilo.radioPeq; relleno: ventana.relleno; borde: Paleta.velo(0.12); brillo: true }
                    Rectangle { anchors.fill: parent; anchors.margins: 4; radius: Estilo.radioPeq; color: todas.containsMouse ? Paleta.velo(0.12) : "transparent" }
                    Icono { anchors.centerIn: parent; text: "󰀻"; tam: Math.round(caja.tam * 0.55); color: Paleta.texto }
                    MouseArea { id: todas; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("lanzador") }
                }
            }
        }
    }

    // Dock context menu (opens towards the inside of the screen)
    PopupWindow {
        id: menu
        property var entrada: null
        readonly property var ficha: entrada ? DesktopEntries.heuristicLookup(entrada.id) : null
        grabFocus: true          // a click anywhere else closes it (it used to stay open until you picked something)
        anchor.window: ventana
        implicitWidth: Math.max(220, Math.min(420, Math.max.apply(null, lista.children.map(b => b.visible && b.texto ? b.implicitWidth : 0)) + 16)); implicitHeight: lista.implicitHeight + 16      // (large text cut "Mover a la izquierda")
        color: "transparent"
        // where the icon is; the position follows the menu's size (set only once on opening, it used the height of the previous
        // menu and with several windows it covered the dock)
        property rect junto
        anchor.rect.x: ventana.lado === "abajo" ? junto.x + (junto.width - implicitWidth) / 2 : ventana.lado === "izquierda" ? junto.x + junto.width + 14 : junto.x - implicitWidth - 14
        anchor.rect.y: ventana.lado === "abajo" ? junto.y - implicitHeight - 12 : junto.y + (junto.height - implicitHeight) / 2
        onImplicitHeightChanged: if (visible) anchor.updateAnchor()
        function abrir(e, item) {
            entrada = e
            const p = item.mapToItem(null, 0, 0)
            junto = Qt.rect(p.x, p.y, item.width, item.height)
            Paneles.abrirMenu(menu)
        }
        readonly property int lugar: entrada ? Ajustes.a.dockFijados.indexOf(entrada.id) : -1
        onVisibleChanged: { focoMenu.soltar(); if (visible) { brote.brotar(); lista.forceActiveFocus() } }
        Brota {
        id: brote; anchors.fill: parent; transformOrigin: ventana.lado === "izquierda" ? Item.Left : ventana.lado === "derecha" ? Item.Right : Item.Bottom
        Tarjeta { anchors.fill: parent }
        Column {
            id: lista; x: 8; y: 8; width: parent.width - 16; spacing: 2; focus: true
            Keys.onEscapePressed: Paneles.cerrarMenu()
            Keys.onPressed: (k) => k.accepted = focoMenu.tecla(k)
            Foco { id: focoMenu; caja: lista; menu: true }
            // its windows (when there's more than one): click = go to it, as on macOS/Windows
            Repeater {
                model: menu.entrada && menu.entrada.ventanas.length > 1 ? menu.entrada.ventanas.slice(0, 8) : []
                Boton { required property var modelData; izquierda: true; width: lista.width; icono: "󰖯"; texto: modelData.title || Idioma.t("Ventana")
                    onPulsado: { S.Hypr.enfocar(modelData.address); menu.visible = false } }
            }
            Rectangle { visible: menu.entrada && menu.entrada.ventanas.length > 1; width: lista.width; height: 1; color: Paleta.borde }
            // what the app itself offers ("Nueva ventana privada", "Redactar"…), from its .desktop file
            Repeater {
                model: {
                    const d = menu.ficha, r = []
                    // ("Nueva ventana" is already below: not repeated)
                    if (d) for (const x of d.actions) if (r.length < 5 && x.name && !/^(nueva ventana|new window)$/i.test(x.name.trim())) r.push(x)
                    return r
                }
                Boton { required property var modelData; izquierda: true; width: lista.width; icono: "󰐊"; texto: modelData.name
                    onPulsado: { S.Apps.lanzar(modelData, menu.ficha); menu.visible = false } }
            }
            // (a program without a .desktop file can't be launched again nor pinned: these two did nothing for it)
            Boton { izquierda: true; width: parent.width; visible: menu.ficha !== null; icono: "󰐕"; texto: menu.entrada && menu.entrada.ventanas.length ? Idioma.t("Nueva ventana") : Idioma.t("Abrir"); onPulsado: { S.Apps.abrir(menu.ficha); menu.visible = false } }
            Boton { izquierda: true; width: parent.width; visible: menu.ficha !== null || (menu.entrada && menu.entrada.fijada); icono: menu.entrada && menu.entrada.fijada ? "󰐄" : "󰐃"; texto: menu.entrada && menu.entrada.fijada ? Idioma.t("Quitar del dock") : Idioma.t("Fijar en el dock")
                onPulsado: { S.Dock.alternarFijada(menu.entrada.id); menu.visible = false } }
            Boton { izquierda: true; width: parent.width; visible: menu.lugar > 0; icono: ventana.vert ? "󰁝" : "󰁍"; texto: ventana.vert ? Idioma.t("Mover arriba") : Idioma.t("Mover a la izquierda"); onPulsado: S.Dock.mover(menu.entrada.id, -1) }
            Boton { izquierda: true; width: parent.width; visible: menu.lugar >= 0 && menu.lugar < Ajustes.a.dockFijados.length - 1; icono: ventana.vert ? "󰁅" : "󰁔"; texto: ventana.vert ? Idioma.t("Mover abajo") : Idioma.t("Mover a la derecha"); onPulsado: S.Dock.mover(menu.entrada.id, 1) }
            Boton { izquierda: true; width: parent.width; visible: menu.entrada && menu.entrada.ventanas.length > 0; icono: "󰅖"; texto: menu.entrada && menu.entrada.ventanas.length > 1 ? Idioma.t("Cerrar todas") : Idioma.t("Cerrar")
                onPulsado: { for (const v of menu.entrada.ventanas) S.Hypr.cerrar(v.address); menu.visible = false } }
        }
        }
    }
}
