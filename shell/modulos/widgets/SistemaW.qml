import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Sistema: anillos (CPU, RAM, temperatura, GPU), barras o gráficas de los últimos 2 minutos; red opcional.
// Se mide solo mientras se ve (Sistema.usuarios).
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string v: datos.variante || "anillos"
    readonly property bool conTemp: Cat.opcion(datos, "temperatura") && Sistema.temperatura > 0
    readonly property bool conGpu: Cat.opcion(datos, "gpu") && Sistema.gpu >= 0
    readonly property bool conRed: Cat.opcion(datos, "red")
    readonly property bool conDisco: Cat.opcion(datos, "disco")
    // disco del sistema (/): se mira con df cada 2 minutos, solo si está puesto
    property real disco: -1
    Process { id: df; running: raiz.conDisco; command: ["timeout", "10", "df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
            if (l.length === 2 && l[0] > 0) raiz.disco = l[1] / l[0] } } }
    Timer { interval: 120000; repeat: true; running: raiz.conDisco; onTriggered: df.running = true }
    // [nombre, fracción 0..1, texto, clave del historial]
    readonly property var medidas: [["CPU", Sistema.cpu, Math.round(Sistema.cpu * 100) + "%", "cpu"],
                                    ["RAM", Sistema.ram, Math.round(Sistema.ram * 100) + "%", "ram"]]
        .concat(conTemp ? [["TEMP", Math.min(1, Sistema.temperatura / 100), Math.round(Sistema.temperatura) + "°", ""]] : [])
        .concat(conGpu ? [["GPU", Sistema.gpu, Math.round(Sistema.gpu * 100) + "%", "gpu"]] : [])
        .concat(conDisco && disco >= 0 ? [["DISCO", disco, Math.round(disco * 100) + "%", ""]] : [])
    readonly property int altoRed: conRed ? 34 : 0
    implicitWidth: v === "anillos" ? Math.max(200, 32 + medidas.length * 102) : 330
    implicitHeight: (v === "anillos" ? 140 : v === "barras" ? 40 + medidas.length * 30 : 52 + medidas.length * 46) + altoRed
    // mide solo mientras se ve (con ventanas encima la capa de widgets se esconde)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    property bool pide: false
    function pedir(si) { if (si !== pide) { Sistema.usuarios += si ? 1 : -1; pide = si } }
    onALaVistaChanged: pedir(aLaVista)
    Component.onCompleted: pedir(aLaVista)
    Component.onDestruction: pedir(false)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 10; text: "Sistema"; font.pixelSize: 10; color: raiz.ac }

    // Anillos HUD
    Row {
        visible: raiz.v === "anillos"
        anchors.horizontalCenter: parent.horizontalCenter; y: 34; spacing: 22
        Repeater {
            model: raiz.v === "anillos" ? raiz.medidas : []
            Item {
                id: anillo
                required property var modelData
                required property int index
                width: 80; height: 80
                readonly property color c: Estilo.tono(index + raiz.nTono)
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Paleta.alfa(anillo.c, 0.18); strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: 40; centerY: 40; radiusX: 34; radiusY: 34; startAngle: 135; sweepAngle: 270 } }
                    ShapePath { strokeColor: anillo.c; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: 40; centerY: 40; radiusX: 34; radiusY: 34; startAngle: 135; sweepAngle: 270 * Math.max(0, Math.min(1, anillo.modelData[1])) } }
                    // (sin animar: la cifra cambia cada 2 s y animarla 450 ms eran ~65 fotogramas de toda la capa de widgets cada
                    //  vez, con el escritorio quieto; ahora 1. 04/12/2026, dev/rendimiento.py)
                }
                Column { anchors.centerIn: parent
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: anillo.modelData[2]; font.bold: true; font.pixelSize: 16; color: anillo.c }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: anillo.modelData[0]; font.pixelSize: 9; color: Paleta.suave } }
            }
        }
    }

    // Barras horizontales
    Column {
        visible: raiz.v === "barras"
        x: 16; y: 32; width: parent.width - 32; spacing: 12
        Repeater {
            model: raiz.v === "barras" ? raiz.medidas : []
            Item {
                id: barra
                required property var modelData
                required property int index
                width: parent.width; height: 18
                readonly property color c: Estilo.tono(index + raiz.nTono)
                Texto { width: 44; anchors.verticalCenter: parent.verticalCenter; text: barra.modelData[0]; font.pixelSize: 10; color: Paleta.suave }
                Rectangle {
                    x: 48; width: parent.width - 48 - 52; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: Paleta.alfa(barra.c, 0.18)
                    Rectangle { width: parent.width * Math.max(0, Math.min(1, barra.modelData[1])); height: parent.height; radius: 4; color: barra.c }   // (sin animar, como el anillo)
                }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: barra.modelData[2]; font.bold: true; color: barra.c }
            }
        }
    }

    // Gráficas (último par de minutos)
    Column {
        visible: raiz.v === "grafica"
        x: 16; y: 32; width: parent.width - 32; spacing: 10
        Repeater {
            model: raiz.v === "grafica" ? raiz.medidas : []
            Item {
                id: graf
                required property var modelData
                required property int index
                width: parent.width; height: 36
                readonly property color c: Estilo.tono(index + raiz.nTono)
                readonly property var serie: graf.modelData[3] ? Sistema.historial[graf.modelData[3]] : []
                Texto { text: graf.modelData[0]; font.pixelSize: 10; color: Paleta.suave }
                Texto { anchors.right: parent.right; text: graf.modelData[2]; font.bold: true; color: graf.c }
                Linea { y: 14; width: parent.width; height: 22; serie: graf.serie; maximo: 1; color: graf.c }
            }
        }
    }

    // Red: bajada y subida
    Item {
        visible: raiz.conRed
        x: 16; width: parent.width - 32; height: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        Linea { anchors.fill: parent; serie: Sistema.historial.bajada; maximo: Math.max(1, ...Sistema.historial.bajada, ...Sistema.historial.subida); color: Paleta.alfa(raiz.ac, 0.6); relleno: false }
        Row { anchors.verticalCenter: parent.verticalCenter; spacing: 14
            Texto { text: "󰇚 " + Sistema.bonito(Sistema.bajada); font.pixelSize: 11 }
            Texto { text: "󰕒 " + Sistema.bonito(Sistema.subida); font.pixelSize: 11; color: Paleta.suave } }
    }

    // Línea de una serie (0..maximo) con relleno suave debajo
    component Linea: Shape {
        id: l
        property var serie: []
        property real maximo: 1
        property color color: "white"
        property bool relleno: true
        preferredRendererType: Shape.CurveRenderer
        readonly property var puntos: {
            const n = serie.length, r = []
            for (let i = 0; i < n; i++) r.push(Qt.point(n < 2 ? 0 : i * width / 59 + (60 - n) * width / 59, height - height * Math.min(1, serie[i] / maximo)))
            return r
        }
        ShapePath { strokeColor: "transparent"; fillColor: l.relleno ? Paleta.alfa(l.color, 0.15) : "transparent"
            PathPolyline { path: l.puntos.length > 1 ? [Qt.point(l.puntos[0].x, l.height)].concat(l.puntos).concat([Qt.point(l.width, l.height)]) : [] } }
        ShapePath { strokeColor: l.color; strokeWidth: 1.5; fillColor: "transparent"
            PathPolyline { path: l.puntos } }
    }
}
