import QtQuick
import Quickshell
import Quickshell.Io
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Mono" bar (barraCara "mono", top or bottom), used by the "Mono" profile. An opaque full-width strip
// in small bold monospace. Left: the gear (Centre), workspaces as dots (the active one a primary pill)
// and, only while there is something, what's playing: artwork, title and time on two lines and the three buttons in
// small squares. Centre: the time with seconds, the timer if one is running, and the weather. Right: the tray, four
// small rings with figures (CPU, memory, temperature, disk), the keyboard layout, the network in a primary pill
// with its name, Bluetooth with "Off", volume in a primary square and the battery in a light pill.
// Measurements taken from another desktop; drawing and code are our own.
BarraBase {
    id: ventana
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var reproductor: Musica.actual
    readonly property string mono: Estilo.fuenteMono
    readonly property color caja: Qt.tint(Paleta.fondo, Paleta.alfa(Paleta.texto, 0.07))   // button background
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : alto
    Component.onCompleted: { Sistema.medirDisco(); Sistema.usuariosDisco++ }
    Component.onDestruction: Sistema.usuariosDisco--      // (registration and Sistema.usuarios: BarraBase)

    Rectangle { anchors.fill: parent; color: Paleta.alfa(Paleta.fondo, Fondo.velo(ventana.aj.barraOpacidad, ventana.aj.barraPosicion)) }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    component Mono: Text {
        font.family: ventana.mono; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }
    // 20 px square with an icon (music buttons, gear)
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
    // pill with icon and text (network, Bluetooth, battery)
    component Pastilla: Rectangle {
        id: pa
        property string icono: ""
        property string texto: ""
        property bool llena: false
        property bool clara: false
        property bool alerta: false   // little battery left
        signal pulsado(int boton)
        width: filaPa.implicitWidth + 14; height: 20; radius: 5
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: alerta ? Paleta.error : llena ? Paleta.acento : clara ? Paleta.texto : zPa.containsMouse ? ventana.caja : "transparent"
        Row { id: filaPa; anchors.centerIn: parent; spacing: 5
            IconoM { visible: pa.icono !== ""; text: pa.icono; tam: 13; relleno: true; anchors.verticalCenter: parent.verticalCenter
                color: pa.llena ? Paleta.sobreAcento : pa.clara ? Paleta.fondo : Paleta.texto }
            Mono { text: pa.texto; visible: text !== ""; color: pa.llena ? Paleta.sobreAcento : pa.clara ? Paleta.fondo : Paleta.texto } }
        Pulsable { id: zPa; anchors.fill: parent; onClicked: (m) => pa.pulsado(m.button) }
    }
    // 16 px ring with the number inside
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

    // ── left: gear, workspaces and what's playing
    Row {
        x: 8; height: parent.height; spacing: 12
        Cuadro { icono: "settings"; onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "lanzador" : "centro") }
        Row {   // workspaces: dots (the active one a primary pill)
            id: escritorios
            height: parent.height; spacing: 5
            readonly property int activo: ventana.monitor && ventana.monitor.activeWorkspace ? ventana.monitor.activeWorkspace.id : 1
            readonly property int cuantos: Hypr.cuantos(ventana.monitor, 6)
            Repeater {
                model: escritorios.cuantos
                Rectangle {
                    required property int index
                    readonly property int num: Hypr.base(ventana.monitor) + index + 1
                    readonly property var ws: Escena.workspaces.values.find(w => w.id === num)
                    readonly property bool ocupado: !!ws && ws.toplevels.values.length > 0
                    readonly property bool es: num === escritorios.activo
                    width: es ? 20 : 9; height: 9; radius: 4.5; anchors.verticalCenter: parent.verticalCenter
                    color: es ? Paleta.acento : ventana.reclama(num) ? Paleta.error : ocupado ? Paleta.alfa(Paleta.texto, 0.55) : Paleta.alfa(Paleta.texto, 0.2)
                    Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                    Pulsable { anchors.fill: parent; anchors.margins: -3; onClicked: Hypr.irEscritorio(parent.num, ventana.monitor) }
                }
            }
            RuedaPasos { onPaso: (s) => Hypr.irEscritorio(s > 0 ? "m-1" : "m+1", ventana.monitor) }
        }
        Row {   // what's playing
            visible: !!ventana.reproductor
            height: parent.height; spacing: 8
            ClippingRectangle { width: 20; height: 20; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: ventana.caja
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 48
                    source: ventana.reproductor ? (ventana.reproductor.trackArtUrl || "") : ""
                IconoM { anchors.centerIn: parent; text: "music_note"; tam: parent.width * 0.6; color: Paleta.suave; visible: parent.status !== Image.Ready } } }
            Item {   // (the click area sits outside the column: a child with anchors inside a Column breaks it)
                width: textoMus.implicitWidth; height: textoMus.implicitHeight; anchors.verticalCenter: parent.verticalCenter
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("musica") }
                Column {
                    id: textoMus
                    spacing: -1
                    Text { font.family: ventana.mono; font.pixelSize: Math.round(10 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto; width: Math.min(implicitWidth, 150); elide: Text.ElideRight
                        text: ventana.reproductor ? (ventana.reproductor.trackTitle || Idioma.t("Sin título")) : "" }
                    Text { font.family: ventana.mono; font.pixelSize: Math.round(8 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                        text: ventana.reproductor ? Musica.tiempo(ventana.reproductor.position) + " / " + Musica.tiempo(ventana.reproductor.length) : "" }
                }
            }
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Cuadro { icono: "skip_previous"; onPulsado: ventana.reproductor.previous() }
                Cuadro { icono: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow"; onPulsado: ventana.reproductor.togglePlaying() }
                Cuadro { icono: "skip_next"; onPulsado: ventana.reproductor.next() } }
            // the position advances on its own while playing (MPRIS doesn't report every second)
            Timer { running: !!ventana.reproductor && ventana.reproductor.isPlaying; interval: 1000; repeat: true
                onTriggered: ventana.reproductor.positionChanged() }
        }
    }

    // ── centre: time, timer and weather
    Row {
        id: centro
        anchors.centerIn: parent; spacing: 14
        Mono { text: [EnCurso.tipo === "temporizador" ? "" : Reloj.fechaBarra(""), Reloj.hora()].filter(x => x).join("  "); font.features: ({ "tnum": 1 }); font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13)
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
            Mono { text: parent.hay ? Tiempo.grados(Tiempo.datos.actual.temp, true) : "" }
        }
    }

    // ── right: tray, rings, keyboard, network, Bluetooth, volume and battery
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
        Pastilla {   // keyboard layout: two letters
            texto: Signos.tecladoCorto
            visible: texto !== ""
            onPulsado: Hypr.siguienteTeclado()
        }
        Pastilla {
            llena: Red.tipo !== "ninguna"
            icono: Signos.red
            texto: { const t = Red.tipo === "wifi" ? (Red.nombre || "Wi-Fi") : Red.tipo === "cable" ? Idioma.t("Cable") : Idioma.t("Sin red"); return t.length > 14 ? t.slice(0, 13) + "…" : t }
            onPulsado: Paneles.abrir("rapidos", "wifi")
        }
        Pastilla {
            visible: Bluetooth.disponible
            icono: Signos.bluetooth
            onPulsado: (b) => { if (b === Qt.RightButton) Paneles.abrir("rapidos", "bluetooth"); else Bluetooth.alternar() }
        }
        Cuadro {
            lleno: true
            icono: Signos.volumen(ventana.salida)
            onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.abrir("rapidos", "sonido") }
            RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) }
        }
        Pastilla {
            // (with no battery, the volume figure; with neither, nothing: it used to be an empty white pill)
            clara: true; visible: texto !== ""
            icono: Signos.cargando ? "bolt" : Signos.bateria
            alerta: Signos.bateriaBaja
            texto: Signos.hayBateria ? Signos.bateriaPct + "%" : ventana.salida && ventana.salida.audio ? Math.round(ventana.salida.audio.volume * 100) + "%" : ""
            RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) }
            onPulsado: Paneles.alternar("rapidos")
        }
    }
}
