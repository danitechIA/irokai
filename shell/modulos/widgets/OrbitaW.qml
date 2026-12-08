import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Reloj con órbita: un círculo de puntos que es el día entero (arriba, mediodía; abajo, medianoche), el sol (o la luna)
// en el centro y un punto que recorre la órbita con la hora. Al lado, la hora grande, la fecha y la próxima salida o puesta del sol.
// Se mueve una vez por minuto (Reloj.fecha): no gasta nada.
Item {
    id: raiz
    property var datos: ({})
    readonly property date f: Reloj.fecha
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property bool en: Cat.opcion(datos, "idioma") === "en"
    function tinta(c, a) { return c === "acento" ? Paleta.alfa(Paleta.acento, a) : c === "secundario" ? Paleta.alfa(Paleta.secundario, a)
                              : c === "terciario" ? Paleta.alfa(Paleta.terciario, a) : c === "negro" ? Qt.rgba(0.07, 0.07, 0.08, a)
                              : c === "blanco" ? Qt.rgba(1, 1, 1, a) : Fondo.tinta(a) }
    readonly property color col: tinta(Cat.opcion(datos, "colorTexto"), 0.95)
    readonly property color sub: tinta(Cat.opcion(datos, "colorTexto"), 0.62)
    readonly property color ac: tinta(Cat.opcion(datos, "colorOrbita"), 1)
    readonly property real fraccion: (f.getHours() * 60 + f.getMinutes()) / 1440
    // sol de día y luna de noche: con los datos del tiempo si los hay; si no, de 7:00 a 20:00
    readonly property var hoy: Tiempo.hay && Tiempo.datos.dias && Tiempo.datos.dias.length ? Tiempo.datos.dias[0] : null
    readonly property string sale: hoy ? hoy.sale : "07:00"
    readonly property string pone: hoy ? hoy.pone : "20:00"
    readonly property string ahora: ("0" + f.getHours()).slice(-2) + ":" + ("0" + f.getMinutes()).slice(-2)
    readonly property bool deDia: ahora >= sale && ahora < pone
    readonly property real r: tam * 0.5
    readonly property var diasEs: ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
    readonly property var diasEn: ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    implicitWidth: dial.width + texto.implicitWidth + tam * 0.3; implicitHeight: Math.max(dial.height, texto.implicitHeight)

    Item {
        id: dial
        width: raiz.tam; height: raiz.tam; anchors.verticalCenter: parent.verticalCenter
        // 36 puntos: los que ya han pasado hoy, más visibles
        Repeater {
            model: 36
            Rectangle {
                required property int index
                readonly property real a: (index / 36) * 2 * Math.PI - Math.PI / 2 + Math.PI   // 0 h abajo
                readonly property bool pasado: index / 36 <= raiz.fraccion
                width: pasado ? 4 : 3; height: width; radius: width / 2
                x: raiz.r + (raiz.r - 6) * Math.cos(a) - width / 2; y: raiz.r + (raiz.r - 6) * Math.sin(a) - height / 2
                color: Paleta.alfa(raiz.ac, pasado ? 0.85 : 0.3)
            }
        }
        // la hora actual en la órbita
        Rectangle {
            readonly property real a: raiz.fraccion * 2 * Math.PI - Math.PI / 2 + Math.PI
            width: 10; height: 10; radius: 5; color: raiz.ac
            x: raiz.r + (raiz.r - 6) * Math.cos(a) - 5; y: raiz.r + (raiz.r - 6) * Math.sin(a) - 5
            border.width: 2; border.color: Paleta.alfa(raiz.ac, 0.35)
        }
        Icono { anchors.centerIn: parent; text: raiz.deDia ? "󰖙" : "󰖔"; tam: raiz.tam * 0.28; color: raiz.ac }
    }
    Column {
        id: texto
        anchors.left: dial.right; anchors.leftMargin: raiz.tam * 0.3; anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Texto { text: Qt.formatDateTime(raiz.f, Ajustes.a.reloj24 ? "HH:mm" : "h:mm"); font.pixelSize: raiz.tam * 0.42; font.weight: Font.Light
            font.letterSpacing: raiz.tam * 0.02; color: raiz.col }
        Texto { text: (raiz.en ? raiz.diasEn : raiz.diasEs)[raiz.f.getDay()] + ", " + raiz.f.getDate() + "/" + (raiz.f.getMonth() + 1)
            font.pixelSize: Math.max(11, raiz.tam * 0.1); color: raiz.sub }
        Row {
            visible: Cat.opcion(raiz.datos, "sol"); spacing: 6
            Icono { text: raiz.deDia ? "󰖚" : "󰖜"; tam: Math.max(12, raiz.tam * 0.1); color: raiz.sub }
            Texto { font.pixelSize: Math.max(11, raiz.tam * 0.09); color: raiz.sub
                text: raiz.deDia ? (raiz.en ? "Sunset " : "Atardecer ") + raiz.pone : (raiz.en ? "Sunrise " : "Amanecer ") + raiz.sale }
        }
    }
}
