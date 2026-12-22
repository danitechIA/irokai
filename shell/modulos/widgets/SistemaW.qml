import QtQuick
import QtQuick.Shapes
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// System: rings (CPU, RAM, temperature, GPU), bars or graphs of the last 2 minutes; network optional.
// Only measured while visible (Sistema.usuarios).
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
    readonly property real disco: Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : -1
    // [name, fraction 0..1, text, history key]. The Repeaters below take its LENGTH: with the list itself as the model, every
    // reading (three times each 2 s) destroyed and rebuilt all the meters to change a number
    readonly property var vacia: ["", 0, "", ""]
    readonly property var medidas: [["CPU", Sistema.cpu, Math.round(Sistema.cpu * 100) + "%", "cpu"],
                                    ["RAM", Sistema.ram, Math.round(Sistema.ram * 100) + "%", "ram"]]
        .concat(conTemp ? [["TEMP", Math.min(1, Sistema.temperatura / 100), Math.round(Sistema.temperatura) + "°", ""]] : [])
        .concat(conGpu ? [["GPU", Sistema.gpu, Math.round(Sistema.gpu * 100) + "%", "gpu"]] : [])
        .concat(conDisco && disco >= 0 ? [[Idioma.t("DISCO"), disco, Math.round(disco * 100) + "%", ""]] : [])
    readonly property int altoRed: conRed ? 34 : 0
    implicitWidth: v === "anillos" ? Math.max(200, 32 + medidas.length * 102) : 330
    implicitHeight: (v === "anillos" ? 140 : v === "barras" ? 40 + medidas.length * 30 : 52 + medidas.length * 46) + altoRed
    // measures only while visible (with windows on top the widget layer hides)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    property bool pide: false
    property bool pideDisco: false
    function pedir(si) {
        if (si !== pide) { Sistema.usuarios += si ? 1 : -1; pide = si }
        const d = si && conDisco; if (d !== pideDisco) { Sistema.usuariosDisco += d ? 1 : -1; pideDisco = d }
    }
    onALaVistaChanged: pedir(aLaVista)
    onConDiscoChanged: pedir(aLaVista)
    Component.onCompleted: pedir(aLaVista)
    Component.onDestruction: pedir(false)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 10; text: Idioma.t("Sistema"); font.pixelSize: 10; color: raiz.ac }

    // Rings
    Row {
        visible: raiz.v === "anillos"
        anchors.horizontalCenter: parent.horizontalCenter; y: 34; spacing: 22
        Repeater {
            model: raiz.v === "anillos" ? raiz.medidas.length : 0
            Item {
                id: anillo
                readonly property var modelData: raiz.medidas[index] || raiz.vacia
                required property int index
                width: 80; height: 80
                readonly property color c: Estilo.tono(index + raiz.nTono)
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Paleta.alfa(anillo.c, 0.18); strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: 40; centerY: 40; radiusX: 34; radiusY: 34; startAngle: 135; sweepAngle: 270 } }
                    ShapePath { strokeColor: anillo.c; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: 40; centerY: 40; radiusX: 34; radiusY: 34; startAngle: 135; sweepAngle: 270 * Math.max(0, Math.min(1, anillo.modelData[1])) } }
                    // (not animated: the number changes every 2 s and a 450 ms animation meant ~65 frames of the whole widget layer each
                    // time with the desktop idle; now 1. dev/rendimiento.py)
                }
                Column { anchors.centerIn: parent
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: anillo.modelData[2]; font.bold: true; font.pixelSize: 16; color: anillo.c }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: anillo.modelData[0]; font.pixelSize: 9; color: Paleta.suave } }
            }
        }
    }

    // Horizontal bars
    Column {
        visible: raiz.v === "barras"
        x: 16; y: 32; width: parent.width - 32; spacing: 12
        Repeater {
            model: raiz.v === "barras" ? raiz.medidas.length : 0
            Item {
                id: barra
                readonly property var modelData: raiz.medidas[index] || raiz.vacia
                required property int index
                width: parent.width; height: 18
                readonly property color c: Estilo.tono(index + raiz.nTono)
                Texto { width: 44; anchors.verticalCenter: parent.verticalCenter; text: barra.modelData[0]; font.pixelSize: 10; color: Paleta.suave }
                Rectangle {
                    x: 48; width: parent.width - 48 - 52; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: Paleta.alfa(barra.c, 0.18)
                    Rectangle { width: parent.width * Math.max(0, Math.min(1, barra.modelData[1])); height: parent.height; radius: 4; color: barra.c }   // (not animated, like the ring)
                }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: barra.modelData[2]; font.bold: true; color: barra.c }
            }
        }
    }

    // Graphs (last couple of minutes)
    Column {
        visible: raiz.v === "grafica"
        x: 16; y: 32; width: parent.width - 32; spacing: 10
        Repeater {
            model: raiz.v === "grafica" ? raiz.medidas.length : 0
            Item {
                id: graf
                readonly property var modelData: raiz.medidas[index] || raiz.vacia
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

    // Network: down and up
    Item {
        visible: raiz.conRed
        x: 16; width: parent.width - 32; height: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        Linea { anchors.fill: parent; serie: Sistema.historial.bajada; maximo: Math.max(102400, ...Sistema.historial.bajada, ...Sistema.historial.subida); color: Paleta.alfa(raiz.ac, 0.6); relleno: false }
        Row { anchors.verticalCenter: parent.verticalCenter; spacing: 14
            Texto { text: "󰇚 " + Sistema.bonito(Sistema.bajada); font.pixelSize: 11 }
            Texto { text: "󰕒 " + Sistema.bonito(Sistema.subida); font.pixelSize: 11; color: Paleta.suave } }
    }

    // A series line (0..maximo) with a soft fill underneath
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
