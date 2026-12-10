import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Island" quick settings (rapidosCara "isla"): the control centre of the "Muesca" profile. It grows out of the
// notch, top centre, attached to the frame (with "Attached panels" and "Outward corners"), 460 px, in the frame
// colour. At the top a row of icon-only tabs (Control, Music, Calendar, Weather · apps and settings). Control: the
// day ("Domingo 6", the number in primary) with scan, lock, settings and power; a card with four
// round toggles (network, Bluetooth, do not disturb, caffeine) next to the music; dark mode and night light as
// tiles (the active one primary), caffeine and screenshot; volume and brightness as two standing bars; devices and
// screen recording; and notifications in a row. Measurements taken from other desktops; drawing and code are our own.
Panel {
    id: panel
    nombre: "rapidos"
    desde: "arriba"
    alineacion: 0.5
    margen: 8
    oscurecer: 0
    ancho: 460
    alto: col.implicitHeight + 28
    onAbriendo: { Red.refrescar(); Pantalla.releerBrillo() }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var p: Musica.actual
    property string pestana: "control"
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    // the music bars only measure while visible
    readonly property bool pideBarras: abierto && pestana === "musica" && !!p
    onPideBarrasChanged: Visualizador.usuarios += pideBarras ? 1 : -1
    Component.onDestruction: if (pideBarras) Visualizador.usuarios--
    function may(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
    function mmss(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    Timer { running: panel.abierto && panel.p && panel.p.isPlaying; interval: 1000; repeat: true; onTriggered: if (panel.p) panel.p.positionChanged() }

    Tarjeta { anchors.fill: parent }

    component Fuente: Text { font.family: Estilo.fuente; color: Paleta.texto }
    component Pulsable: MouseArea { hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
    component Caja: Rectangle { radius: Math.round(14 * Estilo.radio / 18); color: Paleta.alfa(Paleta.texto, 0.06) }
    component Redondo: Item {      // round button with an icon
        id: r
        property string icono
        property bool encendido: false
        property bool lleno: false        // grey background even when off
        property int tam: 30
        signal pulsado()
        implicitWidth: tam; implicitHeight: tam
        Rectangle { anchors.fill: parent; radius: width / 2
            color: r.encendido ? Paleta.acento : zR.containsMouse ? Paleta.alfa(Paleta.texto, 0.14) : r.lleno ? Paleta.alfa(Paleta.texto, 0.08) : "transparent"
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        IconoM { anchors.centerIn: parent; text: r.icono; tam: Math.round(r.tam * 0.55); relleno: r.encendido; color: r.encendido ? Paleta.sobreAcento : Paleta.texto }
        Pulsable { id: zR; anchors.fill: parent; onClicked: r.pulsado() }
    }
    component Mini: Column {       // round toggle with its name below
        id: mi
        property string icono
        property string nombre
        property bool encendido: false
        signal pulsado()
        spacing: 3
        Redondo { anchors.horizontalCenter: parent.horizontalCenter; icono: mi.icono; encendido: mi.encendido; lleno: true; tam: 30; onPulsado: mi.pulsado() }
        Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: mi.nombre; font.pixelSize: Math.round(9 * Estilo.escala); color: mi.encendido ? Paleta.texto : Paleta.suave }
    }
    component Ficha: Rectangle {   // tile with icon and name below; on = primary
        id: fi
        property string icono
        property string nombre
        property bool encendido: false
        signal pulsado()
        implicitHeight: 46; radius: Math.round(10 * Estilo.radioPeq / 12)
        color: encendido ? Paleta.acento : zFi.containsMouse ? Paleta.alfa(Paleta.texto, 0.1) : Paleta.alfa(Paleta.texto, 0.06)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Column { anchors.centerIn: parent; spacing: 2
            IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: fi.icono; tam: 16; relleno: fi.encendido; color: fi.encendido ? Paleta.sobreAcento : Paleta.texto }
            Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: fi.nombre; font.pixelSize: Math.round(9 * Estilo.escala); color: fi.encendido ? Paleta.sobreAcento : Paleta.texto } }
        Pulsable { id: zFi; anchors.fill: parent; onClicked: fi.pulsado() }
    }
    component Pie: Item {          // standing bar (volume, brightness): fills from the bottom
        id: pie
        property real valor: 0
        property string icono
        signal movido(real v)
        implicitWidth: 26
        Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.alfa(Paleta.texto, 0.08) }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: width / 2; color: Paleta.alfa(Paleta.texto, 0.22)
            height: Math.max(width, parent.height * Math.max(0, Math.min(1, pie.valor)))
            Behavior on height { NumberAnimation { duration: Estilo.rapido } } }
        IconoM { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: pie.icono; tam: 13; color: Paleta.texto }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onPressed: (m) => pie.movido(1 - m.y / height); onPositionChanged: (m) => { if (pressed) pie.movido(Math.max(0, Math.min(1, 1 - m.y / height))) }
            onWheel: (e) => pie.movido(Math.max(0, Math.min(1, pie.valor + (e.angleDelta.y > 0 ? 0.05 : -0.05)))) }
    }
    component Larga: Rectangle {   // wide row with an icon in a circle, name and state
        id: la
        property string icono
        property string titulo
        property string estado
        property bool flecha: false
        signal pulsado()
        implicitHeight: 44; radius: Math.round(10 * Estilo.radioPeq / 12)
        color: zLa.containsMouse ? Paleta.alfa(Paleta.texto, 0.1) : Paleta.alfa(Paleta.texto, 0.06)
        Rectangle { id: icoLa; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: Math.round(13 * Estilo.radioPeq / 12); color: Paleta.alfa(Paleta.texto, 0.1)
            IconoM { anchors.centerIn: parent; text: la.icono; tam: 14; color: Paleta.texto } }
        Column { anchors.left: icoLa.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 26; anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Fuente { width: parent.width; elide: Text.ElideRight; text: la.titulo; font.pixelSize: Math.round(12 * Estilo.escala) }
            Fuente { width: parent.width; elide: Text.ElideRight; text: la.estado; font.pixelSize: Math.round(9 * Estilo.escala); color: Paleta.suave } }
        IconoM { visible: la.flecha; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: "chevron_right"; tam: 15; color: Paleta.suave }
        Pulsable { id: zLa; anchors.fill: parent; onClicked: la.pulsado() }
    }

    ColumnLayout {
        id: col
        x: 14; y: 12; width: parent.width - 28; spacing: Math.round(10 * Estilo.aire)

        // ── tabs: icons only
        RowLayout {
            Layout.fillWidth: true; spacing: 2
            Item { Layout.fillWidth: true }
            Repeater {
                model: [["control", "tune"], ["musica", "music_note"], ["calendario", "calendar_month"], ["tiempo", "cloud"]]
                Redondo { required property var modelData; tam: 28; icono: modelData[1]; lleno: panel.pestana === modelData[0]; onPulsado: panel.pestana = modelData[0] }
            }
            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 14; Layout.leftMargin: 6; Layout.rightMargin: 6; color: Paleta.alfa(Paleta.texto, 0.2) }
            Redondo { tam: 28; icono: "apps"; onPulsado: Paneles.abrir("lanzador") }
            Redondo { tam: 28; icono: "notifications"; onPulsado: Paneles.abrir("notificaciones") }
            Redondo { tam: 28; icono: "settings"; onPulsado: Paneles.abrir("centro") }
            Item { Layout.fillWidth: true }
        }

        // ── Control
        ColumnLayout {
            visible: panel.pestana === "control"
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            RowLayout {
                Layout.fillWidth: true
                Column { Layout.fillWidth: true; spacing: 0
                    Row { spacing: 5
                        Fuente { text: panel.may(Qt.locale("es_ES").toString(Reloj.fecha, "dddd")); font.pixelSize: Math.round(16 * Estilo.escala); font.weight: Font.DemiBold }
                        Fuente { text: Reloj.fecha.getDate(); font.pixelSize: Math.round(16 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.acento } }
                    Fuente { text: panel.may(Qt.locale("es_ES").toString(Reloj.fecha, "MMMM yyyy")); font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.suave } }
                Redondo { icono: "qr_code_scanner"; onPulsado: { Paneles.cerrar(); Captura.editar() } }
                Redondo { icono: "lock"; onPulsado: { Paneles.cerrar(); Sesion.bloquear() } }
                Redondo { icono: "settings"; onPulsado: Paneles.abrir("centro") }
                Redondo { icono: "power_settings_new"; onPulsado: Paneles.abrir("sesion") }
            }
            GridLayout {
                Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(8 * Estilo.aire); rowSpacing: Math.round(8 * Estilo.aire)
                // the four round toggles
                Caja {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92
                    Grid { anchors.centerIn: parent; columns: 2; columnSpacing: 30; rowSpacing: 6
                        Mini { icono: Red.tipo === "cable" ? "lan" : Red.wifiEncendido ? "wifi" : "wifi_off"; nombre: Red.tipo === "cable" ? "Ethernet" : "Wi-Fi"
                            encendido: Red.tipo !== "ninguna"; onPulsado: Red.tipo === "cable" ? Paneles.abrir("centro", "red") : Red.alternarWifi() }
                        Mini { icono: Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"; nombre: "Bluetooth"; encendido: Bluetooth.encendido; onPulsado: Bluetooth.alternar() }
                        Mini { icono: "dark_mode"; nombre: "No molestar"; encendido: Ajustes.a.noMolestar
                            onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
                        Mini { icono: "coffee"; nombre: "No apagar"; encendido: Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina } }
                }
                // music
                Caja {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92
                    Fuente { anchors.centerIn: parent; visible: !panel.p; text: "No suena nada"; font.pixelSize: Math.round(11 * Estilo.escala); color: Paleta.suave }
                    Item { anchors.fill: parent; anchors.margins: 8; visible: !!panel.p
                        ClippingRectangle { id: portada; width: 50; height: 50; radius: Math.round(8 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 100; source: panel.p ? (panel.p.trackArtUrl || "") : "" } }
                        Column { anchors.left: portada.right; anchors.leftMargin: 8; anchors.right: parent.right; y: 4; spacing: 1
                            Fuente { width: parent.width; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap; text: panel.p ? (panel.p.trackTitle || "Sin título") : ""; font.pixelSize: Math.round(12 * Estilo.escala) }
                            Fuente { width: parent.width; elide: Text.ElideRight; text: panel.p ? (panel.p.trackArtist || "") : ""; font.pixelSize: Math.round(9 * Estilo.escala); color: Paleta.suave } }
                        Row { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: Math.round(14 * Estilo.aire)
                            Redondo { tam: 22; icono: "fast_rewind"; onPulsado: panel.p.previous() }
                            Redondo { tam: 22; icono: panel.p && panel.p.isPlaying ? "pause" : "play_arrow"; onPulsado: panel.p.togglePlaying() }
                            Redondo { tam: 22; icono: "fast_forward"; onPulsado: panel.p.next() } } }
                }
                // tiles and the two standing bars
                GridLayout {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; columns: 2; columnSpacing: 6; rowSpacing: 6
                    Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 54; icono: "contrast"; nombre: Paleta.claro ? "Claro" : "Oscuro"; encendido: !Paleta.claro
                        onPulsado: Irokai.ejecutar(["tema", "alternar"]) }
                    Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 54; icono: "bedtime"; nombre: "Luz nocturna"; encendido: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
                    Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "coffee"; nombre: "Despierto"; encendido: Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
                    Ficha { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "screenshot_region"; nombre: "Captura"; onPulsado: { Paneles.cerrar(); Captura.editar() } }
                }
                Item {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true
                    Row { anchors.centerIn: parent; height: parent.height; spacing: Math.round(10 * Estilo.aire)
                        Pie { height: parent.height; visible: Pantalla.hayBrillo; icono: "light_mode"; valor: Pantalla.brillo; onMovido: (v) => Pantalla.fijarBrillo(Math.max(0.01, v)) }
                        Pie { height: parent.height; icono: !panel.salida || panel.salida.audio.muted ? "volume_off" : "volume_up"; valor: panel.salida ? panel.salida.audio.volume : 0
                            onMovido: (v) => { if (panel.salida) { panel.salida.audio.volume = v; panel.salida.audio.muted = false } } } }
                }
                Larga { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "devices"; titulo: "Dispositivos"; flecha: true
                    estado: { const d = Bluetooth.dispositivos.filter(x => x.connected); return d.length ? d.map(x => x.name).join(", ") : Bluetooth.encendido ? "Ninguno conectado" : "Bluetooth apagado" }
                    onPulsado: Paneles.abrir("centro", "bluetooth") }
                Larga { Layout.fillWidth: true; Layout.preferredWidth: 1; icono: "radio_button_checked"; titulo: "Grabar la pantalla"; estado: "Con sonido"
                    onPulsado: { Paneles.cerrar(); Irokai.ejecutar(["grabar"]) } }
            }
            Larga { Layout.fillWidth: true; icono: "notifications"; titulo: "Avisos"; flecha: true
                estado: Notificaciones.lista.length ? Notificaciones.lista.length + (Notificaciones.lista.length === 1 ? " aviso" : " avisos") : "Todo al día"
                onPulsado: Paneles.abrir("notificaciones") }
        }

        // ── Music
        ColumnLayout {
            visible: panel.pestana === "musica"
            Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Fuente { visible: !panel.p; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 20; Layout.bottomMargin: 20; text: "No suena nada"; color: Paleta.suave }
            RowLayout {
                visible: !!panel.p; Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
                ClippingRectangle { Layout.preferredWidth: 72; Layout.preferredHeight: 72; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 144; source: panel.p ? (panel.p.trackArtUrl || "") : "" } }
                Column { Layout.fillWidth: true; spacing: 3
                    Fuente { width: parent.width; elide: Text.ElideRight; text: panel.p ? (panel.p.trackTitle || "Sin título") : ""; font.pixelSize: Math.round(16 * Estilo.escala); font.weight: Font.DemiBold }
                    Fuente { width: parent.width; elide: Text.ElideRight; text: panel.p ? (panel.p.trackArtist || "") : ""; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave }
                    Row { spacing: 2; height: 12   // the bars
                        Repeater { model: 5
                            Rectangle { required property int index
                                readonly property real v: Visualizador.valores.length ? Visualizador.valores[index * 8 + 4] || 0 : 0
                                anchors.bottom: parent.bottom; width: 2; radius: 1; color: Paleta.acento
                                height: panel.p && panel.p.isPlaying ? 3 + 9 * v : [4, 8, 11, 7, 5][index] } }
                    } }
            }
            RowLayout {
                visible: !!panel.p; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Fuente { text: panel.mmss(panel.p ? panel.p.position : 0); font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.suave }
                Item { Layout.fillWidth: true; implicitHeight: 14
                    readonly property real prog: panel.p && panel.p.length > 0 ? Math.min(1, panel.p.position / panel.p.length) : 0
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Paleta.alfa(Paleta.texto, 0.15) }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * parent.prog; height: 4; radius: 2; color: Paleta.texto }
                    Rectangle { x: parent.width * parent.prog - 6; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.texto }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: (m) => { if (panel.p && panel.p.canSeek) panel.p.position = panel.p.length * m.x / width } } }
                Fuente { text: "-" + panel.mmss(panel.p ? panel.p.length - panel.p.position : 0); font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.suave }
            }
            Row {
                visible: !!panel.p; Layout.alignment: Qt.AlignHCenter; spacing: 16
                Redondo { anchors.verticalCenter: parent.verticalCenter; icono: "shuffle"; encendido: panel.p ? panel.p.shuffle : false; onPulsado: if (panel.p && panel.p.shuffleSupported) panel.p.shuffle = !panel.p.shuffle }
                Redondo { anchors.verticalCenter: parent.verticalCenter; icono: "skip_previous"; lleno: true; onPulsado: panel.p.previous() }
                Redondo { anchors.verticalCenter: parent.verticalCenter; tam: 40; icono: panel.p && panel.p.isPlaying ? "pause" : "play_arrow"; lleno: true; onPulsado: panel.p.togglePlaying() }
                Redondo { anchors.verticalCenter: parent.verticalCenter; icono: "skip_next"; lleno: true; onPulsado: panel.p.next() }
                Redondo { anchors.verticalCenter: parent.verticalCenter; icono: "repeat"; onPulsado: Paneles.abrir("musica") }
            }
        }

        // ── Calendar
        Calendario {
            visible: panel.pestana === "calendario"
            Layout.fillWidth: true
            acento: Paleta.acento
        }

        // ── Weather
        ColumnLayout {
            visible: panel.pestana === "tiempo"
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Fuente { visible: !panel.hayT; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 20; Layout.bottomMargin: 20; text: Tiempo.error || "Sin datos del tiempo"; color: Paleta.suave }
            RowLayout {
                visible: panel.hayT; Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
                Text { text: panel.hayT ? Tiempo.icono(panel.t.actual.codigo, panel.t.actual.dia) : ""; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(40 * Estilo.escala); color: Paleta.acento }
                Column { Layout.fillWidth: true
                    Fuente { text: panel.hayT ? panel.t.ciudad || "" : ""; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave }
                    Fuente { text: panel.hayT ? panel.t.actual.temp + "°" : ""; font.pixelSize: Math.round(34 * Estilo.escala); font.weight: Font.DemiBold }
                    Fuente { text: panel.hayT ? Tiempo.texto(panel.t.actual.codigo) : ""; font.pixelSize: Math.round(12 * Estilo.escala) } }
            }
            Repeater {
                model: panel.hayT ? panel.t.dias.slice(0, 5) : []
                RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                    Fuente { Layout.preferredWidth: 80; text: index === 0 ? "Hoy" : panel.may(Qt.locale("es_ES").toString(new Date(modelData.fecha + "T12:00:00"), "dddd")); font.pixelSize: Math.round(12 * Estilo.escala) }
                    Text { text: Tiempo.icono(modelData.codigo, true); font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.texto }
                    Item { Layout.fillWidth: true }
                    Fuente { text: modelData.min + "°"; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave }
                    Fuente { text: modelData.max + "°"; font.pixelSize: Math.round(12 * Estilo.escala) }
                }
            }
        }
    }
}
