import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Overview (Super+º): this display's workspaces with live windows.
// Click = go to that window · drag a window to another workspace = move it, or onto another display's card at the
// bottom = send it there · arrows + Enter · type = search (launcher)
Panel {
    id: panel
    cristalSolo: false     // not a card: it covers the screen (Panel.qml, "Behind the panel")
    nombre: "vista"
    signal refrescar()
    Timer { interval: 500; repeat: true; running: panel.abierto; onTriggered: panel.refrescar() }
    desde: "centro"; oscurecer: 0.85; margen: 0
    ancho: screen.width; alto: screen.height
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property real escalaMon: monitor ? monitor.scale || 1 : 1
    readonly property int monX: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.x : 0
    readonly property int monY: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.y : 0
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int base: Hypr.base(monitor)   // this display's workspaces are base+1…base+10
    readonly property var ids: {
        const usados = Hyprland.workspaces.values.filter(w => w.id > base && w.id <= base + 10 && w.monitor === monitor).map(w => w.id - base)
        const n = Math.max(4, Math.max.apply(null, usados.concat([activo - base])) + 1)
        const r = []; for (let i = 1; i <= Math.min(10, n); i++) r.push(base + i); return r
    }
    // the other displays, left to right: drop targets to send a window over
    readonly property var otras: Hyprland.monitors.values.filter(m => m !== monitor).sort((a, b) => (a.lastIpcObject ? a.lastIpcObject.x : 0) - (b.lastIpcObject ? b.lastIpcObject.x : 0))
    readonly property var ventanas: Hyprland.toplevels.values.filter(v => v.workspace && v.lastIpcObject && v.lastIpcObject.at && v.monitor === monitor)
    property int sel: -1
    property var arrastrada: null
    onAbriendo: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); sel = ventanas.indexOf(Hyprland.activeToplevel); caja.forceActiveFocus() }
    function enfocar(v) { Paneles.cerrar(); Hypr.enfocarTrasPanel(v.address) }
    caja.Keys.onPressed: (k) => {
        const n = ventanas.length
        if (k.key === Qt.Key_Right || k.key === Qt.Key_Tab) sel = n ? (sel + 1) % n : -1
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Backtab) sel = n ? (sel - 1 + n) % n : -1
        else if ((k.key === Qt.Key_Return || k.key === Qt.Key_Space) && ventanas[sel]) enfocar(ventanas[sel])
        else if (k.key === Qt.Key_Delete && ventanas[sel]) Hypr.cerrar(ventanas[sel].address)
        else if (k.text && /\S/.test(k.text)) Paneles.abrir("lanzador", k.text)
        else return
        k.accepted = true
    }
    // size of each workspace thumbnail: they all fit in one or two rows
    readonly property int porFila: ids.length <= 5 ? ids.length : Math.ceil(ids.length / 2)
    readonly property real anchoEsc: Math.max(120, Math.min(420, ((ancho || screen.width) - 120 - (porFila - 1) * 24) / porFila))   // (the panel's width = the screen; "width" is the window's and was 100 off screen)
    readonly property real k: anchoEsc / (screen.width)

    Texto {
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter
        text: "Escribe para buscar · ← → elegir ventana · Enter ir · Supr cerrar · arrastra ventanas entre escritorios" + (panel.otras.length ? " o a otra pantalla" : "")
        color: Paleta.suave; font.pixelSize: Estilo.textoPeq
    }
    Flow {
        id: rejilla
        anchors.centerIn: parent
        width: panel.porFila * panel.anchoEsc + (panel.porFila - 1) * 24
        spacing: 24
        Repeater {
            model: panel.ids
            Item {
                id: esc
                required property int modelData
                readonly property bool esActivo: modelData === panel.activo
                property bool arrastrando: false   // a window of this workspace is being dragged: drawn above the rest and not clipped
                z: arrastrando ? 10 : 0
                width: panel.anchoEsc; height: panel.anchoEsc * panel.screen.height / panel.screen.width + 26
                Rectangle {
                    id: marco
                    width: parent.width; height: parent.height - 26
                    radius: Estilo.radioPeq; clip: !esc.arrastrando
                    color: Paleta.fondo
                    border.width: esc.esActivo || soltar.containsDrag ? 2 : 1
                    border.color: soltar.containsDrag ? Paleta.secundario : esc.esActivo ? Paleta.neon : Paleta.borde
                    // the desktop wallpaper
                    Image { anchors.fill: parent; source: Fondo.de(panel.screen.name) ? Irokai.url(Fondo.de(panel.screen.name)) : ""; fillMode: Image.PreserveAspectCrop; cache: false
                        asynchronous: true; sourceSize: Qt.size(480, 270); opacity: 0.55 }
                    MouseArea { anchors.fill: parent; onClicked: { Paneles.cerrar(); Hypr.irEscritorio(esc.modelData, panel.monitor) } }
                    DropArea {
                        id: soltar; anchors.fill: parent
                        onDropped: if (panel.arrastrada) Hypr.moverSinSeguir(esc.modelData, panel.arrastrada.address)
                    }
                    Repeater {
                        model: panel.ventanas.filter(v => v.workspace.id === esc.modelData)
                        Item {
                            id: win
                            required property var modelData
                            readonly property var o: modelData.lastIpcObject
                            readonly property bool elegida: panel.ventanas.indexOf(modelData) === panel.sel
                            x: (o.at[0] - panel.monX) * panel.k
                            y: (o.at[1] - panel.monY) * panel.k
                            width: Math.max(30, o.size[0] * panel.k); height: Math.max(20, o.size[1] * panel.k)
                            z: elegida || arrastre.drag.active ? 5 : 1
                            Drag.active: arrastre.drag.active; Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
                            ClippingRectangle {
                                anchors.fill: parent; radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.capa
                                border.width: win.elegida ? 2 : 0; border.color: Paleta.neon
                                // one capture on open, then 2 per second (panel.refrescar): with "live" it copied every frame of
                                // every window and the overview used 33 % of the Intel GPU on average (65 % peak)
                                ScreencopyView {
                                    id: copia
                                    anchors.fill: parent
                                    // never a window without a size (just created, hidden): it requested a 0×0 buffer and, without dmabuf, the
                                    // Wayland error brought the whole desktop down
                                    captureSource: panel.abierto && win.o && win.o.size && win.o.size[0] >= 16 && win.o.size[1] >= 16 ? win.modelData.wayland : null
                                    live: false; paintCursor: false
                                    constraintSize: Qt.size(win.width * 2, win.height * 2)
                                    Connections { target: panel; function onRefrescar() { if (copia.captureSource && copia.hasContent) copia.captureFrame() } }   // (the first one comes by itself when ready; calling it earlier gave "no recording context is ready")
                                }
                                IconImage {
                                    anchors.centerIn: parent; implicitSize: Math.min(40, parent.height * 0.5)
                                    source: Irokai.icono(DesktopEntries.heuristicLookup(win.o.class) ? DesktopEntries.heuristicLookup(win.o.class).icon : win.o.class, "application-x-executable")
                                    opacity: 0.9
                                }
                            }
                            MouseArea {
                                id: arrastre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                drag.target: win
                                onPositionChanged: (m) => { if (panel.ratonSeMovio(arrastre, m)) panel.sel = panel.ventanas.indexOf(win.modelData) }
                                drag.onActiveChanged: esc.arrastrando = drag.active
                                onPressed: panel.arrastrada = win.modelData
                                onReleased: {
                                    if (drag.active) {
                                        win.Drag.drop(); Hyprland.refreshToplevels()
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
                    text: "Escritorio " + (esc.modelData - panel.base) + (panel.ventanas.filter(v => v.workspace.id === esc.modelData).length ? "" : " · vacío")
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
                readonly property string nombre: /^(eDP|LVDS|DSI)/.test(modelData.name) ? "Portátil" : (o.model && !/^0x/.test(o.model) ? (o.make && o.make.length <= 10 ? o.make + " " : "") + o.model : modelData.name)
                width: 220; height: 64; radius: Estilo.radio
                color: dentro.containsDrag ? Paleta.alfa(Paleta.secundario, 0.25) : Paleta.alfa(Paleta.capa, 0.85)
                border.width: dentro.containsDrag ? 2 : 1; border.color: dentro.containsDrag ? Paleta.secundario : Paleta.borde
                Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                Texto {
                    anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter
                    text: otra.flecha + "  " + otra.nombre
                        + "\n" + (panel.arrastrada ? "Suelta aquí para enviarla" : "Arrastra una ventana aquí")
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
