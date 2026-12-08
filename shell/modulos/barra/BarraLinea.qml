import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Barra «línea» (barraCara «linea», arriba o abajo): la del perfil «Anillos». Una tira fina y translúcida a todo
// el ancho, con las barras de la música asomando por el borde. A la izquierda el sello y el nombre de la app activa,
// cuatro cifras en anillitos (CPU, memoria, temperatura y escritorio) y lo que suena con un mini visualizador y el
// botón de pausa en un círculo del primario; en el centro «11:47 • mar, 24/11» (abre el calendario con el tiempo) y a
// su derecha las utilidades (captura, grabar, color, portapapeles, teclado, micro, luz, ajustes) y la batería en una
// pastilla; luego el tiempo y, al final, Bluetooth, avisos, no molestar, red y apagar. Medidas tomadas de mirar el
// escritorio de «Anillos» (otro compositor, GPL): dibujo y código propios.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property bool abajo: aj.barraPosicion === "abajo"
    readonly property int alto: aj.barraAlto
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entradaAudio: Pipewire.defaultAudioSource
    readonly property var reproductor: Musica.actual
    readonly property string letra: Estilo.fuente
    readonly property bool ondas: Rendimiento.efectos && !!reproductor && reproductor.isPlaying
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
    Component.onDestruction: { Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana); if (ventana.pideBarras) Visualizador.usuarios-- }
    // las barras del borde y el mini visualizador solo piden el cava mientras suena algo
    readonly property bool pideBarras: ondas
    onPideBarrasChanged: { Visualizador.usuarios += pideBarras ? 1 : -1; if (pideBarras) Visualizador.pedir(96) }

    Rectangle {
        anchors.fill: parent
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.55, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
    }
    // las barras de la música, finas, asomando por el borde de fuera (como un hilo que late)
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
    // icono suelto de las utilidades: Material, 17 px; un círculo claro al pasar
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
    // cifra en un anillito: el anillo se llena con la fracción, dentro un icono pequeño; la cifra va al lado
    component Cifra: Item {
        id: cf
        property string icono: ""
        property real fraccion: 0
        property string texto: ""
        width: anillo.width + 6 + t.implicitWidth; height: 20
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
        Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("sistema") }
    }

    // ── izquierda: sello, app, cifras y lo que suena
    Row {
        x: 12; height: parent.height; spacing: 18
        Row {
            height: parent.height; spacing: 8
            Item { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                Text { anchors.centerIn: parent; text: "󰣇"; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(17 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
                Pulsable { anchors.fill: parent; onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "lanzador" : "hoy") } }
            Letra {
                readonly property var v: Hyprland.activeToplevel
                readonly property string clase: !v ? "" : (v.wayland && v.wayland.appId) || (v.lastIpcObject ? (v.lastIpcObject.class || "") : "")
                text: clase || "Escritorio"; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                width: Math.min(implicitWidth, 120); elide: Text.ElideRight }
        }
        Row {
            height: parent.height; spacing: 14
            Cifra { icono: "memory"; fraccion: Sistema.cpu; texto: Math.round(Sistema.cpu * 100) }
            Cifra { icono: "thermostat"; fraccion: Sistema.temperatura / 100; texto: Math.round(Sistema.temperatura) }
            Cifra { icono: "memory_alt"; fraccion: Sistema.ram; texto: Math.round(Sistema.ram * 100) }
            Cifra { readonly property int e: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
                icono: "grid_view"; fraccion: e / 10; texto: e }
        }
        Row {   // lo que suena
            visible: !!ventana.reproductor
            height: parent.height; spacing: 10
            Item { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 10; color: Paleta.alfa(Paleta.acento, 0.25) }
                IconoM { anchors.centerIn: parent; tam: 13; relleno: true; color: Paleta.texto
                    text: ventana.reproductor && ventana.reproductor.isPlaying ? "pause" : "play_arrow" } }
            Letra { width: Math.min(implicitWidth, 200); elide: Text.ElideRight
                text: ventana.reproductor ? (ventana.reproductor.trackTitle || "") + (ventana.reproductor.trackArtist ? " - " + ventana.reproductor.trackArtist : "") : ""
                Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("musica") } }
            Row {   // mini visualizador: tres rayitas que laten
                anchors.verticalCenter: parent.verticalCenter; spacing: 5; height: 14
                Repeater { model: 3
                    Rectangle { required property int index; width: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter
                        readonly property real v: ventana.ondas && Visualizador.valores.length ? Visualizador.valores[Math.floor((index + 1) * Visualizador.valores.length / 5)] || 0 : 0
                        height: 5 + v * 9; color: Paleta.texto
                        Behavior on height { NumberAnimation { duration: 80 } } } }
            }
            Item { width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 11; color: Paleta.acento }
                Row { anchors.centerIn: parent; spacing: 2
                    Repeater { model: 3; Rectangle { width: 1.6; height: 8; radius: 1; color: Paleta.sobreAcento } } }
                Pulsable { anchors.fill: parent; onClicked: (m) => { if (m.button === Qt.RightButton) ventana.reproductor.next(); else ventana.reproductor.togglePlaying() } } }
        }
    }

    // ── centro: la hora y la fecha
    Row {
        id: centro
        anchors.centerIn: parent; spacing: 6
        Letra { text: Reloj.hora(); font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold }
        Letra { visible: Ajustes.a.barraFecha !== ""; text: "•"; color: Paleta.suave }
        Letra { visible: Ajustes.a.barraFecha !== ""; text: Reloj.fechaBarra("ddd, dd/MM", false); font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13) }
    }
    Pulsable { x: centro.x - 6; width: centro.width + 12; height: parent.height
        onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : "clima") }

    // ── a la derecha de la hora: utilidades y batería
    Row {
        x: centro.x + centro.width + 22; height: parent.height; spacing: 6
        Util { icono: "crop_free"; onPulsado: Captura.editar() }
        Util { icono: "videocam"; onPulsado: Irokai.ejecutar(["grabar"]) }
        Util { icono: "colorize"; onPulsado: Quickshell.execDetached(["hyprpicker", "-a"]) }   // copia el color al portapapeles
        Util { icono: "edit_note"; onPulsado: Paneles.abrir("lanzador", ":") }
        Util { icono: "keyboard"; onPulsado: Paneles.alternar("atajos") }
        Util { icono: ventana.entradaAudio && ventana.entradaAudio.audio.muted ? "mic_off" : "mic"
            onPulsado: { if (ventana.entradaAudio) ventana.entradaAudio.audio.muted = !ventana.entradaAudio.audio.muted } }
        Util { icono: "light_mode"; activo: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
        Util { icono: "settings"; onPulsado: Paneles.alternar("rapidos") }
        Item {   // batería (o volumen, si no hay batería) en una pastilla clara
            readonly property var b: UPower.displayDevice
            readonly property bool hay: !!b && b.isLaptopBattery
            width: Math.max(30, tB.implicitWidth + 12); height: 18; anchors.verticalCenter: parent.verticalCenter
            Rectangle { anchors.fill: parent; radius: 9; color: Paleta.texto }
            Text { id: tB; anchors.centerIn: parent; font.family: ventana.letra; font.pixelSize: Math.round(11 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Paleta.fondo
                text: parent.hay ? Math.round(parent.b.percentage * 100) : ventana.salida ? Math.round(ventana.salida.audio.volume * 100) : "" }
            Pulsable { anchors.fill: parent; onClicked: Paneles.alternar("rapidos") }
            WheelHandler { onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
        }
    }

    // ── el tiempo, a tres cuartos
    Row {
        id: zTiempo
        readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
        visible: hay
        x: Math.round(ventana.width * 0.75) - width / 2; height: parent.height; spacing: 6
        Text { anchors.verticalCenter: parent.verticalCenter; text: parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""
            font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }
        Letra { text: parent.hay ? Tiempo.datos.actual.temp + "°C" : "" }
    }
    Pulsable { visible: zTiempo.visible; x: zTiempo.x - 4; width: zTiempo.width + 8; height: parent.height; onClicked: Paneles.alternar("clima") }

    // ── al final: Bluetooth, avisos, no molestar, red y apagar
    Row {
        anchors.right: parent.right; anchors.rightMargin: 10; height: parent.height; spacing: 6
        Util { visible: Bluetooth.disponible; icono: Bluetooth.conectado ? "bluetooth_connected" : Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
            onPulsado: (b) => { if (b === Qt.RightButton) Paneles.abrir("rapidos", "bluetooth"); else Bluetooth.alternar() } }
        Util { icono: "notifications"; onPulsado: Paneles.alternar("notificaciones")
            Rectangle { visible: Notificaciones.lista.length > 0; x: 17; y: 4; width: 5; height: 5; radius: 2.5; color: Paleta.acento } }
        Util { icono: Ajustes.a.noMolestar ? "notifications_off" : "do_not_disturb_on"; activo: Ajustes.a.noMolestar
            onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
        Util { icono: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? "wifi" : "wifi_off"; onPulsado: Paneles.abrir("rapidos", "wifi") }
        Util { icono: "power_settings_new"; onPulsado: Paneles.alternar("sesion") }
    }
}
