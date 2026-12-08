import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Barra «muesca» (barraCara «muesca», solo arriba): la del perfil «Muesca». Casi no hay barra: una
// muesca del color del marco cuelga del borde de arriba, en el centro, unida a él con dos curvas hacia fuera, con el
// día («Dom 6», el número en el primario) y la hora; a sus lados, dos círculos sueltos (la carátula de lo que suena, o
// el sello, y la red) y arriba a la derecha otro con los ajustes rápidos. Al pulsar la muesca sale de ella el centro de
// control (rapidosCara «isla»). Medidas tomadas de mirar otros escritorios; dibujo y código propios.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property int alto: aj.barraAlto
    readonly property int marco: aj.marcoPantalla ? aj.marcoGrosor : 0
    readonly property int circulo: 28
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual
    readonly property string letra: Estilo.fuente
    // el mismo tono que el marco: muesca y marco parecen una sola pieza
    readonly property color tono: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && aj.cristal ? Math.min(0.5, aj.barraOpacidad) : aj.barraOpacidad)
    readonly property bool abajo: false   // (siempre arriba; los paneles miran «abajo» de todas las barras)
    anchors { top: true; left: true; right: true }
    implicitHeight: alto
    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || Ajustes.a.barraAutoOcultar ? 0 : alto
    // «Ocultar la barra» también en esta forma (Ocultar.qml)
    margins { top: ocultar.mArriba; bottom: ocultar.mAbajo; left: ocultar.mIzq; right: ocultar.mDer }
    Ocultar { id: ocultar; ventana: ventana }
    // solo recibe clics en la muesca y en los círculos: el resto deja pasar el ratón al escritorio
    mask: Region { item: ocultar.escondida ? ocultar.franja : muesca; Region { item: ocultar.escondida ? null : cIzq } Region { item: ocultar.escondida ? null : cDer } Region { item: ocultar.escondida ? null : cAjustes } }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Component.onCompleted: Paneles.registrar("barra", ventana)
    Component.onDestruction: Paneles.quitarRegistro("barra", ventana)

    component Pulsable: MouseArea {
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    }
    // círculo suelto del color del marco con un borde fino
    component Circulo: Item {
        id: c
        default property alias dentro: centro.data
        property bool marcado: false
        signal pulsado(int boton)
        width: ventana.circulo; height: width
        y: Math.round((ventana.alto + ventana.marco - height) / 2)
        Rectangle { anchors.fill: parent; radius: width / 2
            color: c.marcado ? Paleta.acento : zC.containsMouse ? Qt.tint(ventana.tono, Paleta.alfa(Paleta.texto, 0.1)) : ventana.tono
            border.width: 1; border.color: Paleta.alfa(Paleta.texto, 0.12)
            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
        Item { id: centro; anchors.fill: parent }
        Pulsable { id: zC; anchors.fill: parent; onClicked: (m) => c.pulsado(m.button) }
    }

    // ── la muesca
    Item {
        id: muesca
        readonly property bool abierta: Paneles.abierto === "rapidos" && Ajustes.a.rapidosCara === "isla"
        width: filaM.implicitWidth + 40
        height: ventana.alto
        x: Math.round((parent.width - width) / 2)
        // mientras la isla está abierta, la muesca se esconde dentro de ella
        opacity: abierta ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Estilo.rapido } }
        Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; color: ventana.tono; bottomLeftRadius: 14; bottomRightRadius: 14 }
        // las dos curvas hacia fuera, donde la muesca se une al borde de dentro del marco
        Item { y: ventana.marco; width: parent.width; height: parent.height - ventana.marco
            Orejas { lado: "arriba"; r: 12; color: ventana.tono } }
        Row {
            id: filaM
            anchors.centerIn: parent; anchors.verticalCenterOffset: Math.round(ventana.marco / 2); spacing: 12
            Row { visible: Ajustes.a.barraFecha !== ""; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); color: Paleta.suave
                    text: Reloj.fechaBarra("ddd") }
                Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(12 * Ajustes.a.barraTexto / 13); font.weight: Font.DemiBold; color: Paleta.acento
                    text: Reloj.fecha.getDate() } }
            Text { anchors.verticalCenter: parent.verticalCenter; font.family: ventana.letra; font.pixelSize: Math.round(14 * Ajustes.a.barraTexto / 13); font.weight: Font.Bold; color: Paleta.texto
                text: Reloj.hora() }
        }
        Pulsable { anchors.fill: parent
            onClicked: (m) => Paneles.alternar(m.button === Qt.RightButton ? "notificaciones" : m.button === Qt.MiddleButton ? "hoy" : "rapidos")
            onWheel: (e) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
    }

    // ── los círculos a los lados de la muesca
    Circulo {   // lo que suena (su carátula) o el sello
        id: cIzq
        x: muesca.x - width - 30
        onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "lanzador" : ventana.reproductor ? "musica" : "hoy")
        ClippingRectangle { anchors.fill: parent; anchors.margins: 3; radius: width / 2; color: "transparent"; visible: !!ventana.reproductor
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 64
                source: ventana.reproductor ? (ventana.reproductor.trackArtUrl || "") : "" } }
        Text { anchors.centerIn: parent; visible: !ventana.reproductor; text: "󰣇"; font.family: Estilo.fuenteIconos; font.pixelSize: Math.round(15 * Ajustes.a.barraTexto / 13); color: Paleta.texto }   // (el sello de Arch, sin pasar a Material)
    }
    Circulo {   // la red
        id: cDer
        x: muesca.x + muesca.width + 30
        onPulsado: Paneles.abrir("centro", "red")
        IconoM { anchors.centerIn: parent; tam: 16; color: Paleta.texto
            text: Red.tipo === "cable" ? "lan" : Red.tipo === "wifi" ? ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][Math.min(4, Math.floor(Red.senal / 20))] : "signal_wifi_off" }
    }
    Circulo {   // los ajustes rápidos, arriba a la derecha
        id: cAjustes
        x: parent.width - ventana.marco - width - 14
        marcado: Paneles.abierto === "rapidos"
        onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "rapidos")
        IconoM { anchors.centerIn: parent; text: "tune"; tam: 16; color: cAjustes.marcado ? Paleta.sobreAcento : Paleta.texto }
    }
}
