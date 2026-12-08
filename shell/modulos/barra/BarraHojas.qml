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

// Barra «hojas» (barraCara «hojas», arriba o abajo): la del perfil «Hojas». La tira es transparente y encima
// flotan grupos con forma de hoja (dos esquinas opuestas redondas y las otras dos rectas). A la izquierda una hoja al
// revés con los escritorios (el activo se ensancha y toma el primario, también en forma de hoja) y las apps abiertas;
// en el centro tres piezas: el tiempo en una píldora, la hora en media píldora colgada del borde y otra píldora con la
// luz nocturna y la cafeína; a la derecha una hoja con la bandeja, Bluetooth, volumen, micro, batería, avisos y el menú.
// Letra monoespaciada de 13 px. Formas y medidas tomadas de mirar otro escritorio: dibujo y código propios.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property int hojaR: 13                     // 10 pt
    readonly property int hueco: 4                      // 0,3 em arriba y abajo de cada grupo
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property color fondoGrupo: Paleta.alfa(Paleta.fondo, Math.max(0.55, ventana.aj.barraOpacidad))
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto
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
    // un grupo: «hoja» (arriba-izquierda y abajo-derecha redondas), «reves» (las otras dos), «pildora» o «colgada»
    // (media píldora pegada al borde de la barra)
    component Grupo: Item {
        id: g
        property string forma: "hoja"
        default property alias contenido: fila.data
        readonly property bool colgada: forma === "colgada"
        width: fila.implicitWidth + 2 * 8
        height: colgada ? ventana.alto - ventana.hueco : ventana.alto - 2 * ventana.hueco
        y: colgada ? (ventana.abajo ? ventana.hueco : 0) : ventana.hueco
        Rectangle {
            anchors.fill: parent; color: ventana.fondoGrupo
            readonly property int r: ventana.hojaR
            readonly property bool pegArriba: g.colgada && !ventana.abajo
            readonly property bool pegAbajo: g.colgada && ventana.abajo
            topLeftRadius: g.forma === "hoja" || g.forma === "pildora" || pegAbajo ? r : 0
            bottomRightRadius: g.forma === "hoja" || g.forma === "pildora" || pegArriba ? r : 0
            topRightRadius: g.forma === "reves" || g.forma === "pildora" || pegAbajo ? r : 0
            bottomLeftRadius: g.forma === "reves" || g.forma === "pildora" || pegArriba ? r : 0
        }
        Row { id: fila; x: 8; height: parent.height }
    }
    component Ico: Item {
        id: ic
        property string icono: ""
        property string cifra: ""
        property bool apagado: false
        signal pulsado(int boton)
        width: filaI.implicitWidth + 12; height: parent ? parent.height : ventana.alto
        Row {
            id: filaI
            anchors.centerIn: parent; spacing: 4
            IconoM { text: ic.icono; tam: 15; anchors.verticalCenter: parent.verticalCenter
                color: zI.containsMouse ? Paleta.acento : ic.apagado ? Paleta.suave : Paleta.texto }
            Text { visible: ic.cifra !== ""; text: ic.cifra; anchors.verticalCenter: parent.verticalCenter
                font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
        }
        Pulsable { id: zI; anchors.fill: parent; onClicked: (m) => ic.pulsado(m.button) }
    }

    // ── izquierda: escritorios y apps abiertas (hoja al revés)
    Grupo {
        forma: "reves"; x: 6
        Repeater {
            model: Math.max(5, Hyprland.workspaces.values.reduce((m, w) => w.id > 0 ? Math.max(m, w.id) : m, 1))
            Item {
                id: esc
                required property int index
                readonly property int num: index + 1
                readonly property bool es: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === num
                width: es ? 46 : 26; height: parent.height
                Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Rectangle {
                    anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3
                    color: esc.es ? Paleta.acento : zE.containsMouse ? Paleta.alfa(Paleta.texto, 0.12) : "transparent"
                    topRightRadius: 10; bottomLeftRadius: 10
                }
                Text { anchors.centerIn: parent; text: esc.num; font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13)
                    color: esc.es ? Paleta.sobreAcento : Paleta.texto }
                Pulsable { id: zE; anchors.fill: parent; onClicked: Hyprland.dispatch("workspace " + esc.num) }
            }
        }
        Item { width: 8; height: 1 }
        Repeater {
            model: Dock.ids.filter(id => Dock.porId[id] && Dock.porId[id].ventanas.some(v => v.workspace === Hyprland.focusedWorkspace))
            Item {
                id: app
                required property string modelData
                readonly property var e: Dock.porId[modelData] || ({ id: modelData, ventanas: [] })
                readonly property var escritorio: DesktopEntries.heuristicLookup(modelData)
                readonly property bool enfocada: e.ventanas.indexOf(Hyprland.activeToplevel) >= 0
                width: enfocada ? 44 : 28; height: parent.height
                Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Rectangle {
                    anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3
                    color: app.enfocada ? Paleta.alfa(Paleta.acento, 0.35) : zA.containsMouse ? Paleta.alfa(Paleta.texto, 0.12) : "transparent"
                    topRightRadius: 10; bottomLeftRadius: 10
                }
                IconImage { anchors.centerIn: parent; implicitSize: 16
                    source: Irokai.icono(app.escritorio ? app.escritorio.icon : app.modelData, "application-x-executable") }
                Pulsable { id: zA; anchors.fill: parent; onClicked: Dock.pulsar(app.e) }
            }
        }
        WheelHandler { onWheel: (e) => Hyprland.dispatch("workspace " + (e.angleDelta.y > 0 ? "e-1" : "e+1")) }
    }

    // ── centro: el tiempo, la hora colgada y luz nocturna + cafeína
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; spacing: 13
        Grupo {
            forma: "pildora"
            Item {
                id: tiempoH
                readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
                width: filaT.implicitWidth + 12; height: parent.height
                Row {
                    id: filaT
                    anchors.centerIn: parent; spacing: 6
                    Text { anchors.verticalCenter: parent.verticalCenter; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                        text: tiempoH.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : "" }
                    Text { anchors.verticalCenter: parent.verticalCenter; font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                        text: tiempoH.hay ? Tiempo.datos.actual.temp + "°C" : "—" }
                }
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("clima") }
            }
        }
        Grupo {
            forma: "colgada"
            Item {
                width: hora.implicitWidth + 16; height: parent.height
                Text { id: hora; anchors.centerIn: parent; font.family: Estilo.fuenteMono; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto
                    text: Reloj.hora() + "  " + Reloj.fechaBarra("ddd d", false) }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") }
            }
            Ico { visible: Sistema.actualizaciones > 0; icono: "system_update_alt"; cifra: String(Sistema.actualizaciones)
                onPulsado: Irokai.enTerminal(["actualizar"]) }
        }
        Grupo {
            forma: "pildora"
            Ico { icono: Pantalla.nocheAhora ? "wb_twilight" : "light_mode"; apagado: !Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
            Ico { icono: Pantalla.cafeina ? "coffee" : "bedtime"; apagado: !Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
        }
    }

    // ── derecha: bandeja y sistema (hoja)
    Grupo {
        forma: "hoja"; anchors.right: parent.right; anchors.rightMargin: 6
        Repeater {
            model: SystemTray.items
            Item {
                id: icoB
                required property var modelData
                width: 26; height: parent.height
                IconImage { anchors.centerIn: parent; source: icoB.modelData.icon; implicitSize: 15 }
                QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                Pulsable { anchors.fill: parent
                    onClicked: (m) => { const it = icoB.modelData
                        if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                        else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
            }
        }
        Ico { visible: Bluetooth.disponible; apagado: !Bluetooth.encendido
            icono: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
            onPulsado: (b) => { if (b === Qt.RightButton) Bluetooth.alternar(); else Paneles.abrir("rapidos", "bluetooth") } }
        Ico {
            readonly property var a: ventana.salida && ventana.salida.audio
            icono: !a || a.muted ? "volume_off" : a.volume > 0.5 ? "volume_up" : "volume_down"
            cifra: a && !a.muted ? Math.round(a.volume * 100) + "" : ""
            onPulsado: (b) => { if (b === Qt.MiddleButton && a) a.muted = !a.muted; else Paneles.abrir("rapidos", "sonido") }
            WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
        }
        Ico {
            readonly property var a: ventana.entrada && ventana.entrada.audio
            icono: !a || a.muted ? "mic_off" : "mic"; apagado: !a || a.muted
            onPulsado: { if (a) a.muted = !a.muted }
        }
        Ico {
            readonly property var b: UPower.displayDevice
            visible: !!b && b.isLaptopBattery
            icono: !b ? "" : b.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_" + (b.percentage > 0.95 ? "full" : Math.max(0, Math.round(b.percentage * 6)) + "_bar")
            cifra: b ? Math.round(b.percentage * 100) + "%" : ""
            onPulsado: Paneles.alternar("rapidos")
        }
        Ico { icono: Notificaciones.silencio ? "notifications_off" : Notificaciones.lista.length ? "notifications_unread" : "notifications"
            onPulsado: (b) => { if (b === Qt.RightButton) Ajustes.a.noMolestar = !Ajustes.a.noMolestar; else Paneles.alternar("notificaciones") } }
        Ico { icono: "menu"; onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "sesion" : "centro") }
    }
}
