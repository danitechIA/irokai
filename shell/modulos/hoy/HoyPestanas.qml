import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../../compositor"

// "Hoy" with tabs (hoyCara "pestanas"), used by the "Riel" profile: three tabs at the top (Panel,
// Music, Performance) with a 3 px line under the selected one. "Panel" lays out cards in the container colour: weather
// (275 px), you and uptime (340), the stacked clock (110), the calendar, resource bars and music in a
// 200 px column with the artwork inside a progress arc. Measurements taken from other desktops; drawing and code are our own.
Item {
    id: raiz
    implicitWidth: 860
    implicitHeight: pestanas.height + 12 + pila.height
    property int pestana: 0
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null
    readonly property var p: Musica.actual
    readonly property date f: Reloj.fecha
    readonly property int hueco: 12

    property string activo: ""
    function leerActivo() { activo = Sistema.encendido() }
    Timer { running: raiz.visible; interval: 60000; repeat: true; triggeredOnStart: true; onTriggered: { raiz.leerActivo(); Sistema.medirDisco() } }
    Timer { running: raiz.visible && raiz.p && raiz.p.isPlaying; interval: 1000; repeat: true; onTriggered: if (raiz.p) raiz.p.positionChanged() }

    component Caja: Rectangle { color: Paleta.capa; radius: Math.round(28 * Estilo.radio / 18) }
    component Fuente: Text { font.family: Estilo.fuente; color: Paleta.texto }

    // ── tabs
    Item {
        id: pestanas
        width: parent.width; height: 44
        Row {
            id: filaP; anchors.horizontalCenter: parent.horizontalCenter; height: parent.height
            Repeater {
                id: repP
                model: [["dashboard", "Panel"], ["queue_music", Idioma.t("Música")], ["speed", Idioma.t("Rendimiento")]]
                Item {
                    required property var modelData
                    required property int index
                    width: 150; height: filaP.height
                    readonly property bool es: raiz.pestana === index
                    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Math.round(14 * Estilo.radio / 18); color: zonaP.containsMouse ? Paleta.velo(0.06) : "transparent" }
                    Row { anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                        IconoM { text: modelData[0]; tam: 20; relleno: es; color: es ? Paleta.acento : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        Fuente { text: modelData[1]; font.pixelSize: Math.round(14 * Estilo.escala); color: es ? Paleta.acento : Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: zonaP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pestana = index }
                }
            }
        }
        // 3 px line under the selected tab
        Rectangle {
            readonly property var it: repP.count ? repP.itemAt(raiz.pestana) : null
            y: parent.height - 3; height: 3; radius: 2; color: Paleta.acento
            width: 60; x: filaP.x + (it ? it.x + (it.width - width) / 2 : 0)
            Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Paleta.borde; z: -1 }
        RuedaPasos { onPaso: (s) => raiz.pestana = Math.max(0, Math.min(2, raiz.pestana - s)) }
    }

    Item {
        id: pila
        y: pestanas.height + 12; width: parent.width
        height: [panel.implicitHeight, musica.implicitHeight, rendimiento.implicitHeight][raiz.pestana]
        Behavior on height { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        clip: true

        // ════ Panel
        RowLayout {
            id: panel
            visible: raiz.pestana === 0; width: parent.width; spacing: raiz.hueco
            ColumnLayout {
                Layout.fillWidth: true; spacing: raiz.hueco
                RowLayout {
                    spacing: raiz.hueco
                    // weather
                    Caja {
                        Layout.preferredWidth: 275; Layout.preferredHeight: 104; radius: Math.round(42 * Estilo.radio / 18)
                        Row { anchors.verticalCenter: parent.verticalCenter; x: 22; spacing: 16
                            Icono { text: raiz.hayT ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 46; color: Paleta.secundario; anchors.verticalCenter: parent.verticalCenter }
                            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Fuente { text: raiz.hayT ? Tiempo.grados(raiz.t.actual.temp, true) : "—"; font.pixelSize: Math.round(28 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.acento }
                                Fuente { width: 150; elide: Text.ElideRight; text: raiz.hayT ? Tiempo.texto(raiz.t.actual.codigo) : Idioma.t("Sin datos"); font.pixelSize: Math.round(12 * Estilo.escala) } } }
                    }
                    // you: picture, system and uptime
                    Caja {
                        Layout.fillWidth: true; Layout.preferredHeight: 104
                        Item { id: cara; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72
                            Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capaAlta; visible: foto.status !== Image.Ready
                                IconoM { anchors.centerIn: parent; text: "person"; tam: 34; color: Paleta.suave } }
                            Image { id: foto; anchors.fill: parent; visible: false; asynchronous: true; sourceSize: Qt.size(144, 144); fillMode: Image.PreserveAspectCrop
                                source: Irokai.cara ? Irokai.url(Irokai.cara) : "" }
                            Rectangle { id: mascara; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                            MultiEffect { anchors.fill: parent; source: foto; visible: foto.status === Image.Ready
                                maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
                        Column { anchors.left: cara.right; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(8 * Estilo.aire)
                            Repeater { id: quien; model: datos.length      // (its length, not the list: it was rebuilt every minute and on every colour step)
                                readonly property var datos: [["terminal", Quickshell.env("USER") || Idioma.t("tú"), Paleta.acento], ["desktop_windows", "Irokai · " + Escena.nombre, Paleta.secundario], ["schedule", Idioma.t("activo ") + raiz.activo, Paleta.terciario]]
                                Row { required property int index; readonly property var modelData: quien.datos[index] || ["", "", Paleta.acento]; spacing: Math.round(8 * Estilo.aire)
                                    IconoM { text: modelData[0]; tam: 16; color: modelData[2]; anchors.verticalCenter: parent.verticalCenter }
                                    Fuente { text: modelData[1]; font.pixelSize: Math.round(13 * Estilo.escala); anchors.verticalCenter: parent.verticalCenter } } } }
                    }
                }
                RowLayout {
                    spacing: raiz.hueco
                    // stacked clock
                    Caja {
                        Layout.preferredWidth: 110; Layout.fillHeight: true; radius: Math.round(20 * Estilo.radio / 18)
                        Column { anchors.centerIn: parent; spacing: -8
                            Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horasDe(raiz.f); font.pixelSize: Math.round(40 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.secundario }
                            Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: "•••"; font.pixelSize: Math.round(34 * Estilo.escala); color: Paleta.acento }
                            Fuente { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(raiz.f, "mm"); font.pixelSize: Math.round(40 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.secundario } }
                    }
                    Caja {
                        Layout.fillWidth: true; Layout.preferredHeight: cal.implicitHeight + 28
                        Calendario { id: cal; acento: Paleta.acento; x: 14; y: 14; width: parent.width - 28 }
                    }
                    // resources as vertical bars
                    Caja {
                        Layout.preferredWidth: 130; Layout.fillHeight: true; radius: Math.round(20 * Estilo.radio / 18)
                        Row { anchors.centerIn: parent; spacing: Math.round(14 * Estilo.aire)
                            Repeater { id: recursos; model: datos.length      // (its length, not the list: SistemaW.qml; not animated, see Hoy.qml)
                                readonly property var datos: [["memory", Sistema.cpu, Paleta.acento], ["memory_alt", Sistema.ram, Paleta.secundario], ["hard_drive", Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : 0, Paleta.terciario]]
                                Column { required property int index; readonly property var modelData: recursos.datos[index] || ["", 0, Paleta.acento]; spacing: Math.round(8 * Estilo.aire)
                                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 10; height: 150; radius: Math.round(5 * Estilo.radioPeq / 12); color: Paleta.alfa(modelData[2], 0.18)
                                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: Math.round(5 * Estilo.radioPeq / 12); color: modelData[2]
                                            height: Math.max(width, parent.height * Math.max(0, Math.min(1, modelData[1]))) } }
                                    IconoM { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; tam: 18; color: modelData[2] } } } }
                    }
                }
            }
            // music: artwork inside a progress arc
            Caja {
                Layout.preferredWidth: 200; Layout.fillHeight: true; radius: Math.round(56 * Estilo.radio / 18)
                Item { id: disco; x: 12; y: 16; width: parent.width - 24; height: width
                    readonly property real prog: raiz.p && raiz.p.length > 0 ? raiz.p.position / raiz.p.length : 0
                    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: Paleta.alfa(Paleta.acento, 0.18); strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: disco.width / 2; centerY: disco.height / 2; radiusX: disco.width / 2 - 4; radiusY: radiusX; startAngle: 135; sweepAngle: 270 } }
                        ShapePath { strokeColor: Paleta.acento; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: disco.width / 2; centerY: disco.height / 2; radiusX: disco.width / 2 - 4; radiusY: radiusX; startAngle: 135; sweepAngle: Math.max(0.5, 270 * disco.prog) } } }
                    Item { anchors.fill: parent; anchors.margins: 14
                        Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capaAlta
                            IconoM { anchors.centerIn: parent; text: "art_track"; tam: 48; color: Paleta.suave; visible: portada.status !== Image.Ready } }
                        Image { id: portada; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(240, 240)
                            source: raiz.p ? raiz.p.trackArtUrl : "" }
                        Rectangle { id: mascaraP; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                        MultiEffect { anchors.fill: parent; source: portada; visible: portada.status === Image.Ready
                            maskEnabled: true; maskSource: mascaraP; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
                }
                Column {
                    anchors.top: disco.bottom; anchors.topMargin: 12; width: parent.width; spacing: 4
                    Fuente { width: parent.width - 32; x: 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(14 * Estilo.escala); font.weight: Font.Medium; color: Paleta.acento
                        text: raiz.p ? (raiz.p.trackTitle || Idioma.t("Sin título")) : Idioma.t("Nada sonando") }
                    Fuente { width: parent.width - 32; x: 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.suave
                        text: raiz.p ? (raiz.p.trackAlbum || "") : "" }
                    Fuente { width: parent.width - 32; x: 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(12 * Estilo.escala); color: Paleta.secundario
                        text: raiz.p ? (raiz.p.trackArtist || "") : "" }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; spacing: 6
                    Repeater { model: [["skip_previous", () => raiz.p && raiz.p.previous()], ["play_arrow", () => raiz.p && raiz.p.togglePlaying()], ["skip_next", () => raiz.p && raiz.p.next()]]
                        Rectangle { required property var modelData; required property int index
                            width: index === 1 ? 44 : 36; height: 36; radius: Math.round(18 * Estilo.radio / 18); anchors.verticalCenter: parent.verticalCenter
                            color: index === 1 ? Paleta.acento : zonaM.containsMouse ? Paleta.velo(0.08) : "transparent"
                            IconoM { anchors.centerIn: parent; text: index === 1 && raiz.p && raiz.p.isPlaying ? "pause" : modelData[0]; tam: 22; relleno: true; color: index === 1 ? Paleta.sobreAcento : Paleta.texto }
                            MouseArea { id: zonaM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData[1]() } } }
                }
            }
        }

        // ════ Music
        RowLayout {
            id: musica
            visible: raiz.pestana === 1; width: parent.width; spacing: 24
            Item { Layout.preferredWidth: 260; Layout.preferredHeight: 260
                Rectangle { anchors.fill: parent; radius: width / 2; color: Paleta.capa }
                Image { id: portada2; anchors.fill: parent; anchors.margins: 10; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(320, 320)
                    source: raiz.p ? raiz.p.trackArtUrl : "" }
                Rectangle { id: mascara2; anchors.fill: portada2; radius: width / 2; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: portada2; source: portada2; visible: portada2.status === Image.Ready
                    maskEnabled: true; maskSource: mascara2; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Mascota { anchors.centerIn: parent; tam: 140; despierto: !!(raiz.p && raiz.p.isPlaying); visible: portada2.status !== Image.Ready }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Fuente { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Math.round(26 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.acento
                    text: raiz.p ? (raiz.p.trackTitle || Idioma.t("Sin título")) : Idioma.t("Nada sonando") }
                Fuente { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.secundario; text: raiz.p ? (raiz.p.trackArtist || "") : Idioma.t("Pon algo de música") }
                Fuente { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Math.round(13 * Estilo.escala); color: Paleta.suave; text: raiz.p ? (raiz.p.trackAlbum || "") : "" }
                Rectangle { Layout.fillWidth: true; Layout.topMargin: 12; height: 6; radius: 3; color: Paleta.alfa(Paleta.acento, 0.18)
                    Rectangle { height: parent.height; radius: 3; color: Paleta.acento; width: parent.width * zonaMus.avance }
                    ZonaCancion { id: zonaMus; p: raiz.p; anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8 } }
                Row { Layout.alignment: Qt.AlignHCenter; spacing: Math.round(12 * Estilo.aire)
                    Repeater { model: [["skip_previous", () => raiz.p && raiz.p.previous()], ["play_arrow", () => raiz.p && raiz.p.togglePlaying()], ["skip_next", () => raiz.p && raiz.p.next()]]
                        Rectangle { required property var modelData; required property int index
                            width: index === 1 ? 64 : 48; height: 48; radius: index === 1 ? 16 : 24; anchors.verticalCenter: parent.verticalCenter
                            color: index === 1 ? Paleta.acento : Paleta.capa
                            IconoM { anchors.centerIn: parent; text: index === 1 && raiz.p && raiz.p.isPlaying ? "pause" : modelData[0]; tam: 26; relleno: true; color: index === 1 ? Paleta.sobreAcento : Paleta.texto }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: modelData[1]() } } }
                }
            }
        }

        // ════ Performance
        ColumnLayout {
            id: rendimiento
            visible: raiz.pestana === 2; width: parent.width; spacing: raiz.hueco
            RowLayout {
                Layout.alignment: Qt.AlignHCenter; spacing: 28
                Medidor { tam: 130; valor: Sistema.cpu; etiqueta: "CPU"; tono: Paleta.acento }
                Medidor { tam: 130; valor: Sistema.ram; etiqueta: Idioma.t("Memoria"); sub: Sistema.ramTotalGB > 0 ? Idioma.decimal(Sistema.ram * Sistema.ramTotalGB) + " / " + Sistema.ramTotalGB.toFixed(0) + " GB" : ""; tono: Paleta.secundario }
                Medidor { tam: 130; valor: Sistema.temperatura / 100; cifra: Math.round(Sistema.temperatura) + "°"; etiqueta: Idioma.t("Temperatura"); tono: Paleta.terciario }
                Medidor { tam: 130; valor: Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : 0; etiqueta: Idioma.t("Disco"); tono: Paleta.acento }
            }
            Caja {
                Layout.fillWidth: true; Layout.preferredHeight: 64; radius: Math.round(20 * Estilo.radio / 18)
                Row { anchors.centerIn: parent; spacing: 48
                    Repeater { id: trafico; model: datos.length
                        readonly property var datos: [["download", Idioma.t("Bajada"), Sistema.bajada, Paleta.acento], ["upload", Idioma.t("Subida"), Sistema.subida, Paleta.secundario]]
                        Row { required property int index; readonly property var modelData: trafico.datos[index] || ["", "", 0, Paleta.acento]; spacing: Math.round(10 * Estilo.aire)
                            IconoM { text: modelData[0]; tam: 22; color: modelData[3]; anchors.verticalCenter: parent.verticalCenter }
                            Fuente { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Math.round(14 * Estilo.escala)
                                text: modelData[1] + "  " + Sistema.bonito(modelData[2]) } } } }
            }
        }
    }
}
