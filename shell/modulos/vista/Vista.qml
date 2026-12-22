import "Encaje.js" as Encaje
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../compositor"
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Overview (Super+º): this display's workspaces with live windows.
// Click = go to that window · drag a window to another workspace = move it, or onto another display's card at the
// bottom = send it there · arrows + Enter · type = search (launcher)
Panel {
    id: panel
    conFoco: false
    cristalSolo: false     // not a card: it covers the screen (Panel.qml, "Behind the panel")
    nombre: "vista"
    signal refrescar()
    Timer { interval: 500; repeat: true; running: panel.abierto; onTriggered: panel.refrescar() }
    desde: "centro"; oscurecer: 0.85; margen: 0
    ancho: screen.width; alto: screen.height
    readonly property var monitor: Escena.monitorFor(screen)
    readonly property int monX: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.x : 0
    readonly property int monY: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.y : 0
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int base: Hypr.base(monitor)   // this display's workspaces are base+1…base+10
    readonly property var ids: {
        const usados = Escena.workspaces.values.filter(w => w.id > base && w.id <= base + 10 && w.monitor === monitor).map(w => w.id - base)
        const u = Math.max.apply(null, usados.concat([activo - base])), n = Escena.exactos ? u : Math.max(4, u + 1)
        const r = []; for (let i = 1; i <= Math.min(10, n); i++) r.push(base + i); return r
    }
    // the other displays, left to right: drop targets to send a window over
    readonly property var otras: !Escena.mueve ? [] : Escena.monitors.values.filter(m => m !== monitor).sort((a, b) => (a.lastIpcObject ? a.lastIpcObject.x : 0) - (b.lastIpcObject ? b.lastIpcObject.x : 0))
    readonly property var ventanas: Escena.toplevels.values.filter(v => v.workspace && v.lastIpcObject && v.lastIpcObject.at && v.monitor === monitor && ids.indexOf(v.workspace.id) >= 0)
        // left to right as you see them, workspace by workspace (it was the order they were opened in, and also went through hidden windows)
        .sort((a, b) => a.workspace.id - b.workspace.id || a.lastIpcObject.at[0] - b.lastIpcObject.at[0] || a.lastIpcObject.at[1] - b.lastIpcObject.at[1])
    // the first window of the nearest workspace that has any, "salto" workspaces up or down
    function subirBajar(dir) {
        const v = ventanas[sel]; let w = (v ? v.workspace.id : activo) + dir * (ids.length > porFila ? porFila : 1)
        for (; ids.indexOf(w) >= 0; w += dir) { const i = ventanas.findIndex(x => x.workspace.id === w); if (i >= 0) { sel = i; return } }
    }
    property int sel: -1
    // the choice follows its window: by position, one opening or closing moved it to another, and Delete closed the wrong one
    property var marcada: null
    onSelChanged: marcada = ventanas[sel] || null
    onVentanasChanged: {
        if (sel < 0) return
        const i = ventanas.indexOf(marcada)
        if (i >= 0) sel = i; else { sel = Math.min(sel, ventanas.length - 1); marcada = ventanas[sel] || null }
    }
    property var arrastrada: null
    onAbriendo: { Escena.refrescar(); sel = ventanas.indexOf(Escena.activeToplevel); caja.forceActiveFocus() }
    function enfocar(v) { Paneles.cerrar(); Hypr.enfocarTrasPanel(v.address) }
    caja.Keys.onPressed: (k) => {
        const n = ventanas.length
        if (k.key === Qt.Key_Right || k.key === Qt.Key_Tab) sel = n ? (sel + 1) % n : -1
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Backtab) sel = n ? (sel <= 0 ? n - 1 : sel - 1) : -1
        else if (k.key === Qt.Key_Down || k.key === Qt.Key_Up) subirBajar(k.key === Qt.Key_Down ? 1 : -1)
        else if ((k.key === Qt.Key_Return || k.key === Qt.Key_Space) && ventanas[sel]) enfocar(ventanas[sel])
        else if (k.key === Qt.Key_Delete && ventanas[sel]) Hypr.cerrar(ventanas[sel].address)
        else if (/^[^\s\x00-\x1f\x7f]/.test(k.text)) Paneles.abrir("lanzador", k.text)
        else return
        k.accepted = true
    }
    // size of each workspace thumbnail: the arrangement that makes them largest (Encaje.js), clear of the texts above and below
    readonly property int hueco: otras.length ? 190 : 110       // below: the window's title and, with more displays, their boxes
    readonly property int pie: Math.round(26 * Math.max(1, Estilo.escala))
    readonly property var encajeEsc: Encaje.mejor(ids.length, (ancho || screen.width) - 120, (alto || screen.height) - 110 - hueco, screen.width / screen.height, 24, pie, screen.width * 0.36)
    readonly property int porFila: encajeEsc.cols
    readonly property real anchoEsc: encajeEsc.ancho   // (the panel's width = the screen; "width" is the window's and was 100 off screen)
    readonly property real k: anchoEsc / (screen.width)

    Texto {
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter
        text: Idioma.t("Escribe para buscar · ← → elegir ventana · Enter ir · Supr o clic central cerrar") + (Escena.mueve ? Idioma.t(" · arrastra ventanas entre escritorios") : "") + (panel.otras.length ? Idioma.t(" o a otra pantalla") : "")
        color: Paleta.suave; font.pixelSize: Estilo.textoPeq
    }
    Flow {
        id: rejilla
        anchors.centerIn: parent; anchors.verticalCenterOffset: (110 - panel.hueco) / 2
        width: panel.porFila * panel.anchoEsc + (panel.porFila - 1) * 24
        spacing: 24
        Repeater {
            model: ScriptModel { values: panel.ids }
            Item {
                id: esc
                required property int modelData
                readonly property bool esActivo: modelData === panel.activo
                property bool arrastrando: false   // a window of this workspace is being dragged: drawn above the rest and not clipped
                z: arrastrando ? 10 : 0
                width: panel.anchoEsc; height: panel.anchoEsc * panel.screen.height / panel.screen.width + panel.pie
                Rectangle {
                    id: marco
                    width: parent.width; height: parent.height - panel.pie
                    radius: Estilo.radioPeq; clip: !esc.arrastrando
                    color: Paleta.fondo
                    // the desktop wallpaper
                    Image { anchors.fill: parent; source: Fondo.de(panel.screen.name) ? Irokai.url(Fondo.de(panel.screen.name)) : ""; fillMode: Image.PreserveAspectCrop; cache: false
                        asynchronous: true; sourceSize: Qt.size(panel.anchoEsc, Math.round(panel.anchoEsc * panel.screen.height / panel.screen.width)); opacity: 0.55 }
                    // the edge goes over the windows: a maximised one covered it and left bits of colour sticking out
                    Rectangle { anchors.fill: parent; z: 6; radius: parent.radius; color: "transparent"
                        border.width: esc.esActivo || soltar.containsDrag ? 2 : 1
                        border.color: soltar.containsDrag ? Paleta.secundario : esc.esActivo ? Paleta.neon : Paleta.borde }
                    MouseArea { anchors.fill: parent; onClicked: { Paneles.cerrar(); Hypr.irEscritorio(esc.modelData, panel.monitor) } }
                    DropArea {
                        id: soltar; anchors.fill: parent
                        onDropped: if (panel.arrastrada) Hypr.moverSinSeguir(esc.modelData, panel.arrastrada.address)
                    }
                    Repeater {
                        // (a plain list threw away every thumbnail, and captured them all again, whenever any window moved or changed)
                        model: ScriptModel { values: panel.ventanas.filter(v => v.workspace.id === esc.modelData) }
                        Item {
                            id: win
                            required property var modelData
                            readonly property var o: modelData.lastIpcObject
                            readonly property var ficha: DesktopEntries.heuristicLookup(o.class)
                            readonly property bool elegida: panel.ventanas.indexOf(modelData) === panel.sel
                            x: (o.at[0] - panel.monX) * panel.k
                            y: (o.at[1] - panel.monY) * panel.k
                            width: Math.max(30, o.size[0] * panel.k); height: Math.max(20, o.size[1] * panel.k)
                            z: elegida || arrastre.drag.active ? 5 : 1
                            Drag.active: arrastre.drag.active; Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
                            ClippingRectangle {
                                anchors.fill: parent; radius: marco.radius; color: Paleta.capa       // (the frame's own corner: with another radius it showed double)
                                border.width: win.elegida ? 2 : 1; border.color: win.elegida ? Paleta.neon : Paleta.velo(0.18)
                                // one capture on open, then 2 per second (panel.refrescar): with "live" it copied every frame of
                                // every window and the overview used 33 % of the Intel GPU on average (65 % peak)
                                CopiaPantalla {
                                    id: copia
                                    anchors.fill: parent
                                    // never a window without a size (just created, hidden): it requested a 0×0 buffer and, without dmabuf, the
                                    // Wayland error brought the whole desktop down
                                    captureSource: Escena.miniaturas && panel.abierto && win.o && win.o.size && win.o.size[0] >= 16 && win.o.size[1] >= 16 ? win.modelData.wayland : null
                                    live: false; paintCursor: false
                                    constraintSize: Qt.size(win.width * 2, win.height * 2)
                                    Connections { target: panel; function onRefrescar() { if (copia.captureSource && copia.hasContent) copia.captureFrame() } }   // (the first one comes by itself when ready; calling it earlier gave "no recording context is ready")
                                }
                                Column {
                                    anchors.centerIn: parent; spacing: 4
                                    IconImage {
                                        anchors.horizontalCenter: parent.horizontalCenter; implicitSize: Math.min(40, win.height * 0.5)
                                        source: Irokai.icono(win.ficha ? win.ficha.icon : win.o.class, "application-x-executable")
                                        opacity: 0.9
                                    }
                                    // no live picture (sway, niri…): its name, or it's a blank block
                                    Texto { visible: !copia.hasContent && win.height > 90 && win.width > 70; anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.min(implicitWidth, win.width - 16); elide: Text.ElideRight; text: win.ficha ? win.ficha.name : Apps.nombre(win.o.class); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                                }
                            }
                            MouseArea {
                                id: arrastre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                drag.target: Escena.mueve ? win : null       // (labwc and others have no way to move a window from here)
                                onPositionChanged: (m) => { if (panel.ratonSeMovio(arrastre, m)) panel.sel = panel.ventanas.indexOf(win.modelData) }
                                drag.onActiveChanged: esc.arrastrando = drag.active
                                onPressed: (m) => { if (m.button === Qt.LeftButton) panel.arrastrada = win.modelData }
                                onReleased: (m) => {
                                    if (m.button === Qt.MiddleButton) { if (containsMouse) Hypr.cerrar(win.modelData.address); return }      // like a browser tab
                                    if (drag.active) {
                                        win.Drag.drop(); Escena.refrescar()
                                        // dropped nowhere (or the move failed): back to its place in the thumbnail
                                        win.x = Qt.binding(() => (win.o.at[0] - panel.monX) * panel.k)
                                        win.y = Qt.binding(() => (win.o.at[1] - panel.monY) * panel.k)
                                    } else panel.enfocar(win.modelData)
                                    panel.arrastrada = null
                                }
                            }
                        }
                    }
                }
                Texto {
                    anchors.top: marco.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
                    text: Idioma.t("Escritorio ") + (esc.modelData - panel.base) + (panel.ventanas.filter(v => v.workspace.id === esc.modelData).length ? "" : Idioma.t(" · vacío"))
                    color: esc.esActivo ? Paleta.neon : Paleta.suave; font.pixelSize: Estilo.textoPeq; font.bold: esc.esActivo
                }
            }
        }
    }
    Row {   // other displays: drop a window here to send it to that screen (it lands on the workspace showing there)
        anchors.bottom: parent.bottom; anchors.bottomMargin: 110; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 16; visible: panel.otras.length > 0
        Repeater {
            model: panel.otras
            Rectangle {
                id: otra
                required property var modelData
                readonly property var o: modelData.lastIpcObject || {}
                // which way it is from here (the bigger offset wins) and a readable name: "Portátil" or the screen's model
                readonly property string flecha: {
                    const dx = (o.x || 0) - panel.monX, dy = (o.y || 0) - panel.monY
                    return Math.abs(dx) >= Math.abs(dy) ? (dx < 0 ? "←" : "→") : (dy < 0 ? "↑" : "↓")
                }
                readonly property string nombre: /^(eDP|LVDS|DSI)/.test(modelData.name) ? Idioma.t("Portátil") : (o.model && !/^(0x|unknown)/i.test(o.model) ? (o.make && o.make.length <= 10 && !/^unknown/i.test(o.make) ? o.make + " " : "") + o.model : modelData.name)
                width: Math.max(220, rotuloOtra.implicitWidth + 32); height: Math.max(64, rotuloOtra.implicitHeight + 20); radius: Estilo.radio
                color: dentro.containsDrag ? Paleta.alfa(Paleta.secundario, 0.25) : Paleta.alfa(Paleta.capa, 0.85)
                border.width: dentro.containsDrag ? 2 : 1; border.color: dentro.containsDrag ? Paleta.secundario : Paleta.borde
                Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                Texto {
                    id: rotuloOtra; anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter
                    text: otra.flecha + "  " + otra.nombre
                        + "\n" + (panel.arrastrada ? Idioma.t("Suelta aquí para enviarla") : Idioma.t("Arrastra una ventana aquí"))
                    color: dentro.containsDrag ? Paleta.texto : Paleta.suave; font.pixelSize: Estilo.textoPeq
                }
                DropArea {
                    id: dentro; anchors.fill: parent
                    onDropped: if (panel.arrastrada) Hypr.aPantalla(otra.modelData.name, panel.arrastrada.address)
                }
            }
        }
    }
    Texto {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 60; anchors.horizontalCenter: parent.horizontalCenter
        visible: panel.ventanas[panel.sel] !== undefined
        text: panel.ventanas[panel.sel] ? panel.ventanas[panel.sel].title : ""
        font.pixelSize: Math.round(18 * Estilo.escala); font.bold: true; elide: Text.ElideRight; width: Math.min(implicitWidth, panel.width - 200)
    }
}
