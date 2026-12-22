import QtQuick
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Pomodoro: alternating work and break, with a notice when each one ends
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 230; implicitHeight: 230
    readonly property int trabajo: Cat.opcion(datos, "trabajo") * 60
    readonly property int descanso: Cat.opcion(datos, "descanso") * 60
    // the state lives in Pomodoros (one per widget, even if it shows on both displays)
    readonly property string uid: datos.uid || ("pomodoro" + (datos.i !== undefined ? datos.i : 0))
    readonly property var e: Pomodoros.de(uid, trabajo)
    readonly property bool enDescanso: e.descanso
    readonly property bool corriendo: e.corriendo
    readonly property int quedan: e.quedan
    onTrabajoChanged: Pomodoros.ajustarTrabajo(uid, trabajo)
    readonly property real progreso: 1 - quedan / Math.max(1, enDescanso ? descanso : trabajo)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false; radius: width / 2 }
    Canvas {
        id: arco; anchors.fill: parent; anchors.margins: 14
        property real p: raiz.progreso; onPChanged: requestPaint()
        property color c: raiz.enDescanso ? Paleta.terciario : raiz.ac; onCChanged: requestPaint()
        onPaint: { const x = getContext("2d"); x.reset(); x.lineWidth = 8; x.lineCap = "round"
            x.strokeStyle = Paleta.velo(0.1); x.beginPath(); x.arc(width / 2, height / 2, width / 2 - 6, 0, Math.PI * 2); x.stroke()
            x.strokeStyle = c; x.beginPath(); x.arc(width / 2, height / 2, width / 2 - 6, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * p); x.stroke() }
    }
    Column {
        anchors.centerIn: parent; spacing: 4
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.enDescanso ? Idioma.t("Descanso") : Idioma.t("Concentración"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(raiz.quedan / 60) + ":" + ("0" + raiz.quedan % 60).slice(-2); font.pixelSize: 42; font.weight: Font.Bold; font.family: Estilo.fuente }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Boton { icono: raiz.corriendo ? "󰏤" : "󰐊"; onPulsado: Pomodoros.alternar(raiz.uid, raiz.trabajo, raiz.descanso) }
            Boton { icono: "󰑐"; onPulsado: Pomodoros.reiniciar(raiz.uid, raiz.trabajo) } }
    }
}
