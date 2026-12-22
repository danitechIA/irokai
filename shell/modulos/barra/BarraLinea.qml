import QtQuick
import Quickshell
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Line" bar (barraCara "linea", top or bottom), used by the "Anillos" profile. A thin translucent full-width
// strip with the music bars peeking out from the edge. Left: the seal and the active app's name,
// four figures in small rings (CPU, memory, temperature and workspace) and what's playing with a mini visualiser and
// a pause button in a primary circle. Centre: "11:47 • mar, 24/11" (opens the calendar with the weather); to
// its right the utilities (screenshot, record, colour picker, clipboard, keyboard, mic, light, settings) and the battery in a
// pill; then the weather and, at the end, Bluetooth, notifications, do not disturb, network and power.
// Measurements taken from the "Anillos" desktop (another compositor, GPL); drawing and code are our own.
BarraBase {
    id: ventana
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var entradaAudio: Pipewire.defaultAudioSource
    readonly property var reproductor: Musica.actual
    readonly property string letra: Estilo.fuente
    readonly property bool ondas: Rendimiento.efectos && !!reproductor && reproductor.isPlaying
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: alto
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : alto
    audioSeguido: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]   // volume and microphone pieces
    Component.onDestruction: if (ventana.pideBarras) Visualizador.usuarios--      // (the rest: BarraBase)
    // the edge bars and the mini visualiser only ask for cava while something is playing
    readonly property bool pideBarras: ondas
    onPideBarrasChanged: { Visualizador.usuarios += pideBarras ? 1 : -1; if (pideBarras) Visualizador.pedir(96) }

    Rectangle {
        anchors.fill: parent
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.55, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion))
    }
    // the music bars, thin, peeking out from the outer edge (like a pulsing thread)
    Row {
        visible: ventana.ondas
        anchors.left: parent.left; anchors.right: parent.right
        y: ventana.abajo ? parent.height - height : 0
        height: 5
        readonly property int n: Math.max(1, Visualizador.valores.length)
        Repeater {
            model: Visualizador.valores
            Rectangle {
                required property var modelData
                width: ventana.width / Math.max(1, Visualizador.valores.length) - 1; height: 1 + modelData * 4
                y: ventana.abajo ? 5 - height : 0
                color: Paleta.alfa(Paleta.acento, 0.55)
            }
        }
    }

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    component Letra: Text {
        font.family: ventana.letra; font.pixelSize: Math.round(13 * Ajustes.a.barraTexto / 13); color: Paleta.texto
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }
    // a bare utility icon: Material, 17 px; a light circle on hover
    component Util: Item {
        id: u
        property string icono: ""
        property bool activo: false
        signal pulsado(int boton)
        width: 26; height: 26
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: width / 2; color: zU.containsMouse ? Paleta.alfa(Paleta.texto, 0.12) : "transparent" }
        IconoM { anchors.centerIn: parent; text: u.icono; tam: 17; color: u.activo ? Paleta.acento : Paleta.texto }
        Pulsable { id: zU; anchors.fill: parent; onClicked: (m) => u.pulsado(m.button) }
    }
    // a figure in a small ring: the ring fills with the fraction, a small icon inside; the number goes beside it
    component Cifra: Item {
        id: cf
        property string icono: ""
        property real fraccion: 0
        property string texto: ""
        property string destino: "sistema"      // the panel a click opens
        width: anillo.width + 6 + Math.max(18, t.implicitWidth); height: 20
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Canvas {
            id: anillo
            width: 20; height: 20
            readonly property real f: Math.max(0, Math.min(1, cf.fraccion))
            readonly property color c: Paleta.acento
            readonly property color pista: Paleta.alfa(Paleta.texto, 0.25)
            onFChanged: requestPaint(); onCChanged: requestPaint()
            onPaint: { const g = getContext("2d"); g.reset(); g.lineWidth = 2
                g.strokeStyle = pista; g.beginPath(); g.arc(10, 10, 8.5, 0, 2 * Math.PI); g.stroke()
                g.strokeStyle = c; g.beginPath(); g.arc(10, 10, 8.5, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * f); g.stroke() }
            IconoM { anchors.centerIn: parent; text: cf.icono; tam: 11; relleno: true; color: Paleta.texto }
        }
        Letra { id: t; x: anillo.width + 6; text: cf.texto }
        Pulsable { anchors.fill: parent; onClicked: Paneles.alternar(cf.destino) }
    }

    // ── left: seal, app, figures and what's playing
    Row {
        x: 12; height: parent.height; spacing: 18
        Row {
            height: parent.height; spacing: 8
            Item { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                Text { anchors.centerIn: parent; text: Signos.distro; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(17 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "lanzador" : "hoy") } }
            Letra {
                readonly property var v: Escena.activeToplevel
                readonly property string clase: !v ? "" : (v.wayland && v.wayland.appId) || (v.lastIpcObject ? (v.lastIpcObject.class || "") : "")
                text: clase || Idioma.t("Escritorio"); font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                width: Math.min(implicitWidth, 120); elide: Text.ElideRight }
        }
        Row {
            height: parent.height; spacing: 14
            Cifra { icono: "memory"; fraccion: Sistema.cpu; texto: Math.round(Sistema.cpu * 100) }
            Cifra { icono: "thermostat"; fraccion: Sistema.temperatura / 100; texto: Math.round(Sistema.temperatura) }
            Cifra { icono: "memory_alt"; fraccion: Sistema.ram; texto: Math.round(Sistema.ram * 100) }
            Cifra { readonly property int e: ventana.monitor && ventana.monitor.activeWorkspace ? (ventana.monitor.activeWorkspace.id - 1) % 10 + 1 : 1
                icono: ventana.reclaman.length ? "notification_important" : "grid_view"; fraccion: e / 10; texto: e; destino: "vista"
                RuedaPasos { onPaso: (s) => Hypr.irEscritorio(s > 0 ? "m-1" : "m+1", ventana.monitor) } }
        }
        Row {   // what's playing
            visible: !!ventana.reproductor
            height: parent.height; spacing: 10
            Item { width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 11; color: Paleta.acento }
                IconoM { anchors.centerIn: parent; tam: 14; relleno: true; color: Paleta.sobreAcento
                    text: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow" }
                Pulsable { anchors.fill: parent; onClicked: (m) => { if (!ventana.reproductor) return
                    if (m.button === Qt.RightButton) ventana.reproductor.next(); else ventana.reproductor.togglePlaying() } } }
            // (only up to the clock: a long title used to run under it on a laptop screen)
            Letra { width: Math.max(0, Math.min(implicitWidth, 200, ventana.width / 2 - 520)); elide: Text.ElideRight
                text: ventana.reproductor ? (ventana.reproductor.trackTitle || "") + (ventana.reproductor.trackArtist ? " - " + ventana.reproductor.trackArtist : "") : ""
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("musica") } }
            Row {   // mini visualiser: three pulsing lines
                anchors.verticalCenter: parent.verticalCenter; spacing: 5; height: 14
                Repeater { model: 3
                    Rectangle { required property int index; width: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter
                        readonly property real v: ventana.ondas && Visualizador.valores.length ? Visualizador.valores[Math.floor((index + 1) * Visualizador.valores.length / 5)] || 0 : 0
                        height: 5 + v * 9; color: Paleta.texto
                        Behavior on height { NumberAnimation { duration: 80 } } } }
            }
        }
    }

    // ── centre: time and date
    Row {
        id: centro
        anchors.centerIn: parent; spacing: 6
        Letra { text: Reloj.hora(); font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold }
        Letra { visible: Reloj.conFecha; text: "•"; color: Paleta.suave }
        Letra { visible: Reloj.conFecha; text: Reloj.fechaBarra("ddd, dd/MM"); font.features: ({ "tnum": 1 }); font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13) }
    }
    Pulsable { x: centro.x - 6; width: centro.width + 12; height: parent.height
        onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "clima") }

    // ── on the right, before the status icons: utilities and battery (the least used go away on a narrow screen)
    Row {
        id: utiles
        readonly property bool cabe: ventana.width >= 1500
        anchors.right: estado.left; anchors.rightMargin: 14; height: parent.height; spacing: 6
        Util { icono: "crop_free"; onPulsado: Captura.editar() }
        Util { icono: "videocam"; onPulsado: Irokai.ejecutar(["grabar"]) }
        Util { visible: utiles.cabe; icono: "colorize"; onPulsado: Irokai.ejecutar(["color"]) }   // copies the colour to the clipboard
        Util { icono: "content_paste"; onPulsado: Paneles.abrir("lanzador", ":") }
        Util { visible: utiles.cabe; icono: "keyboard"; onPulsado: Paneles.alternar("atajos") }
        Util { icono: Signos.micro(ventana.entradaAudio)
            onPulsado: { if (ventana.entradaAudio && ventana.entradaAudio.audio) ventana.entradaAudio.audio.muted = !ventana.entradaAudio.audio.muted } }
        Util { icono: "light_mode"; activo: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
        Util { icono: "settings"; onPulsado: Paneles.alternar("rapidos") }
        Util { visible: Signos.hayBateria; icono: Signos.volumen(ventana.salida)   // (the pill is the battery's: the volume keeps its own icon)
            onPulsado: (b) => { if (b === Qt.MiddleButton && ventana.salida && ventana.salida.audio) ventana.salida.audio.muted = !ventana.salida.audio.muted; else Paneles.abrir("rapidos", "sonido") }
            RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) } }
        Item {   // battery (or volume, without a battery) in a light pill
            visible: tB.text !== ""      // (with neither battery nor sound output it was an empty white pill)
            width: Math.max(30, filaB.implicitWidth + 12); height: 18; anchors.verticalCenter: parent.verticalCenter
            Rectangle { anchors.fill: parent; radius: 9; color: Signos.bateriaBaja ? Paleta.error : Paleta.texto }
            Row { id: filaB; anchors.centerIn: parent; spacing: 2
            IconoM { visible: Signos.hayBateria; anchors.verticalCenter: parent.verticalCenter; text: Signos.cargando ? "bolt" : Signos.bateria; tam: 12; color: Paleta.fondo }   // a bare "76" didn't say of what
            Text { id: tB; anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Paleta.fondo
                text: Signos.hayBateria ? Signos.bateriaPct : ventana.salida && ventana.salida.audio ? Math.round(ventana.salida.audio.volume * 100) : "" } }
            Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("rapidos") }
            RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) }
        }
    }

    // ── weather, right after the date (it used to float alone three quarters along)
    Row {
        id: zTiempo
        readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
        visible: hay
        x: centro.x + centro.width + 18; height: parent.height; spacing: 6
        Text { anchors.verticalCenter: parent.verticalCenter; text: parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
            font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
        Letra { text: parent.hay ? Tiempo.grados(Tiempo.datos.actual.temp, true) : "" }
    }
    Pulsable { visible: zTiempo.visible; x: zTiempo.x - 4; width: zTiempo.width + 8; height: parent.height; onClicked: Paneles.alternar("clima") }

    // ── at the end: Bluetooth, notifications, do not disturb, network and power
    Row {
        id: estado
        anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; spacing: 6
        Util { visible: Bluetooth.disponible; icono: Signos.bluetooth
            onPulsado: (b) => { if (b === Qt.RightButton) Paneles.abrir("rapidos", "bluetooth"); else Bluetooth.alternar() } }
        Util { icono: "notifications"; onPulsado: Paneles.alternar("notificaciones")
            Rectangle { visible: Notificaciones.lista.length > 0; x: 17; y: 4; width: 5; height: 5; radius: 2.5; color: Paleta.acento } }
        Util { icono: Ajustes.a.noMolestar ? "notifications_off" : "do_not_disturb_on"; activo: Ajustes.a.noMolestar
            onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
        Util { icono: Signos.red; onPulsado: Paneles.abrir("rapidos", "wifi") }
        Util { icono: "power_settings_new"; onPulsado: Paneles.alternar("sesion") }
    }
}
