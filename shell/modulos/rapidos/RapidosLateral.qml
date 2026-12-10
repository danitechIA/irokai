import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../notificaciones"

// "Side" quick settings (rapidosCara "lateral"): the right side panel of the "Grupos" profile. Tall (from the
// bar to the bottom edge, with 5 px of air), 460 px, in the background colour: uptime in a pill at the top and
// the buttons (edit, reload, settings, power); thick brightness and volume sliders; toggles as
// pills (large ones with name and state, small round ones; active ones fill with primary); the notification
// list with the count at the bottom; and at the bottom a 350 px block with vertical tabs (Calendar, Weather).
// Measurements taken from other desktops; drawing and code are our own.
Panel {
    id: panel
    nombre: "rapidos"
    desde: "derecha"
    margen: 10                         // 5 px from the edge, like Hyprland's gaps in "Grupos"
    oscurecer: 0
    ancho: 460 - 10
    alto: height - franjaArriba - franjaAbajo - 10
    arribaFijo: height > 0 ? (franjaArriba + 5) / height : 0
    onAbriendo: { leerActivo(); Red.refrescar(); Pantalla.releerBrillo() }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var salida: Pipewire.defaultAudioSink
    property string activo: ""
    FileView { id: uptime; path: "/proc/uptime"; printErrors: false; blockLoading: true }   // (right away: otherwise "0 min")
    function leerActivo() { uptime.reload(); const sg = parseFloat(uptime.text()) || 0, h = Math.floor(sg / 3600), m = Math.floor(sg % 3600 / 60)
        activo = (h ? h + " h " : "") + m + " min" }
    property string pestana: "calendario"
    // the secondary container blends into the layer on many palettes: the selected tab gets a primary veil
    readonly property color marcado: Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.3))

    Rectangle { anchors.fill: parent; radius: Math.round(19 * Estilo.radio / 18); color: Paleta.fondo; border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.35) }

    component Redondo: Item {      // 36 px round button with an icon
        property string icono
        signal pulsado()
        implicitWidth: 36; implicitHeight: 36
        Rectangle { anchors.fill: parent; radius: Math.round(18 * Estilo.radio / 18); color: zR.containsMouse ? Paleta.capaAlta : "transparent" }
        IconoM { anchors.centerIn: parent; text: parent.icono; tam: 20; color: Paleta.texto }
        MouseArea { id: zR; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.pulsado() }
    }
    // thick slider: layer track, primary fill, an icon at each end
    component Grueso: Item {
        id: g
        property real valor: 0
        property string icono
        signal movido(real v)
        implicitHeight: 32
        Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.secundarioCaja }
        Rectangle { width: Math.max(height, parent.width * Math.max(0, Math.min(1, g.valor))); height: parent.height; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.acento
            Behavior on width { NumberAnimation { duration: Estilo.rapido } } }
        Rectangle { x: Math.max(4, parent.width * Math.max(0, Math.min(1, g.valor)) + 3); anchors.verticalCenter: parent.verticalCenter; width: 3; height: parent.height + 8; radius: 2; color: Paleta.acento }
        IconoM { x: 10; anchors.verticalCenter: parent.verticalCenter; text: g.icono; tam: 18; color: Paleta.sobreAcento }
        IconoM { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: g.icono; tam: 18; color: Paleta.sobreSecundarioCaja
            visible: g.valor < 0.9 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onPressed: (m) => g.movido(m.x / width); onPositionChanged: (m) => { if (pressed) g.movido(Math.max(0, Math.min(1, m.x / width))) } }
    }
    // pill toggle: large (with name and state) or round
    component Pildora: Item {
        id: p
        property string icono
        property string titulo
        property string estado
        property bool encendido: false
        property bool grande: true
        signal pulsado()
        signal mas()
        implicitHeight: 56
        Rectangle { anchors.fill: parent; radius: p.grande && !p.encendido ? 18 : height / 2
            color: p.encendido ? Paleta.acento : p.grande ? Paleta.capa : Paleta.capa
            Behavior on color { ColorAnimation { duration: Estilo.rapido } }
            Behavior on radius { NumberAnimation { duration: Estilo.rapido } } }
        Rectangle { visible: p.grande; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: Math.round(20 * Estilo.radio / 18)
            color: p.encendido ? Paleta.alfa(Paleta.sobreAcento, 0.12) : Paleta.capaAlta }
        IconoM { x: p.grande ? 8 + 20 - width / 2 : (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter
            text: p.icono; tam: 22; relleno: p.encendido; color: p.encendido ? Paleta.sobreAcento : Paleta.texto }
        Column { visible: p.grande; x: 56; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter
            Text { width: parent.width; elide: Text.ElideRight; text: p.titulo; font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Estilo.escala); font.weight: Font.Medium; color: p.encendido ? Paleta.sobreAcento : Paleta.texto }
            Text { width: parent.width; elide: Text.ElideRight; text: p.estado; visible: text !== ""; font.family: Estilo.fuente; font.pixelSize: Math.round(12 * Estilo.escala); color: p.encendido ? Paleta.alfa(Paleta.sobreAcento, 0.8) : Paleta.suave } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? p.mas() : p.pulsado() }
    }

    ColumnLayout {
        id: columna
        anchors.fill: parent; anchors.margins: 10; spacing: Math.round(10 * Estilo.aire)

        // header: uptime and buttons
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 5
            Rectangle {
                implicitWidth: filaUp.implicitWidth + 24; implicitHeight: filaUp.implicitHeight + 8; radius: height / 2; color: Paleta.capa
                Row { id: filaUp; anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                    IconoM { text: "landscape"; tam: 20; relleno: true; color: Paleta.texto; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Encendido " + panel.activo; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.texto; anchors.verticalCenter: parent.verticalCenter } }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: filaBot.implicitWidth + 8; implicitHeight: 44; radius: Math.round(22 * Estilo.radio / 18); color: Paleta.capa
                Row { id: filaBot; anchors.centerIn: parent; spacing: 2
                    Redondo { icono: "edit"; onPulsado: Paneles.abrir("centro") }
                    Redondo { icono: "restart_alt"; onPulsado: { Paneles.cerrar(); Quickshell.reload(false) } }
                    Redondo { icono: "settings"; onPulsado: Paneles.abrir("centro") }
                    Redondo { icono: "power_settings_new"; onPulsado: Paneles.abrir("sesion") } }
            }
        }

        // sliders
        Rectangle {
            Layout.fillWidth: true; implicitHeight: colDes.implicitHeight + 20; radius: Math.round(17 * Estilo.radio / 18); color: Paleta.capa
            Column { id: colDes; x: 10; y: 10; width: parent.width - 20; spacing: Math.round(10 * Estilo.aire)
                Grueso { width: parent.width; visible: Pantalla.hayBrillo; icono: "light_mode"; valor: Pantalla.brillo; onMovido: (v) => Pantalla.fijarBrillo(Math.max(0.01, v)) }
                Grueso { width: parent.width; icono: !panel.salida || panel.salida.audio.muted ? "volume_off" : "volume_up"; valor: panel.salida ? panel.salida.audio.volume : 0
                    onMovido: (v) => { if (panel.salida) { panel.salida.audio.volume = v; panel.salida.audio.muted = false } } } }
        }

        // toggles: two rows of 4 slots (large ones take 2)
        Grid {
            id: rejilla
            Layout.fillWidth: true; columns: 3; spacing: 6
            // six half-columns: large = 2u+6, round = u. Based on the COLUMN's width, not its own: with "width" the children's
            // width fed the grid's implicit size and the layout changed it again → an endless loop that froze the
            // whole desktop when the panel opened
            readonly property real u: (columna.width - 6 * 5) / 6
            readonly property real grandeW: u * 2 + 6
            readonly property real chicoW: u
            Pildora { width: rejilla.grandeW; grande: true; icono: Red.tipo === "cable" ? "lan" : "wifi"; titulo: Red.tipo === "cable" ? "Red" : "Wi-Fi"
                encendido: Red.tipo !== "ninguna" || Red.wifiEncendido; estado: Red.tipo === "cable" ? "Cable" : Red.nombre || (Red.wifiEncendido ? "Sin conectar" : "Apagado")
                onPulsado: Red.alternarWifi() }
            Pildora { width: rejilla.grandeW; grande: true; icono: "bluetooth"; titulo: "Bluetooth"; encendido: Bluetooth.encendido
                estado: Bluetooth.conectado ? "Conectado" : Bluetooth.encendido ? "Sin conectar" : "Apagado"; onPulsado: Bluetooth.alternar() }
            Pildora { width: rejilla.grandeW; grande: true; icono: "do_not_disturb_on"; titulo: "No molestar"; encendido: Ajustes.a.noMolestar
                estado: Ajustes.a.noMolestar ? "Activado" : "Desactivado"; onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
        }
        Row {
            Layout.fillWidth: true; spacing: 6
            readonly property real w: (columna.width - 6 * 5) / 6     // (same: never from its own width)
            Pildora { width: parent.w; grande: false; icono: "nightlight"; encendido: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
            Pildora { width: parent.w; grande: false; icono: "coffee"; encendido: Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
            Pildora { width: parent.w; grande: false; icono: "sports_esports"; encendido: false; onPulsado: Irokai.ejecutar(["modo", "alternar-juego"]) }
            Pildora { width: parent.w; grande: false; icono: "screenshot_region"; onPulsado: { Paneles.cerrar(); Captura.editar() } }
            Pildora { width: parent.w; grande: false; icono: "colorize"; onPulsado: { Paneles.cerrar(); Quickshell.execDetached(["hyprpicker", "-a", "-n"]) } }
            Pildora { width: parent.w; grande: false; icono: Paleta.claro ? "light_mode" : "dark_mode"; encendido: !Paleta.claro; onPulsado: Irokai.ejecutar(["tema", "alternar"]) }
        }

        // notifications
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            ListView {
                id: listaAvisos
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: pieAvisos.top; bottomMargin: 6 }
                clip: true; spacing: 6; model: Notificaciones.lista
                delegate: Aviso { required property var modelData; width: listaAvisos.width; n: modelData; onCerrar: Notificaciones.quitar(modelData.id) }
            }
            Column {
                visible: Notificaciones.lista.length === 0; anchors.centerIn: listaAvisos; spacing: 6
                IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: "notifications_active"; tam: 48; color: Paleta.alfa(Paleta.texto, 0.25) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Sin avisos"; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.alfa(Paleta.texto, 0.35) }
            }
            Item {
                id: pieAvisos; anchors.bottom: parent.bottom; width: parent.width; height: 36
                Rectangle { anchors.fill: parent; radius: Math.round(18 * Estilo.radio / 18); color: "transparent" }
                Redondo { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; icono: Ajustes.a.noMolestar ? "notifications_paused" : "notifications_active"
                    onPulsado: Ajustes.a.noMolestar = !Ajustes.a.noMolestar }
                Text { anchors.centerIn: parent; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.texto
                    text: Notificaciones.lista.length === 1 ? "1 aviso" : Notificaciones.lista.length + " avisos" }
                Redondo { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icono: "clear_all"; onPulsado: Notificaciones.limpiar() }
            }
        }

        // bottom: vertical tabs and their content (350 px)
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 350; radius: Math.round(17 * Estilo.radio / 18); color: Paleta.capa
            Column {
                id: pestanas; x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(12 * Estilo.aire)
                Repeater {
                    model: [["calendario", "calendar_month", "Calendario"], ["tiempo", "partly_cloudy_day", "Tiempo"], ["musica", "music_note", "Música"]]
                    Column {
                        required property var modelData
                        readonly property bool es: panel.pestana === modelData[0]
                        spacing: 2; width: 62
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 56; height: 32; radius: Math.round(16 * Estilo.radio / 18)
                            color: parent.es ? panel.marcado : "transparent"
                            IconoM { anchors.centerIn: parent; text: modelData[1]; tam: 20; relleno: parent.parent.es; color: Paleta.texto } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[2]; font.family: Estilo.fuente; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.texto }
                        TapHandler { onTapped: panel.pestana = modelData[0] }      // (anchors.fill doesn't work inside a Column)
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
            Item {
                anchors { left: pestanas.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 12 }
                Calendario { visible: panel.pestana === "calendario"; anchors.centerIn: parent; width: parent.width; acento: Paleta.acento }
                Column {
                    visible: panel.pestana === "tiempo"; anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                    readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : "󰖐"; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(64 * Estilo.escala); color: Paleta.acento }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.hay ? Tiempo.datos.actual.temp + "°C" : "—"; font.family: Estilo.fuente; font.pixelSize: Math.round(34 * Estilo.escala); color: Paleta.texto }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.hay ? Tiempo.texto(Tiempo.datos.actual.codigo) : "Sin datos"; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.suave }
                }
                Column {
                    readonly property var r: Musica.actual
                    visible: panel.pestana === "musica"; anchors.centerIn: parent; width: parent.width; spacing: Math.round(10 * Estilo.aire)
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: parent.r ? parent.r.trackTitle : "Sin música"; font.family: Estilo.fuente; font.pixelSize: Math.round(17 * Estilo.escala); color: Paleta.texto }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: parent.r ? parent.r.trackArtist : ""; font.family: Estilo.fuente; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave }
                    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(8 * Estilo.aire); visible: !!parent.r
                        Redondo { icono: "skip_previous"; onPulsado: Musica.actual.previous() }
                        Redondo { icono: Musica.actual && Musica.actual.isPlaying ? "pause" : "play_arrow"; onPulsado: Musica.actual.togglePlaying() }
                        Redondo { icono: "skip_next"; onPulsado: Musica.actual.next() } }
                }
            }
        }
    }
}
