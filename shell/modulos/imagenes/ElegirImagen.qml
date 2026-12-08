import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Elegir una imagen con el ratón (sin escribir rutas): carpetas y miniaturas, empieza en ~/Imágenes.
// Se abre con Paneles.abrir("imagenes", "<nº de widget>") y pone la imagen elegida en ese widget; con «fondos», elige la
// carpeta de fondos (Centro → Ajustes → Fondos → Carpeta de fondos → Cambiar…: antes solo se podía con la terminal).
Panel {
    id: panel
    nombre: "imagenes"
    desde: "centro"; oscurecer: 0.4
    ancho: Math.min(980, screen.width - 120); alto: Math.min(680, screen.height - 140)
    readonly property string home: Quickshell.env("HOME")
    property string carpeta: home + "/Imágenes"
    // empieza en la primera carpeta que exista: la última usada, la de imágenes del sistema (xdg-user-dir: ~/Pictures en
    // inglés), ~/Imágenes o tu carpeta personal. Antes, si no existía, la lista enseñaba la carpeta desde la que arrancó el escritorio
    onAbriendo: { carpeta = home; inicio.running = true }
    Process { id: inicio
        command: ["sh", "-c", "for d in \"$1\" \"$(xdg-user-dir PICTURES 2>/dev/null)\" \"$HOME/Imágenes\" \"$HOME/Pictures\"; do [ -n \"$d\" ] && [ \"$d\" != \"$HOME\" ] && [ -d \"$d\" ] && { echo \"$d\"; exit; }; done; echo \"$HOME\"",
                  "sh", Ajustes.a.imagenesUltima || ""]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) panel.carpeta = text.trim() } }

    function elegir(ruta) {
        if (paraFondos) { Irokai.ejecutar(["fondo", ruta]); Paneles.cerrar(); return }      // (eligiendo carpeta de fondos: una imagen = ponerla de fondo)
        const i = parseInt(Paneles.argumento)
        if (!isNaN(i)) { Widgets_.cambiar(i, "imagenCarpeta", ""); Widgets_.cambiar(i, "imagenRuta", ruta) }
        Ajustes.a.imagenesUltima = carpeta
        Paneles.cerrar()
    }
    // pase de fotos con todas las imágenes de la carpeta abierta
    readonly property bool paraFondos: Paneles.argumento === "fondos"
    function usarCarpeta() {
        if (paraFondos) { Irokai.ejecutar(["fondos", "carpeta", carpeta]); Paneles.cerrar(); return }
        const i = parseInt(Paneles.argumento)
        if (!isNaN(i)) Widgets_.cambiar(i, "imagenCarpeta", carpeta)
        Ajustes.a.imagenesUltima = carpeta
        Paneles.cerrar()
    }

    FolderListModel { id: carpetas; folder: Irokai.url(panel.carpeta); showFiles: false; showDirsFirst: true; showHidden: false; sortField: FolderListModel.Name }
    FolderListModel { id: imagenes; folder: Irokai.url(panel.carpeta); showDirs: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.avif", "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
        sortField: FolderListModel.Time }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 18; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Boton { icono: "󰁍"; enabled: panel.carpeta !== "/"; onPulsado: panel.carpeta = panel.carpeta.replace(/\/[^/]+\/?$/, "") || "/" }
            Boton { icono: "󰋜"; onPulsado: panel.carpeta = panel.home }
            Texto { text: panel.carpeta.replace(panel.home, "~"); font.weight: Font.DemiBold; elide: Text.ElideMiddle; Layout.fillWidth: true }
            Texto { text: imagenes.count + " imágenes"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            Boton { visible: imagenes.count > 1 && !panel.paraFondos; icono: "󰉏"; texto: "Pase de fotos con esta carpeta"; onPulsado: panel.usarCarpeta() }
            Boton { visible: panel.paraFondos; icono: "󰉋"; texto: "Usar como carpeta de fondos"; onPulsado: panel.usarCarpeta() }
            Boton { icono: "󰅖"; onPulsado: Paneles.cerrar() }
        }
        // carpetas
        Flow {
            Layout.fillWidth: true; spacing: 6; visible: carpetas.count > 0
            Repeater {
                model: carpetas
                Boton { required property string fileName; required property string filePath; icono: "󰉋"; texto: fileName
                    onPulsado: panel.carpeta = filePath }
            }
        }
        // miniaturas
        GridView {
            id: rejilla
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 170))); cellHeight: cellWidth * 0.72
            model: imagenes
            delegate: Item {
                required property string filePath
                required property string fileName
                width: rejilla.cellWidth; height: rejilla.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 5; radius: Estilo.radioPeq; clip: true
                    color: Paleta.velo(0.06); border.width: zona.containsMouse ? 2 : 0; border.color: Paleta.acento
                    Image { anchors.fill: parent; anchors.margins: 1; source: Irokai.url(filePath); fillMode: Image.PreserveAspectCrop
                        asynchronous: true; sourceSize: Qt.size(320, 240); cache: false }
                    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.elegir(filePath) }
                }
            }
            Texto { anchors.centerIn: parent; visible: imagenes.count === 0; text: carpetas.count > 0 ? "Aquí no hay imágenes: entra en una de las carpetas de arriba" : "No hay imágenes en esta carpeta"; color: Paleta.suave }
        }
    }
}
