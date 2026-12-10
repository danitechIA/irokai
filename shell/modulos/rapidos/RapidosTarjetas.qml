import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Cards" quick settings (rapidosCara "tarjetas"): the control centre of the "Pastillas" profile.
// Drops below the bar, against the right edge, 560 px, in the background colour. At the top a card with you (picture, name and
// uptime) with lock, power, settings and edit; below, volume and brightness side by side (thin track with a vertical
// marker); then tiles two by two with a primary box for the icon (network, Bluetooth, audio output and input,
// battery or screenshot, disk, colour picker) and at the bottom box-less toggles (caffeine, do not disturb, night light
// and dark mode), which fill with primary when on. Measurements taken from other desktops; drawing and code are our own.
Panel {
    id: panel
    nombre: "rapidos"
    desde: Ajustes.a.barraPosicion === "abajo" ? "abajo" : "arriba"
    alineacion: 1
    margen: (desde === "abajo" ? franjaAbajo : franjaArriba) + 6
    oscurecer: 0
    ancho: 560
    alto: col.implicitHeight + 32
    onAbriendo: { leerEncendido(); Red.refrescar(); Pantalla.releerBrillo(); Sistema.medirDisco() }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property var bateria: UPower.displayDevice
    readonly property bool hayBateria: !!bateria && bateria.isLaptopBattery
    property string encendido: ""
    FileView { id: uptime; path: "/proc/uptime"; printErrors: false; blockLoading: true }
    function leerEncendido() { uptime.reload(); const sg = parseFloat(uptime.text()) || 0, d = Math.floor(sg / 86400), h = Math.floor(sg % 86400 / 3600), m = Math.floor(sg % 3600 / 60)
        const partes = []; if (d) partes.push(d + (d === 1 ? " día" : " días")); if (h) partes.push(h + (h === 1 ? " hora" : " horas")); partes.push(m + (m === 1 ? " minuto" : " minutos"))
        encendido = "encendido " + partes.join(", ") }
    function gb(b) { return b >= 1e12 ? (b / 1e12).toFixed(1) + "T" : (b / 1e9).toFixed(1) + "G" }

    Rectangle { anchors.fill: parent; radius: Math.round(18 * Estilo.radio / 18); color: Paleta.fondo; border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.3) }

    component Fuente: Text { font.family: Estilo.fuente; color: Paleta.texto }
    component Boton36: Item {
        property string icono
        signal pulsado()
        implicitWidth: 36; implicitHeight: 36
        Rectangle { anchors.fill: parent; radius: Math.round(18 * Estilo.radio / 18); color: zB.containsMouse ? Paleta.capaAlta : "transparent" }
        IconoM { anchors.centerIn: parent; text: parent.icono; tam: 20; color: Paleta.texto }
        MouseArea { id: zB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.pulsado() }
    }
    // slider: icon, thin layer track, primary fill and a vertical marker
    component Fino: Item {
        id: fi
        property real valor: 0
        property string icono
        signal movido(real v)
        signal silenciar()
        implicitHeight: 36
        IconoM { id: icoF; anchors.verticalCenter: parent.verticalCenter; text: fi.icono; tam: 20; color: Paleta.acento
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fi.silenciar() } }
        Item {
            id: pista
            anchors { left: icoF.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 28
            readonly property real v: Math.max(0, Math.min(1, fi.valor))
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 14; radius: Math.round(7 * Estilo.radioPeq / 12); color: Paleta.capa }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, parent.width * pista.v - 5); height: 14; radius: Math.round(7 * Estilo.radioPeq / 12); color: Paleta.acento
                Behavior on width { NumberAnimation { duration: Estilo.rapido } } }
            Rectangle { x: Math.max(0, parent.width * pista.v - 2); anchors.verticalCenter: parent.verticalCenter; width: 4; height: 26; radius: 2; color: Paleta.acento
                Behavior on x { NumberAnimation { duration: Estilo.rapido } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onPressed: (m) => fi.movido(Math.max(0, Math.min(1, m.x / width))); onPositionChanged: (m) => { if (pressed) fi.movido(Math.max(0, Math.min(1, m.x / width))) } }
        }
    }
    // tile: primary box with the icon, title and state
    component Ficha: Rectangle {
        id: fc
        property string icono
        property string titulo
        property string estado
        signal pulsado()
        signal mas()
        implicitHeight: 62; radius: Math.round(14 * Estilo.radio / 18)
        color: zF.containsMouse ? Paleta.capaAlta : Paleta.capa
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Rectangle { id: cajaIco; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 46; height: 46; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.acento
            IconoM { anchors.centerIn: parent; text: fc.icono; tam: 22; relleno: true; color: Paleta.sobreAcento } }
        Column { anchors.left: cajaIco.right; anchors.leftMargin: 14; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Fuente { width: parent.width; elide: Text.ElideRight; text: fc.titulo; font.pixelSize: Math.round(15 * Estilo.escala) }
            Fuente { width: parent.width; elide: Text.ElideRight; text: fc.estado; visible: text !== ""; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave } }
        MouseArea { id: zF; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? fc.mas() : fc.pulsado() }
    }
    // box-less toggle: icon (and name); on = primary fill
    component Toque: Rectangle {
        id: tq
        property string icono
        property string titulo
        property bool encendido: false
        signal pulsado()
        implicitHeight: 62; radius: Math.round(14 * Estilo.radio / 18)
        color: encendido ? Paleta.acento : zT.containsMouse ? Paleta.capaAlta : Paleta.capa
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Row { anchors.verticalCenter: parent.verticalCenter; x: tq.titulo ? 24 : (parent.width - width) / 2; spacing: Math.round(14 * Estilo.aire)
            IconoM { anchors.verticalCenter: parent.verticalCenter; text: tq.icono; tam: 22; relleno: tq.encendido; color: tq.encendido ? Paleta.sobreAcento : tq.titulo ? Paleta.texto : Paleta.acento }
            Fuente { anchors.verticalCenter: parent.verticalCenter; visible: tq.titulo !== ""; text: tq.titulo; font.pixelSize: Math.round(15 * Estilo.escala); color: tq.encendido ? Paleta.sobreAcento : Paleta.texto } }
        MouseArea { id: zT; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tq.pulsado() }
    }

    ColumnLayout {
        id: col
        x: 16; y: 16; width: parent.width - 32; spacing: Math.round(10 * Estilo.aire)

        // you: picture, name, uptime and the buttons
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 72; radius: Math.round(14 * Estilo.radio / 18); color: Paleta.capa
            Item { id: cara; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52
                Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capaAlta; visible: foto.status !== Image.Ready
                    Fuente { anchors.centerIn: parent; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); font.pixelSize: Math.round(22 * Estilo.escala); color: Paleta.acento } }
                Image { id: foto; anchors.fill: parent; visible: false; asynchronous: true; sourceSize: Qt.size(104, 104); fillMode: Image.PreserveAspectCrop
                    source: Irokai.cara ? Irokai.url(Irokai.cara) : "" }
                Rectangle { id: mascara; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: foto; visible: foto.status === Image.Ready
                    maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
            Column { anchors.left: cara.right; anchors.leftMargin: 14; anchors.right: botones.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Fuente { text: Quickshell.env("USER") || "tú"; font.pixelSize: Math.round(17 * Estilo.escala) }
                Fuente { width: parent.width; elide: Text.ElideRight; text: panel.encendido; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave } }
            Row { id: botones; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Boton36 { icono: "lock"; onPulsado: { Paneles.cerrar(); Sesion.bloquear() } }
                Boton36 { icono: "power_settings_new"; onPulsado: Paneles.abrir("sesion") }
                Boton36 { icono: "settings"; onPulsado: Paneles.abrir("centro") }
                Boton36 { icono: "edit"; onPulsado: Paneles.abrir("centro", "barra") } }
        }

        // volume and brightness side by side
        RowLayout {
            Layout.fillWidth: true; Layout.leftMargin: 6; Layout.rightMargin: 6; spacing: 24
            Fino { Layout.fillWidth: true
                icono: !panel.salida || panel.salida.audio.muted ? "volume_off" : panel.salida.audio.volume > 0.5 ? "volume_up" : "volume_down"
                valor: panel.salida ? panel.salida.audio.volume : 0
                onMovido: (v) => { if (panel.salida) { panel.salida.audio.volume = v; panel.salida.audio.muted = false } }
                onSilenciar: if (panel.salida) panel.salida.audio.muted = !panel.salida.audio.muted }
            Fino { Layout.fillWidth: true; visible: Pantalla.hayBrillo; icono: "brightness_medium"; valor: Pantalla.brillo
                onMovido: (v) => Pantalla.fijarBrillo(Math.max(0.01, v)) }
        }

        // tiles two by two
        GridLayout {
            Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(10 * Estilo.aire); rowSpacing: Math.round(10 * Estilo.aire)
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: Red.tipo === "cable" ? "settings_ethernet" : Red.wifiEncendido ? "wifi" : "wifi_off"
                titulo: Red.tipo === "cable" ? "Ethernet" : Red.nombre || (Red.wifiEncendido ? "Wi-Fi" : "Wi-Fi apagado")
                estado: Red.tipo === "cable" ? "Conectado" : Red.tipo === "wifi" ? Red.senal + "%" : Red.wifiEncendido ? "Sin conectar" : "Toca para encender"
                onPulsado: Red.alternarWifi(); onMas: Paneles.abrir("centro", "red") }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"
                titulo: Bluetooth.encendido ? "Activado" : "Bluetooth apagado"
                estado: Bluetooth.conectado ? "Conectado" : Bluetooth.encendido ? "Sin dispositivos" : (Bluetooth.disponible ? "Toca para encender" : "No hay adaptador")
                onPulsado: Bluetooth.alternar(); onMas: Paneles.abrir("centro", "bluetooth") }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: !panel.salida || panel.salida.audio.muted ? "volume_off" : "volume_up"
                titulo: panel.salida ? (panel.salida.description || panel.salida.nickname || panel.salida.name) : "Sin salida"
                estado: panel.salida ? (panel.salida.audio.muted ? "Silenciado" : Math.round(panel.salida.audio.volume * 100) + "%") : ""
                onPulsado: if (panel.salida) panel.salida.audio.muted = !panel.salida.audio.muted; onMas: Paneles.abrir("centro", "sonido") }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: !panel.entrada || panel.entrada.audio.muted ? "mic_off" : "mic"
                titulo: panel.entrada ? (panel.entrada.description || panel.entrada.nickname || panel.entrada.name) : "Sin micrófono"
                estado: panel.entrada ? (panel.entrada.audio.muted ? "Silenciado" : Math.round(panel.entrada.audio.volume * 100) + "%") : ""
                onPulsado: if (panel.entrada) panel.entrada.audio.muted = !panel.entrada.audio.muted; onMas: Paneles.abrir("centro", "sonido") }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: panel.hayBateria ? (panel.bateria.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full") : "screenshot_region"
                titulo: panel.hayBateria ? "Batería" : "Captura"
                estado: panel.hayBateria ? Math.round(panel.bateria.percentage * 100) + "%" + (panel.bateria.state === UPowerDeviceState.Charging ? " • Cargando" : "") : "Elegir una zona"
                onPulsado: if (!panel.hayBateria) { Paneles.cerrar(); Captura.editar() } }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: "storage"; titulo: "/"
                estado: Sistema.discoTotal > 0 ? panel.gb(Sistema.discoUsado) + " / " + panel.gb(Sistema.discoTotal) + " (" + Math.round(Sistema.discoUsado / Sistema.discoTotal * 100) + "%)" : ""
                onPulsado: Paneles.abrir("sistema") }
            Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: "palette"; titulo: "Cuentagotas"; estado: "Elegir un color"
                onPulsado: { Paneles.cerrar(); Quickshell.execDetached(["hyprpicker", "-a", "-n"]) } }
            Toque { Layout.fillWidth: true; Layout.preferredWidth: 1
                icono: "screen_lock_portrait"; titulo: "No apagar"; encendido: Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
        }
        // bottom: wide do not disturb, night light and dark mode
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Toque { Layout.fillWidth: true; Layout.preferredWidth: 2
                icono: "do_not_disturb_on"; titulo: "No molestar"; encendido: Ajustes.a.noMolestar
                onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
            Toque { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "bedtime"; encendido: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
            Toque { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "contrast"; encendido: !Paleta.claro; onPulsado: Irokai.ejecutar(["tema", "alternar"]) }
        }
    }
}
