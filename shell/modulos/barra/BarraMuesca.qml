import QtQuick
import Quickshell
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Notch" bar (barraCara "muesca", top only), used by the "Muesca" profile. Hardly a bar at all: a notch
// in the frame's colour hangs from the top edge, centred, joined to it by two outward curves, showing the
// day ("Dom 6", the number in primary) and the time; on either side, two free circles (the artwork of what's playing,
// or the seal, and the network) and at the top right another one for quick settings. Clicking the notch grows the
// control centre out of it (rapidosCara "isla"). Measurements taken from other desktops; drawing and code are our own.
BarraBase {
    id: ventana
    readonly property int alto: aj.barraAlto
    readonly property int marco: aj.marcoPantalla ? aj.marcoGrosor : 0
    readonly property int circulo: 28
    readonly property var reproductor: Musica.actual
    readonly property string letra: Estilo.fuente
    // same tone as the frame: notch and frame read as one piece
    readonly property color tono: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && aj.cristal ? Math.min(0.5, aj.barraOpacidad) : aj.barraOpacidad, aj.barraPosicion))
    readonly property bool abajo: false   // (always at the top; panels look at every bar's "abajo")
    anchors { top: true; left: true; right: true }
    implicitHeight: alto
    exclusiveZone: Quickshell.env("IROKAI_DEV") || ocultar.sinSitio ? 0 : alto
    // only takes clicks on the notch and the circles: the rest lets the mouse through to the desktop
    mask: Region { item: ocultar.escondida ? ocultar.franja : muesca; Region { item: ocultar.escondida ? null : cIzq } Region { item: ocultar.escondida || !cBat.visible ? null : cBat } Region { item: ocultar.escondida ? null : cDer } Region { item: ocultar.escondida ? null : cAjustes } }
    usaSistema: false      // shows no CPU/RAM numbers

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // a free circle in the frame colour with a thin border
    component Circulo: Item {
        id: c
        default property alias dentro: centro.data
        property bool marcado: false
        signal pulsado(int boton)
        width: ventana.circulo; height: ventana.circulo
        y: Math.round((ventana.alto + ventana.marco - height) / 2)
        Rectangle { anchors.fill: parent; radius: height / 2
            color: c.marcado ? Paleta.acento : zC.containsMouse ? Qt.tint(ventana.tono, Paleta.alfa(Paleta.texto, 0.1)) : ventana.tono
            border.width: 1; border.color: Paleta.alfa(Paleta.texto, 0.12)
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Item { id: centro; anchors.fill: parent }
        Pulsable { id: zC; anchors.fill: parent; onClicked: (m) => c.pulsado(m.button) }
    }

    // ── the notch
    Item {
        id: muesca
        readonly property bool abierta: Paneles.abierto === "rapidos" && Ajustes.a.rapidosCara === "isla"
        width: filaM.implicitWidth + 40
        height: ventana.alto
        x: Math.round((parent.width - width) / 2)
        // while the island is open, the notch hides inside it
        opacity: abierta ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Estilo.rapido } }
        Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; color: ventana.tono; bottomLeftRadius: 14; bottomRightRadius: 14 }
        // the two outward curves where the notch meets the frame's inner edge
        Item { y: ventana.marco; width: parent.width; height: parent.height - ventana.marco
            Orejas { lado: "arriba"; r: 12; color: ventana.tono } }
        Row {
            id: filaM
            anchors.centerIn: parent; anchors.verticalCenterOffset: Math.round(ventana.marco / 2); spacing: 12
            Row { visible: Reloj.conFecha; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                    text: Reloj.fechaBarra("ddd"); font.features: ({ "tnum": 1 }) }
                Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Paleta.acento; visible: !EnCurso.tipo
                    text: Reloj.fecha.getDate() } }
            Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto
                text: Reloj.hora() }
        }
        Pulsable { anchors.fill: parent
            onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : m.button === Qt.MiddleButton ? "hoy" : "rapidos")
            RuedaPasos { onPaso: (s) => ventana.ruedaVolumen(s) } }
    }

    // ── circles beside the notch
    Circulo {   // what's playing (its artwork) or the seal
        id: cIzq
        x: muesca.x - width - 30
        onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "lanzador" : ventana.reproductor ? "musica" : "hoy")
        ClippingRectangle { anchors.fill: parent; anchors.margins: 3; radius: width / 2; color: "transparent"; visible: !!ventana.reproductor
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 64
                source: ventana.reproductor ? (ventana.reproductor.trackArtUrl || "") : ""
                IconoM { anchors.centerIn: parent; text: "music_note"; tam: parent.width * 0.6; color: Paleta.suave; visible: parent.status !== Image.Ready } } }
        Text { anchors.centerIn: parent; visible: !ventana.reproductor; text: Signos.distro; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }   // (the Arch seal, not swapped for Material)
    }
    Circulo {   // network
        id: cDer
        x: muesca.x + muesca.width + 30
        onPulsado: Paneles.abrir("rapidos", "wifi")
        IconoM { anchors.centerIn: parent; tam: 16; color: Paleta.texto
            text: Signos.red }
    }
    Circulo {   // battery (laptops): a pill with its figure, beside quick settings
        id: cBat
        visible: Signos.hayBateria
        width: filaBat.implicitWidth + 18
        x: cAjustes.x - width - 8
        onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "sistema" : "rapidos")
        Row { id: filaBat; anchors.centerIn: parent; spacing: 4
            IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 15; text: Signos.bateria; color: Signos.bateriaBaja ? Paleta.error : Paleta.texto }
            Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Signos.bateriaBaja ? Paleta.error : Paleta.texto
                text: Signos.bateriaPct + "%" } }
    }
    Circulo {   // quick settings, top right
        id: cAjustes
        x: parent.width - ventana.marco - width - 14
        marcado: Paneles.abierto === "rapidos"
        onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "rapidos")
        IconoM { anchors.centerIn: parent; text: "tune"; tam: 16; color: cAjustes.marcado ? Paleta.sobreAcento : Paleta.texto }
    }
}
