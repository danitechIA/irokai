import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Imagen o pase de fotos de una carpeta en el escritorio: esquinas redondas, panorámica, polaroid (con pie de foto) o círculo.
// La imagen o la carpeta se eligen con el ratón (Centro → Widgets → «Elegir…», o el botón «Imagen» en modo edición).
Item {
    id: raiz
    property var datos: ({})
    readonly property string v: datos.variante || "redonda"
    readonly property string home: Quickshell.env("HOME")
    readonly property string ruta: String(Cat.opcion(datos, "imagenRuta") || "").replace(/^~/, home)
    readonly property string carpeta: String(Cat.opcion(datos, "imagenCarpeta") || "").replace(/^~/, home)
    readonly property string pie: v === "polaroid" ? String(Cat.opcion(datos, "pie") || "") : ""
    readonly property bool pase: carpeta !== "" && fotos.count > 0
    readonly property real anchoFoto: v === "panoramica" ? 360 : v === "polaroid" ? 208 : 220
    readonly property real altoFoto: v === "panoramica" ? 203 : anchoFoto
    implicitWidth: v === "polaroid" ? 236 : anchoFoto
    implicitHeight: v === "polaroid" ? (pie ? 300 : 270) : altoFoto

    // Pase de fotos: cambia cada «cada» segundos con un fundido; solo corre mientras se ve el escritorio
    FolderListModel { id: fotos; folder: raiz.carpeta ? Irokai.url(raiz.carpeta) : ""; showDirs: false; sortField: FolderListModel.Name
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG"] }
    property int n: 0
    property bool frente: true          // cuál de las dos imágenes está delante
    function siguiente() {
        if (!pase) return
        n = Cat.opcion(datos, "aleatorio") && fotos.count > 1 ? (n + 1 + Math.floor(Math.random() * (fotos.count - 1))) % fotos.count : (n + 1) % fotos.count
        const url = Irokai.url(fotos.get(n, "filePath"))
        if (frente) b.source = url; else a.source = url
        frente = !frente
    }
    Timer { running: raiz.pase && raiz.Window.window !== null && raiz.Window.window.visible; repeat: true
        interval: Math.max(5, Cat.opcion(raiz.datos, "cada")) * 1000; onTriggered: raiz.siguiente() }
    // Qué se ve: la imagen suelta o la 1.ª foto de la carpeta. Se mira fotos.count directamente (no «pase»: en el aviso
    // de count, el enlace de «pase» puede no haberse recalculado aún y la polaroid se quedaba en blanco)
    function cargar() {
        b.source = ""; frente = true; n = 0
        a.source = carpeta !== "" ? (fotos.count > 0 ? Irokai.url(fotos.get(0, "filePath")) : "") : ruta ? Irokai.url(ruta) : ""
    }
    onRutaChanged: cargar()
    onCarpetaChanged: cargar()
    Component.onCompleted: cargar()
    Connections { target: fotos; function onCountChanged() { if (raiz.carpeta !== "" && (!a.source.toString() || fotos.count === 0)) raiz.cargar() } }

    Rectangle { visible: raiz.v === "polaroid"; anchors.fill: parent; color: "#f4f1ea"; radius: 4; rotation: -2
        Text { textFormat: Text.PlainText; visible: raiz.pie !== ""; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: raiz.pie; color: "#3a3631"; font.pixelSize: 17; font.italic: true; font.family: "serif" } }
    Item {
        id: marco
        x: raiz.v === "polaroid" ? 14 : 0; y: raiz.v === "polaroid" ? 14 : 0
        width: raiz.anchoFoto; height: raiz.altoFoto; rotation: raiz.v === "polaroid" ? -2 : 0
        // recorte con esquinas (ClippingRectangle, como el resto del shell): sin capas extra y sin el efecto de máscara,
        // que fuera de pantalla y en algunas GPU dejaba la foto en blanco
        ClippingRectangle {
            id: mascara; anchors.fill: parent; color: "transparent"
            radius: raiz.v === "circulo" ? width / 2 : raiz.v === "polaroid" ? 2 : Estilo.radio
            Image { id: a; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(720, 720); cache: false
                opacity: raiz.frente ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 900 } } }
            Image { id: b; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(720, 720); cache: false
                opacity: raiz.frente ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 900 } } }
        }
        Rectangle { anchors.fill: parent; visible: a.status !== Image.Ready && b.status !== Image.Ready; radius: mascara.radius
            // con el color de fondo de la paleta (antes blanco al 8 %: en modo claro sobre un fondo oscuro no se leía)
            color: Paleta.alfa(Paleta.fondo, 0.72); border.width: 1; border.color: Paleta.alfa(Paleta.texto, 0.12)
            Column { anchors.centerIn: parent; width: parent.width - 30; spacing: 8
                Icono { anchors.horizontalCenter: parent.horizontalCenter; text: "󰋩"; tam: 34; color: Paleta.alfa(Paleta.texto, 0.45) }
                Texto { width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; color: Paleta.suave
                    text: "Elige una imagen o una carpeta: Centro → Widgets → «Elegir…»" } } }
    }
}
