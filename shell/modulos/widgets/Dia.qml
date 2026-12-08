import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// «Día» (como el de Irokai 2): el día de la semana en letras grandes y espaciadas, y debajo la fecha y la hora.
// Letra, grosor del texto pequeño, idioma, qué se ve, kanji, caja suave detrás, tamaño y dos colores (letras y texto pequeño).
Item {
    id: raiz
    property var datos: ({})
    implicitWidth: caja.implicitWidth; implicitHeight: caja.implicitHeight
    readonly property var kanjis: ["日", "月", "火", "水", "木", "金", "土"]
    readonly property var diasEs: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    readonly property var diasEn: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    readonly property var mesesEs: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
    readonly property var mesesEn: ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    readonly property date f: Reloj.fecha
    readonly property string letra: Cat.opcion(datos, "letra")
    readonly property bool negrita: Cat.opcion(datos, "peso") === "negrita"
    readonly property bool en: Cat.opcion(datos, "idioma") === "en"
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property bool caja_: Cat.opcion(datos, "sombra")
    function tinta(c) { return c === "acento" ? Paleta.acento : c === "secundario" ? Paleta.secundario : c === "terciario" ? Paleta.terciario
                              : c === "negro" ? "#111111" : c === "blanco" ? Qt.rgba(1, 1, 1, 0.95) : Fondo.tinta(0.95) }   // auto: según lo claro del fondo
    readonly property color col: tinta(Cat.opcion(datos, "colorTexto"))
    readonly property color sub: Cat.opcion(datos, "colorTexto2") === "igual" ? col : tinta(Cat.opcion(datos, "colorTexto2"))
    readonly property string familiaPeq: letra === "Irokai Display" || letra === "Irokai Display Bold" ? Estilo.fuente : letra
    readonly property int tamPeq: Math.max(14, Math.floor(tam * 0.28))
    readonly property string hora: Qt.formatDateTime(f, Ajustes.a.reloj24 ? "HH:mm" : "h:mm AP")
    readonly property string fecha: ("0" + f.getDate()).slice(-2) + " " + (en ? mesesEn : mesesEs)[f.getMonth()].toUpperCase() + " " + f.getFullYear()

    Rectangle {
        anchors.fill: parent; visible: raiz.caja_; radius: raiz.tam * 0.5
        color: Paleta.alfa(Paleta.superficie, 0.5)
    }
    Column {
        id: caja
        readonly property real margen: raiz.caja_ ? raiz.tam * 0.3 : 0
        padding: margen; spacing: raiz.tam * 0.18
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: raiz.tam * 0.25
            Texto { visible: Cat.opcion(raiz.datos, "kanji"); anchors.verticalCenter: parent.verticalCenter
                text: raiz.kanjis[raiz.f.getDay()]; font.pixelSize: raiz.tam * 0.7; font.bold: true; color: Paleta.acento }
            Texto {
                text: (raiz.en ? raiz.diasEn : raiz.diasEs)[raiz.f.getDay()].toUpperCase()
                font.family: raiz.letra; font.pixelSize: raiz.tam; font.letterSpacing: raiz.tam * 0.28
                color: raiz.col
            }
        }
        Texto {
            visible: Cat.opcion(raiz.datos, "fecha"); anchors.horizontalCenter: parent.horizontalCenter
            text: raiz.fecha; font.family: raiz.familiaPeq; font.pixelSize: raiz.tamPeq; font.letterSpacing: raiz.tamPeq * 0.3
            font.weight: raiz.negrita ? Font.Bold : Font.Normal; color: raiz.sub
        }
        Texto {
            visible: Cat.opcion(raiz.datos, "hora"); anchors.horizontalCenter: parent.horizontalCenter
            text: "-  " + raiz.hora + "  -"; font.family: raiz.familiaPeq; font.pixelSize: raiz.tamPeq; font.letterSpacing: raiz.tamPeq * 0.3
            font.weight: raiz.negrita ? Font.Bold : Font.Normal; color: raiz.sub
        }
    }
}
