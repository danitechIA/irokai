import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Barra «mono» (barraCara «mono», arriba o abajo): la del perfil «Mono». Una tira opaca a todo el
// ancho con letra monoespaciada en negrita y pequeña. A la izquierda el engranaje (Centro), los escritorios en puntos
// (el activo, una píldora del primario) con una línea de guiones detrás, y lo que suena: carátula, título y tiempo en
// dos líneas y los tres botones en cuadraditos. En el centro la hora con segundos, el temporizador si hay uno y el
// tiempo. A la derecha la bandeja, cuatro anillitos con cifras (CPU, memoria, temperatura, disco), la distribución
// del teclado, la red en una pastilla del primario con su nombre, el Bluetooth con «Off», el volumen en un cuadrado
// del primario y la batería en una pastilla clara. Medidas tomadas de mirar otro escritorio: dibujo y código propios.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    readonly property string mono: Estilo.fuenteMono
    readonly property color caja: Qt.tint(Paleta.fondo, Paleta.alfa(Paleta.texto, 0.07))   // el fondo de los botones
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: { Sistema.usuarios++; Sistema.medirDisco(); Paneles.registrar("barra", ventana) }
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, ventana.aj.barraOpacidad) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    component Mono: Text {
        font.family: ventana.mono; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }
    // cuadradito de 20 px con un icono (botones de la música, engranaje)
    component Cuadro: Rectangle {
        id: cu
        property string icono: ""
        property bool lleno: false
        signal pulsado(int boton)
        width: 20; height: 20; radius: 4
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: lleno ? Paleta.acento : zCu.containsMouse ? Qt.tint(ventana.caja, Paleta.alfa(Paleta.texto, 0.1)) : ventana.caja
        IconoM { anchors.centerIn: parent; text: cu.icono; tam: 13; relleno: true; color: cu.lleno ? Paleta.sobreAcento : Paleta.texto }
        Pulsable { id: zCu; anchors.fill: parent; onClicked: (m) => cu.pulsado(m.button) }
    }
    // pastilla con icono y texto (red, Bluetooth, batería)
    component Pastilla: Rectangle {
        id: pa
        property string icono: ""
        property string texto: ""
        property bool llena: false
        property bool clara: false
        signal pulsado(int boton)
        width: filaPa.implicitWidth + 14; height: 20; radius: 5
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: llena ? Paleta.acento : clara ? Paleta.texto : zPa.containsMouse ? ventana.caja : "transparent"
        Row { id: filaPa; anchors.centerIn: parent; spacing: 5
            IconoM { visible: pa.icono !== ""; text: pa.icono; tam: 13; relleno: true; anchors.verticalCenter: parent.verticalCenter
                color: pa.llena ? Paleta.sobreAcento : pa.clara ? Paleta.fondo : Paleta.texto }
            Mono { text: pa.texto; visible: text !== ""; color: pa.llena ? Paleta.sobreAcento : pa.clara ? Paleta.fondo : Paleta.texto } }
        Pulsable { id: zPa; anchors.fill: parent; onClicked: (m) => pa.pulsado(m.button) }
    }
    // anillito de 16 px con la cifra dentro
    component Anillo: Item {
        id: an
        property real fraccion: 0
        property string texto: ""
        width: 18; height: 18
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Canvas {
            anchors.fill: parent
            readonly property real f: Math.max(0, Math.min(1, an.fraccion))
            readonly property color c: Paleta.texto
            onFChanged: requestPaint(); onCChanged: requestPaint()
            onPaint: { const g = getContext("2d"); g.reset(); g.lineWidth = 1.6
                g.strokeStyle = Paleta.alfa(Paleta.texto, 0.25); g.beginPath(); g.arc(9, 9, 7.6, 0, 2 * Math.PI); g.stroke()
                g.strokeStyle = c; g.beginPath(); g.arc(9, 9, 7.6, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * f); g.stroke() }
        }
        Text { anchors.centerIn: parent; text: an.texto; font.family: ventana.mono; font.pixelSize: Math.round(7 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto }
        Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("sistema") }
    }

    // ── izquierda: engranaje, escritorios y lo que suena
    Row {
        x: 8; height: parent.height; spacing: 12
        Cuadro { icono: "settings"; onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "lanzador" : "centro") }
        Row {   // escritorios: puntos (el activo, píldora del primario) y una línea de guiones
            id: escritorios
            height: parent.height; spacing: 5
            readonly property int activo: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
            readonly property int cuantos: Math.max(6, Hyprland.workspaces.values.reduce((m, w) => w.id > 0 ? Math.max(m, w.id) : m, 1))
            Repeater {
                model: escritorios.cuantos
                Rectangle {
                    required property int index
                    readonly property int num: index + 1
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === num)
                    readonly property bool ocupado: !!ws && ws.toplevels.values.length > 0
                    readonly property bool es: num === escritorios.activo
                    width: es ? 20 : 9; height: 9; radius: 4.5; anchors.verticalCenter: parent.verticalCenter
                    color: es ? Paleta.acento : ocupado ? Paleta.alfa(Paleta.texto, 0.55) : Paleta.alfa(Paleta.texto, 0.2)
                    Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                    Pulsable { anchors.fill: parent; anchors.margins: -3; onClicked: Hyprland.dispatch("workspace " + parent.num) }
                }
            }
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 3; leftPadding: 6
                Repeater { model: 10; Rectangle { width: 3; height: 1.5; color: Paleta.alfa(Paleta.texto, 0.35) } } }
            WheelHandler { onWheel: (e) => Hyprland.dispatch("workspace " + (e.angleDelta.y > 0 ? "e-1" : "e+1")) }
        }
        Row {   // lo que suena
            visible: !!ventana.reproductor
            height: parent.height; spacing: 8
            ClippingRectangle { width: 20; height: 20; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: ventana.caja
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 48
                    source: ventana.reproductor ? (ventana.reproductor.trackArtUrl || "") : "" } }
            Item {   // (el área pulsable va fuera de la columna: un hijo con anclas dentro de un Column la rompe)
                width: textoMus.implicitWidth; height: textoMus.implicitHeight; anchors.verticalCenter: parent.verticalCenter
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("musica") }
                Column {
                    id: textoMus
                    spacing: -1
                    Text { font.family: ventana.mono; font.pixelSize: Math.round(10 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto; width: Math.min(implicitWidth, 150); elide: Text.ElideRight
                        text: ventana.reproductor ? (ventana.reproductor.trackTitle || "Sin título") : "" }
                    Text { font.family: ventana.mono; font.pixelSize: Math.round(8 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                        function mmss(s) { s = Math.max(0, Math.floor(s || 0)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") }
                        text: ventana.reproductor ? mmss(ventana.reproductor.position) + " / " + mmss(ventana.reproductor.length) : "" }
                }
            }
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Cuadro { icono: "skip_previous"; onPulsado: ventana.reproductor.previous() }
                Cuadro { icono: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow"; onPulsado: ventana.reproductor.togglePlaying() }
                Cuadro { icono: "skip_next"; onPulsado: ventana.reproductor.next() } }
            // la posición avanza sola mientras suena (MPRIS no avisa de cada segundo)
            Timer { running: !!ventana.reproductor && ventana.reproductor.isPlaying; interval: 1000; repeat: true
                onTriggered: ventana.reproductor.positionChanged() }
        }
        Mono { visible: !ventana.reproductor; text: "Nada sonando"; color: Paleta.suave }
    }

    // ── centro: la hora, el temporizador y el tiempo
    Row {
        id: centro
        anchors.centerIn: parent; spacing: 14
        Mono { text: [Reloj.fechaBarra(""), Reloj.hora()].filter(x => x).join("  "); font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13)
            Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "hoy") } }
        Row {
            visible: Temporizadores.proximo !== null
            spacing: 4; anchors.verticalCenter: parent.verticalCenter
            IconoM { text: "timer"; tam: 13; relleno: true; color: Paleta.acento; anchors.verticalCenter: parent.verticalCenter }
            Mono { readonly property int s: Temporizadores.proximo ? Math.max(0, Math.round((Temporizadores.proximo.fin - Temporizadores.ahora) / 1000)) : 0
                text: String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") }
        }
        Row {
            readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
            visible: hay; spacing: 5; anchors.verticalCenter: parent.verticalCenter
            Text { anchors.verticalCenter: parent.verticalCenter; text: parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
                font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
            Mono { text: parent.hay ? Tiempo.datos.actual.temp.toFixed(1) + "°C" : "" }
        }
    }

    // ── derecha: bandeja, anillos, teclado, red, Bluetooth, volumen y batería
    Row {
        anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height; spacing: 8
        Row {
            height: parent.height; spacing: 6
            Repeater {
                model: SystemTray.items
                Item {
                    id: icoB
                    required property var modelData
                    width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter
                    IconImage { anchors.fill: parent; source: icoB.modelData.icon }
                    QsMenuAnchor { id: menuB; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                    Pulsable { anchors.fill: parent
                        onClicked: (m) => { const it = icoB.modelData
                            if (m.button === Qt.RightButton || it.onlyMenu) { if (it.hasMenu) menuB.open() }
                            else if (m.button === Qt.MiddleButton) it.secondaryActivate(); else it.activate() } }
                }
            }
        }
        Row {
            height: parent.height; spacing: 4
            Anillo { fraccion: Sistema.cpu; texto: Math.round(Sistema.cpu * 100) }
            Anillo { fraccion: Sistema.ram; texto: Math.round(Sistema.ram * 100) }
            Anillo { fraccion: Sistema.temperatura / 100; texto: Math.round(Sistema.temperatura) }
            Anillo { fraccion: Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : 0; texto: Sistema.discoTotal > 0 ? Math.round(100 * Sistema.discoUsado / Sistema.discoTotal) : "" }
        }
        Pastilla {   // distribución del teclado: dos letras
            id: tec
            property string nombre: ""
            texto: nombre ? nombre.slice(0, 2).toUpperCase() : ""
            visible: nombre !== ""
            onPulsado: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
            Process { running: true; command: ["hyprctl", "devices", "-j"]
                stdout: StdioCollector { onStreamFinished: { try { const k = JSON.parse(text).keyboards; const p = k.find(x => x.main) || k[0]; if (p) tec.nombre = p.active_keymap } catch (e) {} } } }
            Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "activelayout") tec.nombre = e.data.split(",").slice(1).join(",") } }
        }
        Pastilla {
            llena: Red.tipo !== "ninguna"
            icono: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? "wifi" : "wifi_off"
            texto: { const t = Red.tipo === "wifi" ? (Red.nombre || "Wi-Fi") : Red.tipo === "cable" ? "Cable" : "Sin red"; return t.length > 14 ? t.slice(0, 13) + "…" : t }
            onPulsado: Paneles.abrir("rapidos", "wifi")
        }
        Pastilla {
            visible: Bluetooth.disponible
            icono: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
            texto: Bluetooth.encendido ? (Bluetooth.conectado ? "On" : "On") : "Off"
            onPulsado: (b) => { if (b === Qt.RightButton) Paneles.abrir("rapidos", "bluetooth"); else Bluetooth.alternar() }
        }
        Cuadro {
            lleno: true
            icono: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : "volume_up"
            onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.abrir("rapidos", "sonido") }
            WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
        }
        Pastilla {
            readonly property var b: UPower.displayDevice
            readonly property bool hay: !!b && b.isLaptopBattery
            clara: true
            icono: hay && b.state === UPowerDeviceState.Charging ? "bolt" : ""
            texto: hay ? Math.round(b.percentage * 100) + "%" : ventana.salida ? Math.round(ventana.salida.audio.volume * 100) + "%" : ""
            onPulsado: Paneles.alternar("rapidos")
        }
    }
}
