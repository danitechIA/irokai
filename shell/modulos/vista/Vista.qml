import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Vista general (Super+º): los escritorios de esta pantalla con las ventanas en vivo.
// Clic = ir a esa ventana · arrastrar una ventana a otro escritorio = moverla · flechas + Enter · escribir = buscar (lanzador)
Panel {
    id: panel
    cristalSolo: false     // no es una tarjeta: tapa la pantalla (Panel.qml, «Detrás del panel»)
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
    readonly property var ids: {
        const usados = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === monitor).map(w => w.id)
        const n = Math.max(4, Math.max.apply(null, usados.concat([activo])) + 1)
        const r = []; for (let i = 1; i <= Math.min(10, n); i++) r.push(i); return r
    }
    readonly property var ventanas: Hyprland.toplevels.values.filter(v => v.workspace && v.lastIpcObject && v.lastIpcObject.at && v.monitor === monitor)
    property int sel: -1
    property var arrastrada: null
    onAbriendo: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); sel = ventanas.indexOf(Hyprland.activeToplevel); caja.forceActiveFocus() }
    function enfocar(v) { Paneles.cerrar(); Hypr.enfocar(v.address) }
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
    // tamaño de cada escritorio en miniatura: caben todos en una o dos filas
    readonly property int porFila: ids.length <= 5 ? ids.length : Math.ceil(ids.length / 2)
    readonly property real anchoEsc: Math.max(120, Math.min(420, ((ancho || screen.width) - 120 - (porFila - 1) * 24) / porFila))   // (el ancho del panel = la pantalla; «width» es el de la ventana y fuera de pantalla valía 100)
    readonly property real k: anchoEsc / (screen.width)

    Texto {
        anchors.top: parent.top; anchors.topMargin: 70; anchors.horizontalCenter: parent.horizontalCenter
        text: "Escribe para buscar · ← → elegir ventana · Enter ir · Supr cerrar · arrastra ventanas entre escritorios"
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
                width: panel.anchoEsc; height: panel.anchoEsc * panel.screen.height / panel.screen.width + 26
                Rectangle {
                    id: marco
                    width: parent.width; height: parent.height - 26
                    radius: Estilo.radioPeq; clip: true
                    color: Paleta.fondo
                    border.width: esc.esActivo || soltar.containsDrag ? 2 : 1
                    border.color: soltar.containsDrag ? Paleta.secundario : esc.esActivo ? Paleta.neon : Paleta.borde
                    // el fondo del escritorio
                    Image { anchors.fill: parent; source: Fondo.de(panel.screen.name) ? Irokai.url(Fondo.de(panel.screen.name)) : ""; fillMode: Image.PreserveAspectCrop; cache: false
                        asynchronous: true; sourceSize: Qt.size(480, 270); opacity: 0.55 }
                    MouseArea { anchors.fill: parent; onClicked: { Paneles.cerrar(); Hypr.irEscritorio(esc.modelData) } }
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
                                anchors.fill: parent; radius: 6; color: Paleta.capa
                                border.width: win.elegida ? 2 : 0; border.color: Paleta.neon
                                // una captura al abrir y luego 2 por segundo (panel.refrescar): con «live» copiaba cada fotograma de
                                // cada ventana y la vista general gastaba 33 % de la Intel de media (65 % de pico)
                                ScreencopyView {
                                    id: copia
                                    anchors.fill: parent
                                    // nunca una ventana sin tamaño (recién creada, escondida): pedía un búfer de 0×0 y, sin dmabuf, el
                                    // error de Wayland tumbaba el escritorio entero (auditoría de robustez: 25 ventanas + vista general)
                                    captureSource: panel.abierto && win.o && win.o.size && win.o.size[0] >= 16 && win.o.size[1] >= 16 ? win.modelData.wayland : null
                                    live: false; paintCursor: false
                                    constraintSize: Qt.size(win.width * 2, win.height * 2)
                                    Connections { target: panel; function onRefrescar() { if (copia.captureSource && copia.hasContent) copia.captureFrame() } }   // (la primera sale sola al estar listo; antes: «no recording context is ready»)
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
                                onPressed: panel.arrastrada = win.modelData
                                onReleased: { if (drag.active) { win.Drag.drop(); Hyprland.refreshToplevels() } else panel.enfocar(win.modelData) }
                            }
                        }
                    }
                }
                Texto {
                    anchors.top: marco.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
                    text: "Escritorio " + esc.modelData + (panel.ventanas.filter(v => v.workspace.id === esc.modelData).length ? "" : " · vacío")
                    color: esc.esActivo ? Paleta.neon : Paleta.suave; font.pixelSize: Estilo.textoPeq; font.bold: esc.esActivo
                }
            }
        }
    }
    Texto {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 60; anchors.horizontalCenter: parent.horizontalCenter
        visible: panel.ventanas[panel.sel] !== undefined
        text: panel.ventanas[panel.sel] ? panel.ventanas[panel.sel].title : ""
        font.pixelSize: 18; font.bold: true; elide: Text.ElideRight; width: Math.min(implicitWidth, panel.width - 200)
    }
}
