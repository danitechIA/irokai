import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Pick an image with the mouse (no typing paths): folders and thumbnails, starting in ~/Imágenes.
// Opened with Paneles.abrir("imagenes", "<widget no.>") and sets the chosen image on that widget; with "fondos", it picks the
// wallpaper folder (Centre → Settings → Wallpapers → Wallpaper folder → Change…).
Panel {
    id: panel
    conFoco: false
    nombre: "imagenes"
    desde: "centro"; oscurecer: 0.4
    ancho: Math.min(980, screen.width - 120); alto: Math.min(680, screen.height - 140)
    readonly property string home: Quickshell.env("HOME")
    property string carpeta: home + "/Imágenes"
    // starts in the first folder that exists: the last one used, the system pictures folder (xdg-user-dir: ~/Pictures in
    // English), ~/Imágenes or your home. If none existed, the list showed whatever folder the desktop was started from
    onAbriendo: { conTeclas = false; enCarpetas = false; carpeta = home; inicio.running = true }
    Process { id: inicio
        command: ["sh", "-c", "for d in \"$1\" \"$(xdg-user-dir PICTURES 2>/dev/null)\" \"$HOME/Imágenes\" \"$HOME/Pictures\"; do [ -n \"$d\" ] && [ \"$d\" != \"$HOME\" ] && [ -d \"$d\" ] && { echo \"$d\"; exit; }; done; echo \"$HOME\"",
                  "sh", Ajustes.a.imagenesUltima || ""]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) panel.carpeta = text.trim() } }

    function elegir(ruta) {
        if (paraFondos) { Irokai.ejecutar(["fondo", ruta]); Paneles.cerrar(); return }      // (picking the wallpaper folder: an image = set it as the wallpaper)
        const i = parseInt(Paneles.argumento)
        if (!isNaN(i)) { Widgets_.cambiar(i, "imagenCarpeta", ""); Widgets_.cambiar(i, "imagenRuta", ruta) }
        Ajustes.a.imagenesUltima = carpeta
        Paneles.cerrar()
    }
    // slideshow with every image in the open folder
    readonly property bool paraFondos: Paneles.argumento === "fondos"
    function usarCarpeta() {
        if (paraFondos) { Irokai.ejecutar(["fondos", "carpeta", carpeta]); Paneles.cerrar(); return }
        const i = parseInt(Paneles.argumento)
        if (!isNaN(i)) Widgets_.cambiar(i, "imagenCarpeta", carpeta)
        Ajustes.a.imagenesUltima = carpeta
        Paneles.cerrar()
    }

    // Keyboard: arrows move over the pictures, up from the first row reaches the folders, Enter picks or opens, Backspace goes up.
    // The marks only appear once a key is used (with the mouse they'd be noise)
    property bool conTeclas: false
    property bool enCarpetas: false
    property int iCarpeta: 0
    function subir() { if (carpeta !== "/") carpeta = carpeta.replace(/\/[^/]+\/?$/, "") || "/" }
    onCarpetaChanged: { iCarpeta = 0; rejilla.currentIndex = 0; enCarpetas = false }
    function verCarpeta() {     // (the folder list scrolls: keep the marked one in sight)
        const b = botones.itemAt(iCarpeta); if (!b) return
        if (b.y < lista.contentY) lista.contentY = b.y
        else if (b.y + b.height > lista.contentY + lista.height) lista.contentY = b.y + b.height - lista.height
    }
    function mover(dx, dy) {
        if (!conTeclas) { conTeclas = true; enCarpetas = imagenes.count === 0; return }
        if (enCarpetas || imagenes.count === 0) {
            enCarpetas = carpetas.count > 0
            if (dy > 0 && imagenes.count > 0) { enCarpetas = false; return }
            iCarpeta = Math.max(0, Math.min(carpetas.count - 1, iCarpeta + (dx || dy))); verCarpeta(); return
        }
        const cols = Math.max(1, Math.floor(rejilla.width / rejilla.cellWidth)), i = rejilla.currentIndex
        if (dy < 0 && i < cols) { enCarpetas = carpetas.count > 0; return }
        rejilla.currentIndex = Math.max(0, Math.min(imagenes.count - 1, i + dx + dy * cols))
    }
    caja.Keys.onPressed: (k) => {
        switch (k.key) {
        case Qt.Key_Left: mover(-1, 0); break
        case Qt.Key_Right: mover(1, 0); break
        case Qt.Key_Up: mover(0, -1); break
        case Qt.Key_Down: mover(0, 1); break
        case Qt.Key_Tab: conTeclas = true; enCarpetas = imagenes.count === 0 || (!enCarpetas && carpetas.count > 0); break
        case Qt.Key_Backspace: subir(); break
        case Qt.Key_Return: case Qt.Key_Enter:
            if (!conTeclas) break
            if (enCarpetas) { if (carpetas.count > 0) carpeta = carpetas.get(iCarpeta, "filePath") }
            else if (imagenes.count > 0) elegir(imagenes.get(rejilla.currentIndex, "filePath"))
            break
        default: return
        }
        k.accepted = true
    }

    FolderListModel { id: carpetas; folder: Irokai.url(panel.carpeta); showFiles: false; showDirsFirst: true; showHidden: false; sortField: FolderListModel.Name }
    FolderListModel { id: imagenes; folder: Irokai.url(panel.carpeta); showDirs: false; caseSensitive: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.avif"]
        sortField: FolderListModel.Time }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 18; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Boton { icono: "󰁍"; enabled: panel.carpeta !== "/"; onPulsado: panel.subir() }
            Boton { icono: "󰋜"; onPulsado: panel.carpeta = panel.home }
            Texto { text: panel.carpeta.replace(panel.home, "~"); font.weight: Font.DemiBold; elide: Text.ElideMiddle; Layout.fillWidth: true }
            Texto { text: imagenes.count + Idioma.t(" imágenes"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            Boton { visible: imagenes.count > 1 && !panel.paraFondos; icono: "󰉏"; texto: Idioma.t("Pase de fotos con esta carpeta"); onPulsado: panel.usarCarpeta() }
            Boton { visible: panel.paraFondos; icono: "󰉋"; texto: Idioma.t("Usar como carpeta de fondos"); onPulsado: panel.usarCarpeta() }
            Boton { icono: "󰅖"; onPulsado: Paneles.cerrar() }
        }
        // folders
        // (three rows at most, then it scrolls: a folder with sixty inside left no room for the pictures)
        Flickable {
            id: lista
            Layout.fillWidth: true; Layout.preferredHeight: Math.min(flujo.implicitHeight, 34 * 3 + 6 * 2); visible: carpetas.count > 0; clip: true
            contentHeight: flujo.implicitHeight; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Flow {
                id: flujo; width: parent.width; spacing: 6
                Repeater {
                    id: botones
                    model: carpetas
                    Boton { required property int index; activo: panel.conTeclas && panel.enCarpetas && index === panel.iCarpeta; required property string fileName; required property string filePath; icono: "󰉋"; texto: fileName; onPulsado: panel.carpeta = filePath }
                }
            }
        }
        // thumbnails
        GridView {
            id: rejilla
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 170))); cellHeight: cellWidth * 0.72
            model: imagenes; keyNavigationEnabled: false; highlightMoveDuration: Estilo.rapido
            delegate: Item {
                id: celda
                required property int index
                required property string filePath
                required property string fileName
                readonly property bool marcada: zona.containsMouse || (panel.conTeclas && !panel.enCarpetas && GridView.isCurrentItem)
                width: rejilla.cellWidth; height: rejilla.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 5; radius: Estilo.radioPeq; clip: true
                    color: Paleta.velo(0.06); border.width: celda.marcada ? 3 : 0; border.color: Paleta.acento
                    Image { anchors.fill: parent; anchors.margins: celda.marcada ? 4 : 1; source: Irokai.url(filePath); fillMode: Image.PreserveAspectCrop
                        asynchronous: true; sourceSize: Qt.size(320, 240); cache: false }
                    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.elegir(filePath) }
                }
            }
            Texto { anchors.centerIn: parent; visible: imagenes.count === 0; text: carpetas.count > 0 ? Idioma.t("Aquí no hay imágenes: entra en una de las carpetas de arriba") : Idioma.t("No hay imágenes en esta carpeta"); color: Paleta.suave }
        }
    }
}
