import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../../compositor"

// "Hoy" as a dashboard (hoyCara "dash"), used by the "Pastillas" profile: four tabs with the icon
// above the name and a line under the selected one (Summary, Music, Weather, Settings). "Summary" lays out layer cards
// (radius 12, 12 px gaps): the big stacked clock, vertical CPU/temperature/RAM bars, the weather, you with
// uptime, the month calendar and the music in a column. "Weather" lists the next 7 days in rows.
// Measurements taken from other desktops; drawing and code are our own.
Item {
    id: raiz
    implicitWidth: 780
    implicitHeight: pestanas.height + 12 + pila.height
    readonly property int altoHora: Math.round(205 * Math.max(1, Estilo.escala))      // the clock's box; the row beside it grows with it
    property int pestana: 0
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    readonly property var p: Musica.actual
    readonly property date f: Reloj.fecha
    readonly property int hueco: 12
    readonly property var es: Idioma.locale

    property string encendido: ""
    FileView { id: uptime; path: "/proc/uptime"; printErrors: false; blockLoading: true }
    function leerEncendido() { uptime.reload(); const sg = parseFloat(uptime.text()) || 0, d = Math.floor(sg / 86400), h = Math.floor(sg % 86400 / 3600), m = Math.floor(sg % 3600 / 60)
        const partes = []; if (d) partes.push(d + (d === 1 ? Idioma.t(" día") : Idioma.t(" días"))); if (h) partes.push(h + (h === 1 ? Idioma.t(" hora") : Idioma.t(" horas"))); partes.push(m + (m === 1 ? Idioma.t(" minuto") : Idioma.t(" minutos")))
        encendido = Idioma.t("encendido ") + partes.join(", ") }
    Timer { running: raiz.visible; interval: 60000; repeat: true; triggeredOnStart: true; onTriggered: raiz.leerEncendido() }
    Timer { running: raiz.visible && raiz.p && raiz.p.isPlaying; interval: 1000; repeat: true; onTriggered: if (raiz.p) raiz.p.positionChanged() }
    function mayus(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : "" }
    function mmss(s) { return Musica.tiempo(s) }

    component Caja: Rectangle { color: Paleta.capa; radius: Math.round(12 * Estilo.radioPeq / 12) }
    component Fuente: Text { font.family: Estilo.fuente; color: Paleta.texto }
    component Redondo: Item {
        property string icono
        property bool lleno: false
        property int tam: 32
        signal pulsado()
        width: tam; height: tam
        Rectangle { anchors.fill: parent; radius: width / 2; color: parent.lleno ? Paleta.acento : zonaR.containsMouse ? Paleta.velo(0.08) : "transparent" }
        IconoM { anchors.centerIn: parent; text: parent.icono; tam: parent.tam * 0.55; relleno: true; color: parent.lleno ? Paleta.sobreAcento : Paleta.texto }
        MouseArea { id: zonaR; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.pulsado() }
    }
    // the artwork (or a note if there's none)
    component Caratula: Item {
        property int curva: width / 2
        Rectangle { anchors.fill: parent; radius: parent.curva; color: Paleta.capaAlta
            IconoM { anchors.centerIn: parent; text: "music_note"; tam: parent.width * 0.4; color: Paleta.suave; visible: img.status !== Image.Ready } }
        Image { id: img; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(320, 320)
            source: raiz.p ? raiz.p.trackArtUrl : "" }
        Rectangle { id: masc; anchors.fill: parent; radius: parent.curva; visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: parent; source: img; visible: img.status === Image.Ready
            maskEnabled: true; maskSource: masc; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    }

    // ── tabs: icon above the name
    Item {
        id: pestanas
        width: parent.width; height: 62
        Row {
            id: filaP; anchors.fill: parent
            Repeater {
                id: repP
                model: [["dashboard", Idioma.t("Resumen")], ["music_note", Idioma.t("Música")], ["partly_cloudy_day", Idioma.t("Tiempo")], ["settings", Idioma.t("Ajustes")]]
                Item {
                    required property var modelData
                    required property int index
                    width: filaP.width / 4; height: filaP.height
                    readonly property bool sel: raiz.pestana === index
                    readonly property real anchoNombre: nombreP.implicitWidth
                    Column { anchors.centerIn: parent; spacing: 4
                        IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; tam: 22; color: sel ? Paleta.acento : Paleta.texto }
                        Fuente { id: nombreP; anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; font.pixelSize: Math.round(14 * Estilo.escala); font.weight: sel ? Font.Medium : Font.Normal; color: sel ? Paleta.acento : Paleta.texto } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (index === 3) Paneles.abrir("centro"); else raiz.pestana = index } }
                }
            }
        }
        // 3 px line under the selected tab's name
        Rectangle {
            readonly property var it: repP.count ? repP.itemAt(raiz.pestana) : null
            y: parent.height - 3; height: 3; radius: 2; color: Paleta.acento
            width: it ? it.anchoNombre + 4 : 60; x: it ? it.x + (it.width - width) / 2 : 0
            Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Paleta.borde; z: -1 }
    }

    Item {
        id: pila
        y: pestanas.height + 12; width: parent.width
        height: [resumen.implicitHeight, musica.implicitHeight, tiempo.implicitHeight][raiz.pestana] || 0
        Behavior on height { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        clip: true

        // ════ Summary
        RowLayout {
            id: resumen
            visible: raiz.pestana === 0; width: parent.width; spacing: raiz.hueco
            // column with the clock and the bars
            ColumnLayout {
                Layout.preferredWidth: 128; Layout.maximumWidth: 128; Layout.fillWidth: false; Layout.fillHeight: true; spacing: raiz.hueco
                Caja {
                    Layout.fillWidth: true; Layout.preferredHeight: raiz.altoHora
                    Column { anchors.centerIn: parent; spacing: -6
                        Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horasDe(raiz.f); font.pixelSize: Math.round(54 * Estilo.escala); font.weight: Font.Light; color: Paleta.acento }
                        Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(raiz.f, "mm"); font.pixelSize: Math.round(54 * Estilo.escala); font.weight: Font.Light; color: Paleta.acento }
                        Item { width: 1; height: 16 }
                        Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.mayus(raiz.es.toString(raiz.f, "ddd d MMM")); font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave } }
                }
                Caja {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Row { anchors.centerIn: parent; spacing: 22
                        Repeater { id: recursos; model: datos.length      // (its length, not the list: SistemaW.qml; not animated, see Hoy.qml)
                            readonly property var datos: [["memory", Sistema.cpu], ["thermostat", Math.min(1, Sistema.temperatura / 100)], ["developer_board", Sistema.ram]]
                            Column { required property int index; readonly property var modelData: recursos.datos[index] || ["", 0]; spacing: Math.round(8 * Estilo.aire)
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 8; height: 175; radius: Math.round(4 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: Math.round(4 * Estilo.radioPeq / 12); color: Paleta.acento
                                        height: Math.max(width, parent.height * Math.max(0, Math.min(1, modelData[1]))) } }
                                IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; tam: 15; color: Paleta.acento } } } }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: raiz.hueco
                RowLayout {
                    spacing: raiz.hueco
                    // weather
                    Caja {
                        Layout.preferredWidth: 233; Layout.preferredHeight: 115
                        Row { anchors.centerIn: parent; spacing: 18
                            Icono { text: raiz.hayT ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 44; color: Paleta.acento; anchors.verticalCenter: parent.verticalCenter }
                            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Fuente { text: raiz.hayT ? Tiempo.grados(raiz.t.actual.temp, true) : "—"; font.pixelSize: Math.round(26 * Estilo.escala); font.weight: Font.Light }
                                Fuente { width: 110; elide: Text.ElideRight; text: raiz.hayT ? Tiempo.texto(raiz.t.actual.codigo) : Idioma.t("Sin datos"); font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave } } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pestana = 2 }
                    }
                    // you: picture, system and uptime
                    Caja {
                        Layout.fillWidth: true; Layout.preferredHeight: 115
                        Item { id: cara; x: 30; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 84
                            Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capaAlta; visible: foto.status !== Image.Ready
                                Fuente { anchors.centerIn: parent; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); font.pixelSize: Math.round(34 * Estilo.escala); color: Paleta.acento } }
                            Image { id: foto; anchors.fill: parent; visible: false; asynchronous: true; sourceSize: Qt.size(168, 168); fillMode: Image.PreserveAspectCrop
                                source: Irokai.cara ? Irokai.url(Irokai.cara) : "" }
                            Rectangle { id: mascara; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                            MultiEffect { anchors.fill: parent; source: foto; visible: foto.status === Image.Ready
                                maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
                        Column { anchors.left: cara.right; anchors.leftMargin: 16; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(8 * Estilo.aire)
                            Fuente { text: Quickshell.env("USER") || Idioma.t("tú"); font.pixelSize: Math.round(18 * Estilo.escala); font.weight: Font.Medium }
                            Row { spacing: Math.round(8 * Estilo.aire)
                                Text { text: Signos.distro; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.acento; anchors.verticalCenter: parent.verticalCenter }
                                Fuente { text: Idioma.t("en ") + Escena.nombre; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
                            Row { spacing: Math.round(8 * Estilo.aire); width: parent.width
                                IconoM { text: "schedule"; tam: 15; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                                Fuente { width: parent.width - 23; elide: Text.ElideRight; text: raiz.encendido; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } } }
                    }
                }
                RowLayout {
                    spacing: raiz.hueco
                    // month calendar
                    Caja {
                        id: cajaCal
                        Layout.fillWidth: true; Layout.preferredHeight: 140 + raiz.altoHora
                        property int salto: 0       // months away from this one (see Calendario.qml)
                        readonly property int total: raiz.f.getFullYear() * 12 + raiz.f.getMonth() + salto
                        readonly property int mes: total % 12
                        readonly property int anio: Math.floor(total / 12)
                        Shortcut { sequence: "PgUp"; enabled: cajaCal.visible; onActivated: cajaCal.salto-- }
                        Shortcut { sequence: "PgDown"; enabled: cajaCal.visible; onActivated: cajaCal.salto++ }
                        Shortcut { sequence: "Home"; enabled: cajaCal.visible; onActivated: cajaCal.salto = 0 }
                        readonly property var primero: new Date(anio, mes, 1)
                        readonly property int desfase: (primero.getDay() + 6) % 7     // starts on Monday
                        Item { id: cabCal; x: 16; y: 10; width: parent.width - 32; height: 34
                            Redondo { icono: "chevron_left"; tam: 28; anchors.verticalCenter: parent.verticalCenter
                                onPulsado: cajaCal.salto-- }
                            Fuente { anchors.centerIn: parent; text: raiz.mayus(raiz.es.standaloneMonthName(cajaCal.mes)) + " " + cajaCal.anio; font.pixelSize: Math.round(15 * Estilo.escala); font.weight: Font.Medium
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: cajaCal.salto = 0 } }
                            Redondo { icono: "chevron_right"; tam: 28; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                onPulsado: cajaCal.salto++ } }
                        Grid {
                            id: rejCal
                            anchors.top: cabCal.bottom; anchors.topMargin: 4; x: 16
                            columns: 7
                            readonly property real celda: (cajaCal.width - 32) / 7
                            Repeater { model: 7
                                Fuente { required property int index; width: rejCal.celda; height: 30; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                    text: raiz.mayus(raiz.es.dayName((index + 1) % 7, Locale.ShortFormat)); font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave } }
                            Repeater { model: 42
                                Item {
                                    required property int index
                                    readonly property var d: new Date(cajaCal.anio, cajaCal.mes, index - cajaCal.desfase + 1)
                                    readonly property bool deEste: d.getMonth() === cajaCal.mes
                                    readonly property bool hoy: d.toDateString() === raiz.f.toDateString()
                                    width: rejCal.celda; height: 40
                                    Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: Math.round(17 * Estilo.radio / 18); color: Paleta.capaAlta; visible: parent.hoy }
                                    Fuente { anchors.centerIn: parent; text: parent.d.getDate(); font.pixelSize: Math.round(14 * Estilo.escala)
                                        color: parent.hoy ? Paleta.acento : parent.deEste ? Paleta.texto : Paleta.alfa(Paleta.texto, 0.3) }
                                } }
                        }
                    }
                    // music in a column
                    Caja {
                        Layout.preferredWidth: 155; Layout.preferredHeight: 140 + raiz.altoHora
                        Caratula { id: carat; x: (parent.width - width) / 2; y: 22; width: 100; height: 100 }
                        Column { anchors.top: carat.bottom; anchors.topMargin: 16; width: parent.width; spacing: 4
                            Fuente { width: parent.width - 20; x: 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(14 * Estilo.escala); font.weight: Font.Medium
                                text: raiz.p ? (raiz.p.trackTitle || Idioma.t("Sin título")) : Idioma.t("Nada sonando") }
                            Fuente { width: parent.width - 20; x: 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave
                                text: raiz.p ? (raiz.p.trackArtist || "") : "" } }
                        // progress bar with a vertical marker
                        Item { id: avance; x: 18; width: parent.width - 36; height: 12; anchors.bottom: ctrl.top; anchors.bottomMargin: 26
                            readonly property real prog: zonaRes.avance
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 2; color: Paleta.capaAlta }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, parent.width * avance.prog - 4); height: 3; radius: 2; color: Paleta.acento }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; x: parent.width * avance.prog - 1; width: 3; height: 12; radius: 2; color: Paleta.acento }
                            ZonaCancion { id: zonaRes; p: raiz.p; anchors.fill: parent; anchors.topMargin: -6; anchors.bottomMargin: -6 } }
                        Row { id: ctrl; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; spacing: Math.round(10 * Estilo.aire)
                            Redondo { icono: "skip_previous"; tam: 30; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.previous() }
                            Redondo { icono: raiz.p && raiz.p.isPlaying ? "pause" : "play_arrow"; lleno: true; tam: 38; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.togglePlaying() }
                            Redondo { icono: "skip_next"; tam: 30; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.next() } }
                    }
                }
            }
        }

        // ════ Music
        Item {
            id: musica
            visible: raiz.pestana === 1; width: parent.width; implicitHeight: 330
            Caratula { id: grande; x: 40; anchors.verticalCenter: parent.verticalCenter; width: 250; height: 250; curva: 24 }
            Column {
                anchors.left: grande.right; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(8 * Estilo.aire)
                Fuente { width: parent.width; elide: Text.ElideRight; font.pixelSize: Math.round(24 * Estilo.escala); font.weight: Font.Medium; text: raiz.p ? (raiz.p.trackTitle || Idioma.t("Sin título")) : Idioma.t("Nada sonando") }
                Fuente { width: parent.width; elide: Text.ElideRight; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.suave; text: raiz.p ? (raiz.p.trackArtist || "") : Idioma.t("Pon algo de música") }
                Fuente { width: parent.width; elide: Text.ElideRight; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave; text: raiz.p ? (raiz.p.trackAlbum || "") : "" }
                Item { width: 1; height: 18 }
                Item { width: parent.width; height: 12
                    readonly property real prog: zonaMus.avance
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Paleta.capaAlta }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, parent.width * parent.prog - 4); height: 4; radius: 2; color: Paleta.acento }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; x: parent.width * parent.prog - 2; width: 4; height: 16; radius: 2; color: Paleta.acento }
                    ZonaCancion { id: zonaMus; p: raiz.p; anchors.fill: parent; anchors.topMargin: -6; anchors.bottomMargin: -6 } }
                Item { width: parent.width; height: 18
                    Fuente { text: raiz.mmss(zonaMus.segundos); font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave }
                    Fuente { anchors.right: parent.right; text: raiz.mmss(raiz.p ? raiz.p.length : 0); font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave } }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
                    Redondo { icono: "shuffle"; tam: 36; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p && raiz.p.shuffleSupported) raiz.p.shuffle = !raiz.p.shuffle }
                    Redondo { icono: "skip_previous"; tam: 42; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.previous() }
                    Redondo { icono: raiz.p && raiz.p.isPlaying ? "pause" : "play_arrow"; lleno: true; tam: 56; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.togglePlaying() }
                    Redondo { icono: "skip_next"; tam: 42; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (raiz.p) raiz.p.next() }
                    Redondo { icono: "repeat"; tam: 36; anchors.verticalCenter: parent.verticalCenter; onPulsado: Paneles.abrir("musica") } }
            }
        }

        // ════ Weather: now at the top and the next days in rows
        Column {
            id: tiempo
            visible: raiz.pestana === 2; width: parent.width; spacing: Math.round(8 * Estilo.aire)
            Item { visible: !raiz.hayT; width: parent.width; height: 220; SinTiempo { anchors.centerIn: parent } }
            Item { visible: raiz.hayT; width: parent.width; height: 74
                Row { x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                    Icono { text: raiz.hayT ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 46; color: Paleta.texto; anchors.verticalCenter: parent.verticalCenter }
                    Column { anchors.verticalCenter: parent.verticalCenter
                        Fuente { text: raiz.hayT ? Tiempo.grados(raiz.t.actual.temp, true) : "—"; font.pixelSize: Math.round(30 * Estilo.escala); font.weight: Font.Light }
                        Fuente { text: raiz.hayT ? raiz.t.ciudad : (Tiempo.error || Idioma.t("Sin datos")); font.pixelSize: Math.round(14 * Estilo.escala); color: Paleta.acento } } }
                Row { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 16; visible: raiz.hayT
                    Row { spacing: 4; IconoM { text: "humidity_percentage"; tam: 16; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        Fuente { text: raiz.hayT ? raiz.t.actual.humedad + "%" : ""; font.pixelSize: Math.round(14 * Estilo.escala); anchors.verticalCenter: parent.verticalCenter } }
                    Row { spacing: 4; IconoM { text: "air"; tam: 16; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        Fuente { text: raiz.hayT ? raiz.t.actual.viento + " km/h" : ""; font.pixelSize: Math.round(14 * Estilo.escala); anchors.verticalCenter: parent.verticalCenter } } }
            }
            Repeater {
                model: raiz.hayT ? Tiempo.dias.slice(0, 7) : []
                Rectangle {
                    required property var modelData
                    required property int index
                    width: tiempo.width; height: 42; radius: Math.round(10 * Estilo.radioPeq / 12)
                    color: index === 0 ? Qt.tint(Paleta.capa, Paleta.alfa(Paleta.acento, 0.18)) : Paleta.capa
                    readonly property var d: new Date(modelData.fecha + "T12:00:00")
                    Fuente { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 130; font.pixelSize: Math.round(15 * Estilo.escala); font.weight: index === 0 ? Font.Medium : Font.Normal
                        text: index === 0 ? Idioma.t("Hoy") : index === 1 ? Idioma.t("Mañana") : raiz.mayus(raiz.es.dayName(parent.d.getDay(), Locale.ShortFormat)) }
                    Icono { x: 160; anchors.verticalCenter: parent.verticalCenter; text: Tiempo.icono(modelData.codigo, true); tam: 18; color: Paleta.suave }
                    Row { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 0
                        Row { width: 90; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                            IconoM { text: "water_drop"; tam: 13; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                            Fuente { text: (modelData.lluvia || 0) + "%"; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
                        Fuente { width: 50; horizontalAlignment: Text.AlignRight; text: Tiempo.grados(modelData.max); font.pixelSize: Math.round(15 * Estilo.escala); font.weight: Font.Medium }
                        Fuente { width: 50; horizontalAlignment: Text.AlignRight; text: Tiempo.grados(modelData.min); font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.suave } }
                }
            }
        }
    }
}
