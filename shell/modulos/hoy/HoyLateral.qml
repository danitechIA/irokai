import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// «Hoy» lateral (hoyCara «lateral»): la barra lateral izquierda del perfil «Burbujas». Alta (de la
// barra al borde de abajo, con 5 px de aire), 430 px, del color del fondo. Arriba las pestañas Widgets / Fondos y el
// lápiz; la hora grande y la fecha; el tiempo (icono, grados, cielo y ciudad, y debajo humedad, viento y la mínima);
// la semana en una tira (hoy en el primario); la música en una tarjeta (carátula, título, artista, barra y botones);
// una fila de interruptores redondos (oscuro, no molestar, luz nocturna, no apagar · red, Bluetooth, ajustes, bloquear)
// y cuatro anillos (CPU, RAM, disco y temperatura). Medidas tomadas de mirar otros escritorios; dibujo y código propios.
Panel {
    id: panel
    nombre: "hoy"
    desde: Ajustes.a.barraPosicion === "derecha" ? "derecha" : "izquierda"
    margen: 10
    oscurecer: 0
    ancho: 430 - 10
    alto: height - franjaArriba - franjaAbajo - 10
    arribaFijo: height > 0 ? (franjaArriba + 5) / height : 0
    onAbriendo: { Sistema.medirDisco(); Pantalla.releerBrillo() }

    // pide las cifras de CPU/RAM solo mientras se ve (como el «Hoy» de siempre)
    property bool pide: false
    function pedir(si) { if (si !== pide) { Sistema.usuarios += si ? 1 : -1; pide = si } }
    onAbiertoChanged: pedir(abierto)
    Component.onCompleted: pedir(abierto)
    Component.onDestruction: pedir(false)

    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    readonly property var p: Musica.actual
    readonly property color tenida: Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.16))
    property string pestana: "widgets"
    function mmss(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function may(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
    Timer { running: panel.abierto && panel.p && panel.p.isPlaying; interval: 1000; repeat: true; onTriggered: if (panel.p) panel.p.positionChanged() }

    Rectangle { anchors.fill: parent; radius: 19; color: Paleta.fondo; border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.35) }

    component Fuente: Text { font.family: Estilo.fuente; color: Paleta.texto }
    component Pulsable: MouseArea { hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
    component Redondo: Item {      // botón redondo con un icono; «encendido» se rellena del primario
        id: r
        property string icono
        property bool encendido: false
        property int tam: 34
        signal pulsado()
        implicitWidth: tam; implicitHeight: tam
        Rectangle { anchors.fill: parent; radius: width / 2
            color: r.encendido ? Paleta.acento : zR.containsMouse ? Paleta.alfa(Paleta.texto, 0.08) : "transparent"
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        IconoM { anchors.centerIn: parent; text: r.icono; tam: Math.round(r.tam * 0.53); relleno: r.encendido; color: r.encendido ? Paleta.sobreAcento : Paleta.texto }
        Pulsable { id: zR; anchors.fill: parent; onClicked: r.pulsado() }
    }
    component Anillo: Item {       // anillo pequeño abierto abajo, con el icono y la cifra dentro
        id: a
        property real valor: 0
        property string icono
        property string cifra: Math.round(Math.max(0, Math.min(1, valor)) * 100) + "%"
        readonly property real v: Math.max(0, Math.min(1, valor))
        implicitWidth: 50; implicitHeight: 50
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Paleta.alfa(Paleta.acento, 0.18); strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 25; centerY: 25; radiusX: 22; radiusY: 22; startAngle: 120; sweepAngle: 300 } }
            ShapePath { strokeColor: Paleta.acento; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 25; centerY: 25; radiusX: 22; radiusY: 22; startAngle: 120; sweepAngle: Math.max(0.5, 300 * a.v)
                    Behavior on sweepAngle { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } } } }
        }
        Column { anchors.centerIn: parent; spacing: -2
            IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: a.icono; tam: 12; color: Paleta.suave }
            Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: a.cifra; font.pixelSize: 10; color: Paleta.suave } }
    }

    ColumnLayout {
        x: 14; y: 12; width: parent.width - 28
        spacing: Math.round(14 * Estilo.aire)

        // ── pestañas y lápiz
        RowLayout {
            Layout.fillWidth: true; spacing: 6
            Repeater {
                model: [["widgets", "widgets", "Widgets"], ["fondos", "wallpaper", "Fondos"]]
                Item {
                    required property var modelData
                    readonly property bool es: panel.pestana === modelData[0]
                    implicitWidth: filaP.implicitWidth + 24; implicitHeight: 36
                    Rectangle { anchors.fill: parent; radius: 18; color: parent.es ? panel.tenida : zP.containsMouse ? Paleta.alfa(Paleta.texto, 0.06) : "transparent" }
                    Row { id: filaP; anchors.centerIn: parent; spacing: 7
                        IconoM { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.modelData[1]; tam: 17; color: Paleta.texto }
                        Fuente { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.modelData[2]; font.pixelSize: 13 } }
                    Pulsable { id: zP; anchors.fill: parent
                        onClicked: { if (parent.modelData[0] === "fondos") Paneles.abrir("fondos"); else panel.pestana = parent.modelData[0] } }
                }
            }
            Item { Layout.fillWidth: true }
            Redondo { icono: "edit"; tam: 32; onPulsado: { Paneles.cerrar(); Widgets_.editando = true } }
        }

        // ── la hora
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 6
            Column {
                Layout.fillWidth: true; spacing: 2
                Fuente { text: Qt.formatDateTime(Reloj.fecha, "HH:mm"); font.pixelSize: 44; font.weight: Font.Normal }
                Fuente { text: panel.may(Qt.locale("es_ES").toString(Reloj.fecha, "ddd, dd/MM")); font.pixelSize: 13; color: Paleta.suave }
            }
            Redondo { Layout.alignment: Qt.AlignTop; icono: "tune"; tam: 32; onPulsado: Paneles.abrir("centro") }
        }

        // ── el tiempo
        RowLayout {
            visible: panel.hayT
            Layout.fillWidth: true; spacing: Math.round(12 * Estilo.aire)
            Text { text: panel.hayT ? Tiempo.icono(panel.t.actual.codigo, panel.t.actual.dia) : ""; font.family: Estilo.fuenteIconos; font.pixelSize: 38; color: Paleta.texto }
            Fuente { text: panel.hayT ? panel.t.actual.temp + "°C" : ""; font.pixelSize: 28 }
            Column { Layout.fillWidth: true; spacing: 0
                Fuente { text: panel.hayT ? Tiempo.texto(panel.t.actual.codigo) : ""; font.pixelSize: 13; color: Paleta.suave }
                Fuente { text: panel.hayT ? (panel.t.ciudad || "") : ""; font.pixelSize: 10; color: Paleta.suave } }
            Redondo { icono: "refresh"; tam: 30; onPulsado: Tiempo.actualizar() }
        }
        Row {
            visible: panel.hayT; spacing: 18; Layout.leftMargin: 2
            Repeater {
                model: panel.hayT ? [["humidity_percentage", panel.t.actual.humedad + "%"], ["air", panel.t.actual.viento + " km/h"],
                                     ["device_thermostat", (panel.t.dias && panel.t.dias.length ? panel.t.dias[0].min : "–") + "°C"]] : []
                Row { required property var modelData; spacing: 4
                    IconoM { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; tam: 13; color: Paleta.suave }
                    Fuente { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font.pixelSize: 11; color: Paleta.suave } }
            }
        }

        // ── la semana
        RowLayout {
            Layout.fillWidth: true; spacing: 0
            readonly property var lunes: { const d = new Date(Reloj.fecha); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() - (d.getDay() + 6) % 7); return d }
            Fuente { text: "‹"; color: Paleta.suave; font.pixelSize: 16 }
            Repeater {
                model: 7
                Column {
                    required property int index
                    readonly property var dia: { const d = new Date(parent.lunes); d.setDate(d.getDate() + index); return d }
                    readonly property bool hoy: dia.getDate() === Reloj.fecha.getDate() && dia.getMonth() === Reloj.fecha.getMonth()
                    Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: 3
                    Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: panel.may(Qt.locale("es_ES").toString(parent.dia, "ddd").slice(0, 2)); font.pixelSize: 10; color: Paleta.suave }
                    Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: parent.dia.getDate(); font.pixelSize: 14
                        font.weight: parent.hoy ? Font.Bold : Font.Normal; color: parent.hoy ? Paleta.acento : Paleta.texto }
                }
            }
            Fuente { text: "›"; color: Paleta.suave; font.pixelSize: 16 }
        }

        // ── la música
        Rectangle {
            visible: !!panel.p
            Layout.fillWidth: true; implicitHeight: 92; radius: 16; color: Paleta.capa
            RowLayout {
                anchors.fill: parent; anchors.margins: 10; spacing: Math.round(12 * Estilo.aire)
                ClippingRectangle { Layout.preferredWidth: 72; Layout.preferredHeight: 72; radius: 12; color: Paleta.capaAlta
                    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 144; source: panel.p ? (panel.p.trackArtUrl || "") : "" } }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 2
                    Fuente { Layout.fillWidth: true; elide: Text.ElideRight; text: panel.p ? (panel.p.trackTitle || "Sin título") : ""; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Fuente { Layout.fillWidth: true; elide: Text.ElideRight; text: panel.p ? (panel.p.trackArtist || "") : ""; font.pixelSize: 11; color: Paleta.suave }
                    Item { Layout.fillWidth: true; implicitHeight: 10
                        readonly property real prog: panel.p && panel.p.length > 0 ? Math.min(1, panel.p.position / panel.p.length) : 0
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 2; color: Paleta.alfa(Paleta.texto, 0.15) }
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * parent.prog; height: 3; radius: 2; color: Paleta.acento }
                        Rectangle { x: parent.width * parent.prog - 1; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 12; radius: 2; color: Paleta.acento } }
                    RowLayout { Layout.fillWidth: true; spacing: 4
                        Fuente { text: panel.mmss(panel.p ? panel.p.position : 0); font.pixelSize: 10; color: Paleta.suave }
                        Item { Layout.fillWidth: true }
                        Redondo { icono: "skip_previous"; tam: 26; onPulsado: panel.p.previous() }
                        Redondo { icono: panel.p && panel.p.isPlaying ? "pause" : "play_arrow"; tam: 30; encendido: true; onPulsado: panel.p.togglePlaying() }
                        Redondo { icono: "skip_next"; tam: 26; onPulsado: panel.p.next() }
                        Item { Layout.fillWidth: true }
                        Fuente { text: panel.mmss(panel.p ? panel.p.length : 0); font.pixelSize: 10; color: Paleta.suave } }
                }
            }
        }

        // ── interruptores
        RowLayout {
            Layout.fillWidth: true; spacing: 0
            Redondo { Layout.fillWidth: true; icono: "contrast"; encendido: !Paleta.claro; onPulsado: Irokai.ejecutar(["tema", "alternar"]) }
            Redondo { Layout.fillWidth: true; icono: "do_not_disturb_on"; encendido: Ajustes.a.noMolestar
                onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 } }
            Redondo { Layout.fillWidth: true; icono: "bedtime"; encendido: Pantalla.nocheAhora; onPulsado: Pantalla.alternarLuz() }
            Redondo { Layout.fillWidth: true; icono: "coffee"; encendido: Pantalla.cafeina; onPulsado: Pantalla.cafeina = !Pantalla.cafeina }
            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Paleta.alfa(Paleta.texto, 0.15) }
            Redondo { Layout.fillWidth: true; icono: Red.tipo === "cable" ? "lan" : Red.wifiEncendido ? "wifi" : "wifi_off"; onPulsado: Paneles.abrir("centro", "red") }
            Redondo { Layout.fillWidth: true; icono: Bluetooth.encendido ? "bluetooth" : "bluetooth_disabled"; onPulsado: Paneles.abrir("centro", "bluetooth") }
            Redondo { Layout.fillWidth: true; icono: "settings"; onPulsado: Paneles.abrir("centro") }
            Redondo { Layout.fillWidth: true; icono: "lock"; onPulsado: { Paneles.cerrar(); Sesion.bloquear() } }
        }

        // ── anillos
        RowLayout {
            Layout.fillWidth: true; spacing: 0
            Repeater {
                model: [["memory", Sistema.cpu, ""], ["developer_board", Sistema.ram, ""],
                        ["storage", Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : 0, ""],
                        ["thermostat", Math.min(1, Sistema.temperatura / 100), Math.round(Sistema.temperatura) + "°"]]
                Item { required property var modelData; Layout.fillWidth: true; implicitHeight: 50
                    Anillo { anchors.centerIn: parent; icono: parent.modelData[0]; valor: parent.modelData[1]
                        cifra: parent.modelData[2] || Math.round(Math.max(0, Math.min(1, parent.modelData[1])) * 100) + "%" } }
            }
        }
    }
}
