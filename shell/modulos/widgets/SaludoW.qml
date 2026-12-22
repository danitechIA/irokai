import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Greeting: "Buenos días / Buenas tardes / Buenas noches" with your name (the account's, or one you type) and the date
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property int tam: Cat.opcion(datos, "tamano")
    // name: the option's, or the account's "full name" (its first word); failing that, the username
    property string cuenta: ""
    Process { running: true; command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: raiz.cuenta = text.trim().split(/\s+/)[0] || "" } }
    readonly property string nombre: String(Cat.opcion(datos, "nombre") || "").trim() || Estilo.mayus(cuenta || Quickshell.env("USER") || "")   // (the account name capitalised, as on the lock screen: "ana" → "Ana"; a typed name, as is)
    readonly property int h: Reloj.fecha.getHours()
    readonly property string saludo: h >= 6 && h < 13 ? Idioma.t("Buenos días") : h >= 13 && h < 21 ? Idioma.t("Buenas tardes") : Idioma.t("Buenas noches")
    readonly property string kanji: h >= 6 && h < 13 ? "朝" : h >= 13 && h < 21 ? "昼" : "夜"
    implicitWidth: col.implicitWidth + (conFoto ? tam * 2.1 : 0) + (fondo.visible ? 48 : 0); implicitHeight: Math.max(col.implicitHeight, conFoto ? tam * 1.7 : 0) + (fondo.visible ? 36 : 0)
    Tarjeta { id: fondo; anchors.fill: parent; visible: raiz.datos.fondo === true; sombra: false }
    // your picture (~/.face, the same as the lock screen), round, on the left; nothing if there isn't one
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
            Texto { visible: Cat.opcion(raiz.datos, "kanji"); text: raiz.kanji; font.pixelSize: raiz.tam; font.bold: true; color: fondo.visible ? raiz.ac : Fondo.legible(raiz.ac, raiz.datos); anchors.verticalCenter: parent.verticalCenter }
            Texto { text: raiz.saludo + (raiz.nombre ? ", " + raiz.nombre : ""); font.pixelSize: raiz.tam; font.weight: Font.Light; font.family: Estilo.fuenteTitulo
                color: fondo.visible ? Paleta.texto : Fondo.tinta(0.95, raiz.datos); style: fondo.visible ? Text.Normal : Text.Raised; styleColor: Fondo.sombraTinta(raiz.datos) }
        }
        Texto { text: Estilo.fechaLarga(Reloj.fecha); font.pixelSize: Math.max(13, raiz.tam * 0.32); color: fondo.visible ? Paleta.suave : Fondo.tinta(0.75, raiz.datos); style: fondo.visible ? Text.Normal : Text.Raised; styleColor: Fondo.sombraTinta(raiz.datos) }
    }
}
