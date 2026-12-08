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

// Barra «colores» (barraCara «colores», arriba o abajo): la del perfil «Colores». Una tira negra al 30 %
// con las esquinas redondeadas (10 px), separada 8 px de los lados y 3 del borde, en negrita monoespaciada; cada pieza
// lleva su propio color (cafeína naranja, procesador rosa, memoria naranja, la hora verde, la batería azul, el volumen
// morado, el apagado rojo). A la izquierda la cafeína, procesador y memoria, los escritorios (el número y los iconos de
// las apps abiertas en cada uno; el activo en rosa), la bandeja y la canción; en el centro la hora y los avisos; a la
// derecha el título de la ventana activa, batería, volumen y micro, luz nocturna y apagar.
// Colores y medidas tomados de mirar los dotfiles de otro escritorio: código propio.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    // los colores de cada pieza (fijos, como en el original; no siguen al fondo)
    readonly property var c: ({ rosa: "#ff7a93", verde: "#b9f27c", naranja: "#ff9e64", morado: "#bb9af7", azul: "#7da6ff",
                                cian: "#0db9d7", rojo: "#cc3436", menta: "#66cc99" })
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto + 3
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : implicitHeight
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Component.onCompleted: { Sistema.usuarios++; Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // una pieza: icono y texto del mismo color, con un velo al pasar
    component Pieza: Item {
        id: pz
        property string icono: ""
        property string texto: ""
        property color tinta: "#ffffff"
        property int maxTexto: 0
        signal pulsado(int boton)
        width: filaP.implicitWidth + 14; height: ventana.alto
        Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 9; color: zP.containsMouse ? Qt.rgba(0, 0, 0, 0.2) : "transparent" }
        Row {
            id: filaP
            anchors.centerIn: parent; spacing: 6
            IconoM { visible: pz.icono !== ""; text: pz.icono; tam: 16; relleno: true; color: pz.tinta; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: pz.texto !== ""; text: pz.texto; anchors.verticalCenter: parent.verticalCenter
                width: pz.maxTexto > 0 ? Math.min(implicitWidth, pz.maxTexto) : implicitWidth; elide: Text.ElideRight
                font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.bold: true; color: pz.tinta }
        }
        Pulsable { id: zP; anchors.fill: parent; onClicked: (m) => pz.pulsado(m.button) }
    }

    // «Opacidad de la barra»: la de fábrica (92 %) es el 30 % de negro del original; más abajo, más transparente; al 100 %,
    // negra del todo. Antes iba encerrada entre 30 y 40 % y el deslizador casi no hacía nada (auditoría 07/12/2026)
    readonly property real opacidadTira: aj.barraOpacidad <= 0.92 ? aj.barraOpacidad / 0.92 * 0.3 : 0.3 + (aj.barraOpacidad - 0.92) / 0.08 * 0.7
    Rectangle {
        id: tira
        x: 8; width: parent.width - 16; height: ventana.alto
        y: ventana.abajo ? 0 : 3
        radius: 10; color: Qt.rgba(0, 0, 0, ventana.opacidadTira)

        // ── izquierda
        Row {
            x: 6; height: parent.height; spacing: 3
            Pieza { icono: "coffee"; tinta: Pantalla.cafeina ? ventana.c.naranja : Qt.rgba(1, 1, 1, 0.55); onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
            Pieza { icono: "memory"; texto: Math.round(Sistema.cpu * 100) + "%"; tinta: ventana.c.rosa; onPulsado: Paneles.alternar("sistema") }
            Pieza { icono: "memory_alt"; texto: Math.round(Sistema.ram * 100) + "%"; tinta: ventana.c.naranja; onPulsado: Paneles.alternar("sistema") }
            Repeater {
                model: Math.max(5, Hyprland.workspaces.values.reduce((m, w) => w.id > 0 ? Math.max(m, w.id) : m, 1))
                Item {
                    id: esc
                    required property int index
                    readonly property int num: index + 1
                    readonly property bool es: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === num
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                    readonly property var clases: { const r = []; if (ws) for (const v of ws.toplevels.values) { const k = Dock.clase(v); if (k && r.indexOf(k) < 0) r.push(k) } return r }
                    width: filaE.implicitWidth + (es ? 16 : 8); height: parent.height
                    Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 9; color: zE.containsMouse ? Qt.rgba(0, 0, 0, 0.2) : "transparent" }
                    Row {
                        id: filaE
                        anchors.centerIn: parent; spacing: 5
                        Text { text: esc.num; anchors.verticalCenter: parent.verticalCenter; font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); font.bold: true
                            color: esc.es ? ventana.c.rosa : zE.containsMouse ? ventana.c.naranja : "#ffffff" }
                        Repeater {
                            model: esc.clases.slice(0, 4)
                            IconImage { required property string modelData; anchors.verticalCenter: parent.verticalCenter; implicitSize: 14
                                source: { const d = DesktopEntries.heuristicLookup(modelData); return Irokai.icono(d ? d.icon : modelData, "application-x-executable") } }
                        }
                    }
                    Pulsable { id: zE; anchors.fill: parent; onClicked: Hyprland.dispatch("workspace " + esc.num) }
                }
            }
            Repeater {
                model: SystemTray.items
                Item {
                    id: icoB
                    required property var modelData
                    width: 24; height: ventana.alto
                    IconImage { anchors.centerIn: parent; source: icoB.modelData.icon; implicitSize: 15 }
                    QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                    Pulsable { anchors.fill: parent
                        onClicked: (m) => { const it = icoB.modelData
                            if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                            else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                }
            }
            Pieza {
                readonly property var p: Musica.actual
                visible: !!p && !!p.trackTitle
                icono: p && p.isPlaying ? "pause" : "play_arrow"; maxTexto: 260; tinta: ventana.c.menta
                texto: p ? (p.trackArtist ? p.trackArtist + " - " : "") + p.trackTitle : ""
                onPulsado: (b) => { if (b === Qt.RightButton) Paneles.alternar("musica"); else if (p) p.togglePlaying() }
            }
            WheelHandler { onWheel: (e) => Hyprland.dispatch("workspace " + (e.angleDelta.y > 0 ? "e-1" : "e+1")) }
        }

        // ── centro: la hora y los avisos
        Row {
            anchors.centerIn: parent; height: parent.height; spacing: 3
            Pieza { icono: "schedule"; texto: [Reloj.hora(), Reloj.fechaBarra("")].filter(x => x).join(" · "); tinta: ventana.c.verde
                onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "clima" : "hoy") }
            Pieza { icono: Ajustes.a.noMolestar ? "notifications_paused" : Notificaciones.lista.length ? "notifications_active" : "notifications"
                texto: Notificaciones.lista.length ? String(Notificaciones.lista.length) : ""; tinta: ventana.c.cian
                onPulsado: (b) => { if (b === Qt.RightButton) Ajustes.a.noMolestar = !Ajustes.a.noMolestar; else Paneles.alternar("notificaciones") } }
        }

        // ── derecha
        Row {
            anchors.right: parent.right; anchors.rightMargin: 6; height: parent.height; spacing: 3
            Pieza { visible: !!Hyprland.activeToplevel && !!Hyprland.activeToplevel.title; maxTexto: 280; tinta: "#ffffff"
                texto: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : "" }
            Pieza {
                readonly property var b: UPower.displayDevice
                visible: !!b && b.isLaptopBattery; tinta: b && b.percentage < 0.15 ? "#ff0000" : ventana.c.azul
                icono: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar")
                texto: b ? Math.round(b.percentage * 100) + "%" : ""
                onPulsado: Paneles.alternar("rapidos")
            }
            Pieza {
                readonly property var a: ventana.salida && ventana.salida.audio
                tinta: ventana.c.morado
                icono: !a || a.muted ? "volume_off" : a.volume > 0.5 ? "volume_up" : "volume_down"
                texto: a && !a.muted ? Math.round(a.volume * 100) + "%" : ""
                onPulsado: (b) => { if (b === Qt.MiddleButton && a) a.muted = !a.muted; else Paneles.abrir("rapidos", "sonido") }
                WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
            }
            Pieza {
                readonly property var a: ventana.entrada && ventana.entrada.audio
                tinta: a && a.muted ? "#a0a0a0" : ventana.c.morado; icono: !a || a.muted ? "mic_off" : "mic"
                onPulsado: { if (a) a.muted = !a.muted }
            }
            Pieza { icono: Pantalla.nocheAhora ? "nightlight" : "light_mode"; tinta: Pantalla.nocheAhora ? ventana.c.naranja : "#ffffff"
                onPulsado: Pantalla.alternarLuz() }
            Pieza { icono: "power_settings_new"; tinta: ventana.c.rojo; onPulsado: Paneles.alternar("sesion") }
        }
    }
}
