import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// An image, or a slideshow from a folder, on the desktop: rounded corners, panoramic, polaroid (with caption) or circle.
// The image or folder is picked with the mouse (Centre → Widgets → "Elegir…", or the "Imagen" button in edit mode).
Item {
    id: raiz
    property var datos: ({})
    readonly property bool conImagen: true
    readonly property string v: datos.variante || "redonda"
    readonly property string home: Quickshell.env("HOME")
    readonly property string ruta: String(Cat.opcion(datos, "imagenRuta") || "").replace(/^~/, home)
    // until something is picked, or if the folder has no photos, the wallpapers next to the current one: an empty frame said nothing
    readonly property string elegida: String(Cat.opcion(datos, "imagenCarpeta") || "").replace(/^~/, home)
    property bool sinFotos: false
    onElegidaChanged: sinFotos = false
    readonly property string carpeta: elegida && !sinFotos ? elegida : ruta ? "" : Fondo.actual.replace(/\/[^/]*$/, "")
    readonly property string pie: v === "polaroid" ? String(Cat.opcion(datos, "pie") || "") : ""
    readonly property bool pase: carpeta !== "" && fotos.count > 0
    readonly property real anchoFoto: v === "panoramica" ? 360 : v === "polaroid" ? 208 : 220
    readonly property real altoFoto: v === "panoramica" ? 203 : anchoFoto
    implicitWidth: v === "polaroid" ? 236 : anchoFoto
    implicitHeight: v === "polaroid" ? (pie ? 300 : 270) : altoFoto

    // Slideshow: changes every "cada" seconds with a crossfade; only runs while the desktop is visible
    FolderListModel { id: fotos; onStatusChanged: {
            if (status !== FolderListModel.Ready) return
            if (count === 0 && raiz.elegida && !raiz.sinFotos) raiz.sinFotos = true
            else if (raiz.carpeta !== "" && !raiz.esDeAqui(raiz.puesta)) raiz.cargar()
        }
        folder: raiz.carpeta ? Irokai.url(raiz.carpeta) : ""; showDirs: false; sortField: FolderListModel.Name
        caseSensitive: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.avif"] }
    property int n: 0
    property bool frente: true          // which of the two images is in front
    function siguiente() {
        if (!pase) return
        n = Cat.opcion(datos, "aleatorio") && fotos.count > 1 ? (n + 1 + Math.floor(Math.random() * (fotos.count - 1))) % fotos.count : (n + 1) % fotos.count
        const url = Irokai.url(fotos.get(n, "filePath"))
        // the crossfade starts once it has loaded (it faded to an empty box first with big photos); a broken one is skipped
        const o = frente ? b : a
        cambiando = true; o.source = url; llegada()
    }
    property bool cambiando: false
    function llegada() {
        const o = frente ? b : a
        if (!cambiando || o.status === Image.Loading) return
        cambiando = false; if (o.status === Image.Ready) frente = !frente
    }
    Timer { running: raiz.pase && raiz.Window.window !== null && raiz.Window.window.visible; repeat: true
        interval: Math.max(5, Cat.opcion(raiz.datos, "cada")) * 1000; onTriggered: raiz.siguiente() }
    // What's shown: the single image or the folder's first photo. fotos.count is read directly (not "pase": during the
    // count change, the "pase" binding may not have been re-evaluated yet and the polaroid stayed blank)
    // the list arrives after the folder changes: until then it still holds the previous folder's photos
    property string puesta: ""          // path of the photo "cargar" chose
    function esDeAqui(f) { return f !== "" && f.replace(/\/[^/]*$/, "") === carpeta.replace(/\/+$/, "") }
    function cargar() {
        // each one starts at its own photo, by its place in the list (by position, two of them could still match)
        cambiando = false; b.source = ""; frente = true; n = fotos.count > 0 ? ((datos.i || 0) * Math.max(1, Math.floor(fotos.count / 3))) % fotos.count : 0
        const f = carpeta !== "" ? (fotos.count > 0 ? String(fotos.get(n, "filePath")) : "") : ruta
        puesta = carpeta === "" || esDeAqui(f) ? f : ""
        a.source = puesta ? Irokai.url(puesta) : ""
    }
    onRutaChanged: cargar()
    onCarpetaChanged: cargar()
    Component.onCompleted: cargar()
    Connections { target: fotos; function onCountChanged() { if (raiz.carpeta !== "" && (raiz.puesta === "" || fotos.count === 0)) raiz.cargar() } }

    Rectangle { visible: raiz.v === "polaroid"; anchors.fill: parent; color: "#f4f1ea"; radius: 4; rotation: -2
        Text { textFormat: Text.PlainText; visible: raiz.pie !== ""; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: raiz.pie; color: "#3a3631"; font.pixelSize: 17; font.italic: true; font.family: "serif" } }
    Item {
        id: marco
        x: raiz.v === "polaroid" ? 14 : 0; y: raiz.v === "polaroid" ? 14 : 0
        width: raiz.anchoFoto; height: raiz.altoFoto; rotation: raiz.v === "polaroid" ? -2 : 0
        // clipping with corners (ClippingRectangle, like the rest of the shell): no extra layers or mask effect,
        // which left the photo blank off-screen and on some GPUs
        ClippingRectangle {
            id: mascara; anchors.fill: parent; color: "transparent"
            radius: raiz.v === "circulo" ? width / 2 : raiz.v === "polaroid" ? 2 : Estilo.radio
            Image { id: a; onStatusChanged: raiz.llegada(); anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(720, 720); cache: false
                opacity: raiz.frente ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 900 } } }
            Image { id: b; onStatusChanged: raiz.llegada(); anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(720, 720); cache: false
                opacity: raiz.frente ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 900 } } }
        }
        Rectangle { anchors.fill: parent; visible: a.status !== Image.Ready && b.status !== Image.Ready; radius: mascara.radius
            // using the palette's background colour (8 % white was unreadable in light mode over a dark wallpaper)
            color: Paleta.alfa(Paleta.fondo, 0.72); border.width: 1; border.color: Paleta.alfa(Paleta.texto, 0.12)
            Column { anchors.centerIn: parent; width: parent.width - 30; spacing: 8
                Icono { anchors.horizontalCenter: parent.horizontalCenter; text: "󰋩"; tam: 34; color: Paleta.alfa(Paleta.texto, 0.45) }
                Texto { width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; color: Paleta.suave
                    text: Idioma.t("Elige una imagen o una carpeta") }
                // (it used to say where the setting was; now it takes you to it)
                Boton { anchors.horizontalCenter: parent.horizontalCenter; texto: Idioma.t("Elegir…")
                    onPulsado: { const n = Widgets_.lista.findIndex(w => w.uid && w.uid === raiz.datos.uid); Paneles.abrir("centro", n >= 0 ? "widgets:" + n : "widgets") } } } }
    }
}
