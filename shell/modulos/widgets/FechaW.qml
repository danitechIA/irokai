import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Fecha «de revista»: el día del mes enorme, el mes al lado, el día de la semana pequeño y espaciado encima,
// esquinas de encuadre y, abajo, el año y el día del año («DÍA 339 / 365»).
Item {
    id: raiz
    property var datos: ({})
    readonly property date f: Reloj.fecha
    readonly property bool en: Cat.opcion(datos, "idioma") === "en"
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property string letra: Cat.opcion(datos, "letra")
    readonly property var diasEs: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    readonly property var diasEn: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    readonly property var mesesEs: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    readonly property var mesesEn: ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
    function tinta(c, a) { return c === "acento" ? Paleta.alfa(Paleta.acento, a) : c === "secundario" ? Paleta.alfa(Paleta.secundario, a)
                              : c === "terciario" ? Paleta.alfa(Paleta.terciario, a) : c === "negro" ? Qt.rgba(0.07, 0.07, 0.08, a)
                              : c === "blanco" ? Qt.rgba(1, 1, 1, a) : Fondo.tinta(a) }
    readonly property color col: tinta(Cat.opcion(datos, "colorTexto"), 0.96)
    readonly property color sub: tinta(Cat.opcion(datos, "colorTexto"), 0.6)
    readonly property color marco: tinta(Cat.opcion(datos, "colorMarco"), 0.85)
    readonly property bool bisiesto: (f.getFullYear() % 4 === 0 && f.getFullYear() % 100 !== 0) || f.getFullYear() % 400 === 0
    readonly property int diaAno: Math.round((new Date(f.getFullYear(), f.getMonth(), f.getDate()) - new Date(f.getFullYear(), 0, 0)) / 86400000)
    readonly property int peq: Math.max(10, Math.round(tam * 0.11))
    implicitWidth: fila.width + tam * 0.5; implicitHeight: dia.height + peq * 6

    // esquinas de encuadre (arriba a la izquierda y abajo a la izquierda del número)
    Item {
        visible: Cat.opcion(raiz.datos, "marco")
        x: 0; y: semana.height + raiz.peq * 0.6; width: raiz.tam * 0.16; height: width
        Rectangle { width: parent.width; height: 2; color: raiz.marco }
        Rectangle { width: 2; height: parent.height; color: raiz.marco }
    }
    Item {
        visible: Cat.opcion(raiz.datos, "marco")
        x: dia.x + dia.width + raiz.tam * 0.02; y: fila.y + fila.height - height; width: raiz.tam * 0.16; height: width
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: raiz.marco }
        Rectangle { anchors.right: parent.right; width: 2; height: parent.height; color: raiz.marco }
    }
    Texto {
        id: semana
        anchors.right: fila.right
        text: (raiz.en ? raiz.diasEn : raiz.diasEs)[raiz.f.getDay()].toUpperCase()
        font.pixelSize: raiz.peq; font.letterSpacing: raiz.peq * 0.35; font.weight: Font.DemiBold; color: raiz.sub
    }
    Row {
        id: fila
        x: raiz.tam * 0.25; y: semana.height + raiz.peq * 1.2; spacing: raiz.tam * 0.22
        Texto {
            id: dia
            text: raiz.f.getDate(); font.family: raiz.letra || Estilo.fuente
            font.pixelSize: raiz.tam; font.weight: Font.Bold; color: raiz.col
        }
        Texto {
            anchors.verticalCenter: dia.verticalCenter
            text: (raiz.en ? raiz.mesesEn : raiz.mesesEs)[raiz.f.getMonth()].toUpperCase()
            font.family: raiz.letra || Estilo.fuente
            font.pixelSize: Math.round(raiz.tam * 0.3); font.weight: Font.Medium; color: raiz.col
        }
    }
    Texto {
        visible: Cat.opcion(raiz.datos, "ano")
        x: dia.x + dia.width + raiz.tam * 0.24; y: fila.y + fila.height + raiz.peq * 0.6
        text: raiz.f.getFullYear(); font.pixelSize: raiz.peq; font.weight: Font.DemiBold; font.letterSpacing: raiz.peq * 0.2; color: raiz.sub
    }
    Texto {
        visible: Cat.opcion(raiz.datos, "diaDelAno")
        anchors.right: fila.right; y: fila.y + fila.height + raiz.peq * 0.6
        text: (raiz.en ? "DAY " : "DÍA ") + raiz.diaAno + " / " + (raiz.bisiesto ? 366 : 365)
        font.pixelSize: Math.max(9, raiz.peq * 0.85); font.letterSpacing: raiz.peq * 0.2; color: raiz.sub
    }
}
