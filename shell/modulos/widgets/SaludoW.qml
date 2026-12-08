import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Saludo: «Buenos días / Buenas tardes / Buenas noches» con tu nombre (el de la cuenta, o el que escribas) y la fecha
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property int tam: Cat.opcion(datos, "tamano")
    // nombre: el de la opción o el «nombre completo» de la cuenta (su primera palabra); si no hay, el usuario
    property string cuenta: ""
    Process { running: true; command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: raiz.cuenta = text.trim().split(/\s+/)[0] || "" } }
    readonly property string nombre: String(Cat.opcion(datos, "nombre") || "").trim() || Estilo.mayus(cuenta || Quickshell.env("USER") || "")   // (el de la cuenta con mayúscula, como en el bloqueo: «ana» → «Ana»; el escrito, tal cual)
    readonly property int h: Reloj.fecha.getHours()
    readonly property string saludo: h >= 6 && h < 13 ? "Buenos días" : h >= 13 && h < 21 ? "Buenas tardes" : "Buenas noches"
    readonly property string kanji: h >= 6 && h < 13 ? "朝" : h >= 13 && h < 21 ? "昼" : "夜"
    implicitWidth: col.implicitWidth + (conFoto ? tam * 2.1 : 0) + (fondo.visible ? 48 : 0); implicitHeight: Math.max(col.implicitHeight, conFoto ? tam * 1.7 : 0) + (fondo.visible ? 36 : 0)
    Tarjeta { id: fondo; anchors.fill: parent; visible: raiz.datos.fondo === true; sombra: false }
    // tu foto (~/.face, la misma de la pantalla de bloqueo), redonda, a la izquierda; si no hay, nada
    readonly property bool conFoto: Cat.opcion(datos, "foto") && foto.status === Image.Ready
    ClippingRectangle {
        id: marcoFoto; visible: raiz.conFoto
        width: raiz.tam * 1.7; height: width; radius: width / 2; color: "transparent"
        anchors.verticalCenter: col.verticalCenter; anchors.right: col.left; anchors.rightMargin: raiz.tam * 0.4
        Image { id: foto; anchors.fill: parent; source: Cat.opcion(raiz.datos, "foto") && Irokai.cara ? Irokai.url(Irokai.cara) : ""
            fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(256, 256); cache: false }
    }
    Column {
        id: col; anchors.centerIn: parent; anchors.horizontalCenterOffset: raiz.conFoto ? (marcoFoto.width + raiz.tam * 0.4) / 2 : 0; spacing: 4
        Row {
            spacing: raiz.tam * 0.3
            Texto { visible: Cat.opcion(raiz.datos, "kanji"); text: raiz.kanji; font.pixelSize: raiz.tam; font.bold: true; color: raiz.ac; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: raiz.saludo + (raiz.nombre ? ", " + raiz.nombre : ""); font.pixelSize: raiz.tam; font.weight: Font.Light; font.family: Estilo.fuenteTitulo
                color: Fondo.tinta(0.95); style: Text.Raised; styleColor: Fondo.sombraTinta }
        }
        Texto { text: Estilo.fechaLarga(Reloj.fecha); font.pixelSize: Math.max(13, raiz.tam * 0.32); color: Fondo.tinta(0.75); style: Text.Raised; styleColor: Fondo.sombraTinta }
    }
}
