import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Editor en directo de un widget (modo edición, botón 󰒓 o clic en el widget): todas sus opciones al lado del widget,
// en el lado contrario de la pantalla para no taparlo. Cada cambio se ve al momento en el escritorio (Widgets_.probar);
// se guarda al elegir otro widget, cerrar el editor o pulsar «Hecho».
// También lo coloca de un toque en una de las 9 posiciones (esquinas, bordes y centro) con los márgenes de la pantalla.
Tarjeta {
    id: raiz
    required property var ventana          // la capa de widgets de esta pantalla (márgenes)
    property var item: null                // el delegado del widget elegido
    readonly property var d: item ? item.vivo : ({})
    readonly property int i: item ? item.modelData.i : -1
    readonly property var vs: Cat.variantes(d.tipo)
    readonly property bool redondo: Cat.redondo(d)
    readonly property bool enBorde: item ? item.enBorde : false
    sombra: true
    z: 100                                 // por encima de todos los widgets
    opacidad: 0.95                         // la capa de widgets no se desenfoca: casi opaco para leerse
    width: 360
    height: Math.min(ventana.height - ventana.margenArriba - ventana.margenAbajo - 40, contenido.implicitHeight + 32)
    // en el lado contrario al widget, centrado en vertical
    x: item && item.x + item.width / 2 > ventana.width / 2 ? ventana.margenIzq + 24 : ventana.width - width - ventana.margenDer - 24
    y: (ventana.height - height) / 2
    Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }

    function probar(k, v) { Widgets_.probar(i, k, v) }
    // 9 posiciones: centro del widget a margen igual de los bordes (como «Ordenar»)
    function colocar(cx, cy) {
        const W = ventana.width, H = ventana.height, m = Ajustes.a.widgetsMargen, w = item.width, h = item.height
        const x = cx < 0 ? ventana.margenIzq + m + w / 2 : cx > 0 ? W - ventana.margenDer - m - w / 2 : W / 2
        const y = cy < 0 ? ventana.margenArriba + m + h / 2 : cy > 0 ? H - ventana.margenAbajo - m - h / 2 : H / 2
        Widgets_.mover(i, x / W, y / H, ventana.modelData.name)
    }

    Flickable {
        anchors.fill: parent; anchors.margins: 16
        contentHeight: contenido.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: contenido
            width: parent.width; spacing: 14
            // cabecera
            Item {
                width: parent.width; height: 34
                Row { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                    Icono { text: Cat.icono(raiz.d.tipo) || ""; tam: 20; color: Paleta.acento; anchors.verticalCenter: parent.verticalCenter }
                    Texto { text: Cat.nombre(raiz.d.tipo) || ""; font.pixelSize: 17; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
                Boton { anchors.right: parent.right; icono: "󰅖"; implicitWidth: 34; onPulsado: Widgets_.elegir(-1) }
            }
            Texto { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 12; color: Paleta.suave
                text: "Los cambios se ven al momento en el escritorio" }
            // estilo: todos a la vista
            Column {
                visible: raiz.vs.length > 1; width: parent.width; spacing: 6
                Texto { text: "Estilo"; font.weight: Font.Medium }
                Flow { width: parent.width; spacing: 6
                    Repeater { model: raiz.vs
                        Boton { required property var modelData; texto: modelData[1]; implicitHeight: 30
                            activo: (raiz.d.variante || raiz.vs[0][0]) === modelData[0]; onPulsado: raiz.probar("variante", modelData[0]) } } }
            }
            // sitio: 9 posiciones
            Column {
                visible: !raiz.enBorde; width: parent.width; spacing: 6
                Texto { text: "Colocar"; font.weight: Font.Medium }
                Grid { columns: 3; spacing: 6
                    Repeater { model: 9
                        Boton { required property int index; implicitWidth: 44; implicitHeight: 30
                            icono: ["󰁛", "󰁝", "󰁜", "󰁍", "󰝤", "󰁔", "󰁂", "󰁅", "󰁃"][index]
                            onPulsado: raiz.colocar(index % 3 - 1, Math.floor(index / 3) - 1) } } }
            }
            // tamaño, opacidad y giro (comunes)
            Repeater {
                model: (raiz.enBorde ? [] : [["escala", "Tamaño", 0.5, 2.5, 0.05, 1, "%"]]).concat([["opacidad", "Opacidad", 0.2, 1, 0.05, 1, "%"]])
                delegate: filaNumero
            }
            // las opciones propias (solo las que valen para su estilo)
            Repeater {
                model: Cat.opcionesDe(raiz.d).filter(o => o[0] !== "imagenCarpeta")
                Loader {
                    required property var modelData
                    width: contenido.width
                    readonly property var o: modelData
                    sourceComponent: o[1] === "si" ? filaSi : o[1] === "op" ? filaOp : o[1] === "num" ? filaNum : o[0] === "imagenRuta" ? filaImagen : filaTexto
                }
            }
            Boton { width: parent.width; icono: "󰒓"; texto: "Más en el Centro"; onPulsado: { const n = raiz.i; Widgets_.editando = false; Paneles.abrir("centro", "widgets:" + n) } }
        }
    }

    // ── filas ──
    Component { id: filaNumero   // [clave, nombre, mín, máx, paso, de serie, unidad]
        Column {
            required property var modelData
            readonly property var o: modelData
            readonly property real val: raiz.d[o[0]] !== undefined ? raiz.d[o[0]] : o[5]
            width: contenido.width; spacing: 6
            Item { width: parent.width; height: 20
                Texto { text: o[1]; font.weight: Font.Medium }
                Texto { anchors.right: parent.right; text: o[6] === "%" ? Math.round(val * 100) + " %" : String(val); color: Paleta.suave } }
            Deslizador { width: parent.width; valor: (val - o[2]) / (o[3] - o[2])
                onMovido: (t) => raiz.probar(o[0], Math.round((o[2] + t * (o[3] - o[2])) / o[4]) * o[4]) }
        }
    }
    Component { id: filaSi
        Item {
            readonly property var o: parent ? parent.o : []
            height: 30
            Texto { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; wrapMode: Text.WordWrap; text: o[2] || "" }
            Interruptor { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                marcado: !!Cat.opcion(raiz.d, o[0]); onCambiado: (v) => raiz.probar(o[0], v) }
        }
    }
    Component { id: filaOp
        Column {
            readonly property var o: parent ? parent.o : []
            spacing: 6
            Texto { text: o[2] || ""; font.weight: Font.Medium }
            Flow { width: parent.width; spacing: 6
                Repeater { model: o[4] || []
                    Boton { required property var modelData; texto: modelData[1]; implicitHeight: 28
                        activo: Cat.opcion(raiz.d, o[0]) === modelData[0]; onPulsado: raiz.probar(o[0], modelData[0]) } } }
        }
    }
    Component { id: filaNum
        Column {
            readonly property var o: parent ? parent.o : []
            readonly property real val: Cat.opcion(raiz.d, o[0]) || 0
            readonly property var r: o[4] || [0, 1, 1]
            spacing: 6
            Item { width: parent.width; height: 20
                Texto { width: parent.width - 60; elide: Text.ElideRight; text: o[2] || ""; font.weight: Font.Medium }
                Texto { anchors.right: parent.right; text: String(val); color: Paleta.suave } }
            Deslizador { width: parent.width; valor: (val - r[0]) / (r[1] - r[0])
                onMovido: (t) => raiz.probar(o[0], Math.round((r[0] + t * (r[1] - r[0])) / r[2]) * r[2]) }
        }
    }
    Component { id: filaTexto
        Column {
            readonly property var o: parent ? parent.o : []
            spacing: 6
            Texto { width: parent.width; wrapMode: Text.WordWrap; text: o[2] || ""; font.weight: Font.Medium }
            Rectangle { width: parent.width; height: 34; radius: Estilo.radioPeq; color: Paleta.capaAlta
                border.width: 1; border.color: entrada.activeFocus ? Paleta.acento : "transparent"
                TextInput { id: entrada; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                    color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: 14; clip: true
                    text: String(Cat.opcion(raiz.d, o[0]) || "")
                    onTextEdited: raiz.probar(o[0], text) } }
        }
    }
    Component { id: filaImagen
        Item {
            height: 34
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "Imagen o carpeta"; font.weight: Font.Medium }
            Boton { anchors.right: parent.right; texto: "Elegir…"; implicitHeight: 30; onPulsado: Paneles.abrir("imagenes", String(raiz.i)) }
        }
    }
}
