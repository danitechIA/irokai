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
import "../../nucleo/AppsIconos.js" as AI

// "Rail" bar (barraCara "riel", with barraPosicion izquierda or derecha), used by the "Riel" profile. A
// column in the frame colour, 40 px usable width plus 10 px margin each side: logo at the top, workspaces in a
// capsule (each open app's icon below its workspace), the active window title written vertically, and at the bottom
// the tray, the stacked clock, the status capsule (volume, network, Bluetooth, battery) and a red power button.
// Measurements and colours (primary, secondary, tertiary, container) taken from other desktops; drawing and code are our own.
BarraBase {
    id: ventana
    readonly property bool der: aj.barraPosicion === "derecha"
    readonly property bool abajo: false   // (vertical: panels don't need to leave room at the bottom; every bar exposes this)
    readonly property int ancho: aj.barraAlto + 10          // 50 → 60: 40 usable + 10 per side
    readonly property int util: ancho - 20
    readonly property int activo: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int grupo: Math.max(2, aj.barraEscritoriosMin)      // how many at a time (the next page when you go past them)
    readonly property int base: Math.floor((Math.max(1, activo) - 1) / grupo) * grupo
    readonly property string letra: Estilo.fuente
    anchors { top: true; bottom: true; left: !der; right: der }
    implicitWidth: ancho
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : ancho
    usaSistema: false      // shows no CPU/RAM numbers

    // same colour as the frame: bar and frame are one piece
    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion)) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }

    Item {
        anchors.fill: parent; anchors.topMargin: 16; anchors.bottomMargin: 16

        // ── top
        Column {
            id: arriba
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
            // logo (opens the launcher, like the one in "Riel")
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: 26
                Icono { anchors.centerIn: parent; text: Signos.distro; tam: 20; color: Paleta.terciario }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "centro" : "lanzador") }
            }
            // workspaces in a capsule
            Rectangle {
                id: capsula
                // the same shapes as the other bars: dots (◆) · numbers · kanji · apps (their real icons) · goma (stretches) · rayas (lines)
                readonly property string forma: ventana.aj.barraEscritorios
                readonly property var kanjis: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
                visible: forma !== "nada"
                anchors.horizontalCenter: parent.horizontalCenter
                width: ventana.util; height: lista.height + 8; radius: width / 2
                color: Paleta.capa
                // the active one: a primary circle that slides
                Rectangle {
                    id: marca
                    readonly property var it: rep.count ? rep.itemAt(Math.max(0, Math.min(ventana.grupo - 1, ventana.activo - 1 - ventana.base))) : null
                    readonly property bool raya: capsula.forma === "rayas"
                    readonly property bool goma: capsula.forma === "goma"
                    // top and bottom move apart: in "goma" the edge in front leaves first and the other catches up
                    property real a: it ? lista.y + it.y : 4
                    property real b: it ? lista.y + it.y + Math.max(parent.width - 8, it.alto) : parent.width - 4
                    property int antes: 0
                    property bool baja: true
                    readonly property int i: ventana.activo
                    onIChanged: { baja = i > antes; antes = i }
                    x: raya ? 0 : 4; width: raya ? 3 : parent.width - 8; radius: width / 2
                    y: a + (raya ? 6 : 0); height: Math.max(width, b - a - (raya ? 12 : 0))
                    color: Paleta.acento
                    Behavior on a { NumberAnimation { duration: !marca.goma ? Estilo.normal : marca.baja ? Estilo.lento : Estilo.rapido; easing.type: Easing.OutCubic } }
                    Behavior on b { NumberAnimation { duration: !marca.goma ? Estilo.normal : marca.baja ? Estilo.rapido : Estilo.lento; easing.type: Easing.OutCubic } }
                }
                Column {
                    id: lista
                    y: 4; width: parent.width; spacing: 4
                    Repeater {
                        id: rep
                        model: ventana.grupo
                        Item {
                            id: esc
                            required property int index
                            readonly property int num: ventana.base + index + 1
                            readonly property var ws: Escena.workspaces.values.find(w => w.id === num)
                            readonly property var apps: ws ? ws.toplevels.values.slice(0, 4) : []
                            readonly property bool es: num === ventana.activo
                            readonly property real alto: col.height
                            readonly property bool texto: capsula.forma === "numeros" || capsula.forma === "kanji"
                            readonly property bool soloApps: capsula.forma === "apps" && apps.length > 0
                            readonly property color tinta: es && capsula.forma !== "rayas" ? Paleta.sobreAcento : ventana.reclama(num) ? Paleta.error : es ? Paleta.acento : apps.length ? Paleta.texto : Paleta.borde
                            width: lista.width; height: col.height
                            Column {
                                id: col; width: parent.width; spacing: 2
                                Item { visible: !esc.soloApps; width: parent.width; height: ventana.util - 8
                                    Text { anchors.centerIn: parent
                                        text: capsula.forma === "numeros" ? esc.num : capsula.forma === "kanji" ? (capsula.kanjis[esc.num - 1] || esc.num) : esc.es ? "◆" : esc.apps.length ? "●" : "•"
                                        font.pixelSize: esc.texto ? 13 : esc.es ? 14 : esc.apps.length ? 12 : 13
                                        font.family: Estilo.fuente; font.bold: esc.texto && esc.es
                                        color: esc.texto && !esc.es && !esc.apps.length && !ventana.reclama(esc.num) ? Paleta.suave : esc.tinta
                                        Behavior on color { ColorAnimation { duration: Estilo.normal } } } }
                                Item { visible: esc.soloApps; width: 1; height: 4 }
                                Repeater {
                                    model: esc.apps
                                    Item {
                                        id: app
                                        required property var modelData
                                        readonly property string clase: AI.claseDe(modelData)
                                        anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: esc.soloApps ? 24 : 20
                                        IconoM { visible: !esc.soloApps; anchors.centerIn: parent; text: AI.de(app.clase); tam: 16
                                            color: esc.es && capsula.forma !== "rayas" ? Paleta.sobreAcento : ventana.reclama(esc.num) ? Paleta.error : Paleta.suave }
                                        Loader { active: esc.soloApps; anchors.centerIn: parent
                                            sourceComponent: IconImage {
                                                readonly property var ficha: DesktopEntries.heuristicLookup(app.clase)
                                                implicitSize: 20; asynchronous: true; source: Irokai.icono(ficha ? ficha.icon : app.clase, "application-x-executable") } }
                                    }
                                }
                                Item { width: 1; height: esc.apps.length ? 4 : 0 }
                            }
                            Pulsable { anchors.fill: parent; onClicked: Hypr.irEscritorio(esc.num, ventana.monitor) }
                        }
                    }
                }
                RuedaPasos { onPaso: (s) => Hypr.irEscritorio(Math.max(Hypr.base(ventana.monitor) + 1, Math.min(Hypr.tope(ventana.monitor), ventana.activo + (s > 0 ? -1 : 1))), ventana.monitor) }
            }
        }

        // ── active window: icon and the title, vertical
        Item {
            id: titulo
            readonly property var v: Escena.activeToplevel
            readonly property bool aqui: v && v.workspace && v.workspace.id === ventana.activo
            anchors.top: arriba.bottom; anchors.topMargin: 16; anchors.bottom: piezasAbajo.top; anchors.bottomMargin: 16
            anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util
            IconoM { id: icoApp; anchors.horizontalCenter: parent.horizontalCenter; text: titulo.aqui ? AI.de(AI.claseDe(titulo.v)) : "desktop_windows"; tam: 20; color: Paleta.acento }
            Text {
                readonly property real largo: titulo.height - icoApp.height - 8
                x: (parent.width + height) / 2; y: icoApp.height + 8
                width: Math.max(0, largo); elide: Text.ElideRight
                text: titulo.aqui ? (titulo.v.title || "") : Idioma.t("Escritorio")
                font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.acento
                transformOrigin: Item.TopLeft; rotation: 90
            }
        }

        // ── bottom
        Column {
            id: piezasAbajo
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; spacing: 12
            Column {   // tray
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        id: icoB
                        required property var modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        source: modelData.icon; implicitSize: 18
                        // (QsMenuAnchor isn't an Item: "parent" isn't valid inside it and threw a TypeError on creation)
                        QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.der ? Edges.Left : Edges.Right }
                        Pulsable { anchors.fill: parent
                            onClicked: (m) => { const it = icoB.modelData
                                if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                                else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                    }
                }
            }
            // the clock: calendar icon and hours over minutes, in the tertiary colour
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: reloj.height
                Column { id: reloj; anchors.horizontalCenter: parent.horizontalCenter; spacing: 2
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: "calendar_month"; tam: 18; color: Paleta.terciario }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horas(); font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.terciario }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.minutos(); font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.terciario }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; visible: EnCurso.tipo !== ""; topPadding: 4; horizontalAlignment: Text.AlignHCenter
                        text: EnCurso.icono + "\n" + EnCurso.corta; color: EnCurso.tono; font.family: ventana.letra; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); font.features: ({ "tnum": 1 }) } }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
            }
            // status in a capsule: volume, network, Bluetooth, battery
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: ventana.util; height: estado.height + 24; radius: width / 2; color: Paleta.capa
                Column {
                    id: estado; anchors.centerIn: parent; spacing: 8
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario
                        text: Signos.volumen(ventana.salida) }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario
                        text: Signos.red }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Paleta.secundario; visible: Bluetooth.disponible
                        text: Signos.bluetooth }
                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; tam: 18; color: Signos.bateriaBaja ? Paleta.error : Paleta.secundario
                        readonly property var b: UPower.displayDevice
                        visible: b && b.isLaptopBattery
                        text: Signos.bateria
                        rotation: 0 }
                }
                Pulsable { anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.alternar("rapidos") } }
                RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) }
            }
            // power
            Item {
                anchors.horizontalCenter: parent.horizontalCenter; width: ventana.util; height: 30
                Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: zonaApagar.containsMouse ? Paleta.alfa(Paleta.error, 0.14) : "transparent" }
                IconoM { anchors.centerIn: parent; text: "power_settings_new"; tam: 20; grosor: 700; color: Paleta.error }
                Pulsable { id: zonaApagar; anchors.fill: parent; onClicked: Paneles.alternar("sesion") }
            }
        }
    }
}
