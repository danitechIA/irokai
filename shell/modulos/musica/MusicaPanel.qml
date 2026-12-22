import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../componentes/Formas.js" as Formas
import "../../servicios"

// Music panel (click the song in the bar; IPC "panel abrir musica"). Three faces (Centre → Bar → "Música" panel):
// · orbit: the artwork in the middle with recently played songs circling it on an ellipse (idea from "Anillos")
// · spectrum: the artwork inside a ring of bars dancing to the music ("Riel", "Mono")
// · full: three columns: player, lyrics and "recently played" with the players
// All with the wavy progress bar and the current lyric line. Our own code.
Panel {
    id: panel
    nombre: "musica"
    desde: Ajustes.a.barraPosicion   // from the bar's side (side bars too)
    readonly property string cara: Ajustes.a.musicaCara
    readonly property var p: Musica.actual
    readonly property real avance: p && p.length > 0 ? Math.min(1, p.position / p.length) : 0
    // live radio and streams have no length: no "-0:00" and no bar to drag
    readonly property bool directo: p !== null && !(p.lengthSupported && p.length > 0)
    readonly property bool suena: p !== null && p.isPlaying
    ancho: cara === "completo" ? 1000 : 640
    alto: cara === "completo" ? 440 : p ? 600 : 470

    // lyrics and spectrum: only while visible (the services do nothing when nobody's looking)
    property bool pideLetra: false
    property bool pideEspectro: false
    function pedir() {
        const l = abierto, e = abierto && cara === "espectro"
        if (l !== pideLetra) { Letras.usuarios += l ? 1 : -1; pideLetra = l }
        if (e !== pideEspectro) { Visualizador.usuarios += e ? 1 : -1; pideEspectro = e }
    }
    caja.Keys.onPressed: (k) => k.accepted = Musica.tecla(k)
    onAbriendo: caja.forceActiveFocus()
    onAbiertoChanged: pedir()
    onCaraChanged: pedir()
    Component.onCompleted: pedir()
    Component.onDestruction: { if (pideLetra) Letras.usuarios -= 1; if (pideEspectro) Visualizador.usuarios -= 1 }
    // the player position only advances if someone asks for it
    Timer { interval: 1000; repeat: true; running: panel.abierto && panel.suena; onTriggered: panel.p.positionChanged() }

    function linea(d) { const i = Letras.actual + d; return i >= 0 && i < Letras.lineas.length ? Letras.lineas[i].texto : "" }

    // ── shared pieces
    component Portada: Item {
        id: po
        property real tam: 150
        property bool anillo: true
        implicitWidth: tam; implicitHeight: tam
        Medidor { anchors.centerIn: parent; visible: po.anillo; tam: po.tam; grosor: 4; barrido: 360; valor: panel.avance; cifra: ""; tono: Paleta.acento }
        // artwork shape (Centre → Bar → "Forma de la carátula"): circle, rounded or cookie (wavy edge,
        // via a mask: computed when the song changes, not every frame)
        readonly property string forma: Ajustes.a.musicaForma
        readonly property real lado: po.tam - (po.anillo ? 22 : 0)
        ClippingRectangle {
            visible: po.forma !== "galleta"
            anchors.centerIn: parent; width: po.lado; height: width; radius: po.forma === "redondeada" ? width * 0.22 : width / 2; color: Paleta.alfa(Paleta.acento, 0.15)
            Image { anchors.fill: parent; source: parent.visible && panel.p && panel.p.trackArtUrl ? panel.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop
                asynchronous: true; sourceSize: Qt.size(320, 320) }
            Icono { anchors.centerIn: parent; visible: panel.p !== null && !panel.p.trackArtUrl; text: "󰝚"; tam: po.tam * 0.3; color: Paleta.acento }
        }
        Item {
            visible: po.forma === "galleta"; anchors.centerIn: parent; width: po.lado; height: width
            Shape { id: mascaraGalleta; anchors.fill: parent; visible: false; layer.enabled: parent.visible; preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "white"; strokeColor: "transparent"; PathSvg { path: Formas.galleta(po.lado, 10, 0.06, 0) } } }
            Rectangle { id: fondoGalleta; anchors.fill: parent; visible: false; color: Paleta.alfa(Paleta.acento, 0.2)
                layer.enabled: parent.visible
                Image { anchors.fill: parent; source: parent.parent.visible && panel.p && panel.p.trackArtUrl ? panel.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop
                    asynchronous: true; sourceSize: Qt.size(320, 320) } }
            MultiEffect { anchors.fill: parent; source: fondoGalleta; maskEnabled: true; maskSource: mascaraGalleta; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
            Icono { anchors.centerIn: parent; visible: panel.p !== null && !panel.p.trackArtUrl; text: "󰝚"; tam: po.tam * 0.3; color: Paleta.acento }
        }
        Mascota { anchors.centerIn: parent; anchors.verticalCenterOffset: po.tam * 0.05; visible: panel.p === null; tam: po.tam * 0.58 }
    }
    component Controles: RowLayout {
        spacing: Math.round(8 * Estilo.aire)
        Boton { icono: "󰒟"; visible: panel.p && panel.p.shuffleSupported; activo: panel.p && panel.p.shuffle; onPulsado: panel.p.shuffle = !panel.p.shuffle }
        Boton { icono: "󰒮"; enabled: !!panel.p && panel.p.canGoPrevious; opacity: enabled ? 1 : 0.4; onPulsado: panel.p.previous() }
        Boton { icono: panel.suena ? "󰏤" : "󰐊"; activo: true; implicitWidth: 60; onPulsado: panel.p.togglePlaying() }
        Boton { icono: "󰒭"; enabled: !!panel.p && panel.p.canGoNext; opacity: enabled ? 1 : 0.4; onPulsado: panel.p.next() }
// off → the whole list → this song (its own icon, with a 1) → off
        Boton { icono: panel.p && panel.p.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"; visible: panel.p && panel.p.loopSupported; activo: panel.p && panel.p.loopState !== MprisLoopState.None
            onPulsado: panel.p.loopState = panel.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : panel.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None }
    }
    component Progreso: ColumnLayout {
        spacing: 2
        Onda { Layout.fillWidth: true; avance: panel.avance; activo: panel.suena && panel.abierto
            onBuscar: (f) => { if (panel.p && panel.p.canSeek) panel.p.position = f * panel.p.length } }
        RowLayout {
            Layout.fillWidth: true
            Texto { text: Musica.tiempo(panel.p ? panel.p.position : 0); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            Item { Layout.fillWidth: true }
            Texto { text: panel.directo ? Idioma.t("En directo") : "-" + Musica.tiempo(panel.p ? panel.p.length - panel.p.position : 0); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
        }
    }
    component Letra: ColumnLayout {
        spacing: 4
        Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.italic: true; font.pixelSize: Math.round(17 * Estilo.escala)
            color: Paleta.texto; text: Letras.estado === "buscando" ? Idioma.t("Buscando la letra…") : Letras.lineas.length ? panel.linea(0) || "♪" : Letras.estado === "sin-letra" ? "" : "" }
        Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.italic: true; font.pixelSize: Math.round(13 * Estilo.escala)
            color: Paleta.suave; text: Letras.lineas.length ? panel.linea(1) : "" }
    }
    component Titulos: ColumnLayout {
        property int alinear: Text.AlignHCenter
        spacing: 2
        Texto { Layout.fillWidth: true; horizontalAlignment: parent.alinear; elide: Text.ElideRight; font.pixelSize: Math.round(20 * Estilo.escala); font.weight: Font.Bold
            text: panel.p ? panel.p.trackTitle || Idioma.t("Sin título") : Idioma.t("Nada sonando") }
        Texto { Layout.fillWidth: true; horizontalAlignment: parent.alinear; elide: Text.ElideRight; color: Paleta.suave
            text: panel.p ? panel.p.trackArtist || panel.p.identity : Idioma.t("Pon música en Spotify, el navegador o cualquier reproductor") }
    }
    component Miniatura: Column {
        property var dato
        property real tam: 64
        spacing: 3
        ClippingRectangle { width: parent.tam; height: parent.tam; radius: Estilo.radioPeq; color: Paleta.capaAlta
            border.width: 1; border.color: Paleta.alfa(Paleta.acento, 0.35)
            Image { anchors.fill: parent; source: dato ? dato.arte : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 128) }
            Icono { anchors.centerIn: parent; visible: !dato || !dato.arte; text: "󰝚"; color: Paleta.suave } }
        Texto { width: parent.tam + 20; x: -10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Math.round(11 * Estilo.escala); text: dato ? dato.titulo : "" }
    }

    Tarjeta { anchors.fill: parent }
    Loader {
        anchors.fill: parent; anchors.margins: 22
        sourceComponent: panel.cara === "completo" ? cCompleto : panel.cara === "espectro" ? cEspectro : cOrbita
    }

    // ── orbit
    Component { id: cOrbita
        ColumnLayout {
            spacing: Math.round(12 * Estilo.aire)
            Item {
                id: zona
                Layout.fillWidth: true; Layout.fillHeight: true
                readonly property real cx: width / 2
                readonly property real cy: height / 2
                readonly property real rx: width / 2 - 46
                readonly property real ry: height / 2 - 40
                readonly property var otras: Musica.historial.filter(h => !panel.p || h.titulo !== panel.p.trackTitle).slice(0, 7)
                property real giro: 0
                NumberAnimation on giro { from: 0; to: Math.PI * 2; duration: 90000; loops: Animation.Infinite
                    running: panel.abierto && panel.suena && Rendimiento.efectos }
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Paleta.alfa(Paleta.acento, 0.35); strokeWidth: 2; fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine; dashPattern: [1, 4]; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: zona.cx; centerY: zona.cy; radiusX: zona.rx; radiusY: zona.ry; startAngle: 0; sweepAngle: 360 } }
                }
                Repeater {
                    model: zona.otras
                    Miniatura {
                        required property var modelData
                        required property int index
                        readonly property real a: zona.giro + index * Math.PI * 2 / Math.max(1, zona.otras.length) - Math.PI / 2
                        dato: modelData
                        x: zona.cx + Math.cos(a) * zona.rx - tam / 2; y: zona.cy + Math.sin(a) * zona.ry - tam / 2
                        z: Math.sin(a) > 0 ? 2 : 0
                        scale: 0.75 + 0.25 * (Math.sin(a) + 1) / 2; opacity: 0.55 + 0.45 * (Math.sin(a) + 1) / 2
                    }
                }
                Portada { anchors.centerIn: parent; z: 1; tam: Math.min(190, zona.height * 0.6) }
                Texto { visible: zona.otras.length === 0; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                    text: Idioma.t("Lo que vaya sonando girará aquí alrededor"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            }
            Titulos { Layout.fillWidth: true }
            Progreso { Layout.fillWidth: true; visible: panel.p !== null }
            Controles { Layout.alignment: Qt.AlignHCenter; visible: panel.p !== null }
            Letra { Layout.fillWidth: true }
        }
    }

    // ── spectrum
    Component { id: cEspectro
        ColumnLayout {
            spacing: Math.round(12 * Estilo.aire)
            Item {
                id: aro
                Layout.fillWidth: true; Layout.fillHeight: true
                readonly property real r: Math.min(width, height) / 2 - 40
                readonly property var vals: Visualizador.valores
                Repeater {
                    model: 48
                    Rectangle {
                        required property int index
                        readonly property real v: aro.vals.length ? (aro.vals[index % aro.vals.length] || 0) : 0
                        width: 5; radius: 2.5; height: 6 + v * 46
                        color: Qt.tint(Paleta.acento, Paleta.alfa(Paleta.terciario, Math.abs(index - 24) / 24))
                        opacity: 0.5 + v * 0.5
                        x: aro.width / 2 - width / 2; y: aro.height / 2 - aro.r - height
                        transform: Rotation { origin.x: 2.5; origin.y: aro.r + height; angle: index * 7.5 }
                        Behavior on height { NumberAnimation { duration: 80 } }
                    }
                }
                Portada { anchors.centerIn: parent; tam: aro.r * 2 - 10 }
            }
            Titulos { Layout.fillWidth: true }
            Progreso { Layout.fillWidth: true; visible: panel.p !== null }
            Controles { Layout.alignment: Qt.AlignHCenter; visible: panel.p !== null }
            Letra { Layout.fillWidth: true }
        }
    }

    // ── full
    Component { id: cCompleto
        RowLayout {
            spacing: 22
            ColumnLayout {
                Layout.preferredWidth: 300; Layout.fillHeight: true; spacing: Math.round(10 * Estilo.aire)
                Portada { Layout.alignment: Qt.AlignHCenter; tam: 210 }
                Titulos { Layout.fillWidth: true }
                Progreso { Layout.fillWidth: true; visible: panel.p !== null }
                Controles { Layout.alignment: Qt.AlignHCenter; visible: panel.p !== null }
            }
            Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Paleta.alfa(Paleta.texto, 0.1) }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6
                Texto { text: Idioma.t("LETRA"); color: Paleta.acento; font.pixelSize: Math.round(11 * Estilo.escala); font.letterSpacing: 2; font.weight: Font.DemiBold }
                Item { Layout.fillHeight: true }
                Repeater {
                    model: [-3, -2, -1, 0, 1, 2, 3]
                    Texto {
                        required property int modelData
                        Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: Letras.lineas.length ? panel.linea(modelData) : modelData === 0 && panel.p ? (Letras.estado === "buscando" ? Idioma.t("Buscando la letra…") : Idioma.t("Sin letra para esta canción")) : ""
                        font.pixelSize: Math.round((modelData === 0 ? 18 : 14) * Estilo.escala); font.weight: modelData === 0 ? Font.Bold : Font.Normal; font.italic: true
                        color: modelData === 0 ? Paleta.texto : Paleta.alfa(Paleta.texto, 0.55 - Math.abs(modelData) * 0.12)
                    }
                }
                Item { Layout.fillHeight: true }
            }
            Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Paleta.alfa(Paleta.texto, 0.1) }
            ColumnLayout {
                Layout.preferredWidth: 250; Layout.fillHeight: true; spacing: Math.round(8 * Estilo.aire)
                Texto { text: Idioma.t("SONÓ HACE POCO"); color: Paleta.acento; font.pixelSize: Math.round(11 * Estilo.escala); font.letterSpacing: 2; font.weight: Font.DemiBold }
                Repeater {
                    model: Musica.historial.slice(0, 6)
                    RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                        ClippingRectangle { implicitWidth: 38; implicitHeight: 38; radius: Math.round(8 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                            Icono { anchors.centerIn: parent; visible: !modelData.arte; text: "󰝚"; tam: 16; color: Paleta.suave }
                            Image { anchors.fill: parent; source: modelData.arte; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(76, 76) } }
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.titulo; font.weight: index === 0 ? Font.Bold : Font.Normal
                                color: index === 0 ? Paleta.acento : Paleta.texto }
                            Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.artista; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                    }
                }
                Item { Layout.fillHeight: true }
                Texto { visible: Musica.lista.length > 1; text: Idioma.t("REPRODUCTORES"); color: Paleta.acento; font.pixelSize: Math.round(11 * Estilo.escala); font.letterSpacing: 2; font.weight: Font.DemiBold }
                Flow {
                    Layout.fillWidth: true; spacing: 6; visible: Musica.lista.length > 1
                    Repeater {
                        model: Musica.lista
                        Boton { required property var modelData; texto: modelData.identity; activo: modelData === panel.p
                            onPulsado: Musica.elegir(modelData) }
                    }
                }
            }
        }
    }
}
