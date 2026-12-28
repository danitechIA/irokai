import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Pick your picture (~/.face) with the mouse: folders and square thumbnails, starting in your home. Shown inside Irokai
// Settings (Centre → Usuario → Elegir foto), so Settings stays open behind it; picking an image opens the square crop
// (RecorteAvatar), which saves ~/.face.
Item {
    id: raiz
    signal cerrar()
    signal encontrada()
    readonly property string home: Quickshell.env("HOME")
    property string carpeta: home
    property string carpetaImagenes: ""
    property string carpetaDescargas: ""
    property string fotoRecorte: ""

    // Grid ↔ crop: 0 = folders and thumbnails, 1 = the square crop. Crossfades like a tab change in Settings
    // (Estilo.normal, entry curve), instantly with "How panels open: Al instante"
    property real pasoRecorte: 0
    onFotoRecorteChanged: {
        cambioVista.stop()
        cambioVista.to = fotoRecorte !== "" ? 1 : 0
        cambioVista.curva = fotoRecorte !== "" ? Estilo.curvaEntrada : Estilo.curvaSalida
        cambioVista.restart()
    }
    NumberAnimation {
        id: cambioVista
        target: raiz; property: "pasoRecorte"
        property var curva: Estilo.curvaEntrada
        duration: Ajustes.a.panelAnim === "ninguna" ? 1 : Estilo.normal
        easing.type: Easing.BezierSpline; easing.bezierCurve: cambioVista.curva
    }

    function reiniciar() {
        conTeclas = false; enCarpetas = false; fotoRecorte = ""; cambioVista.stop(); pasoRecorte = 0; carpeta = home
        inicio.running = true
        forceActiveFocus()
    }
    // a typed or pasted path ("~/Descargas/foto.jpg", quotes, "file://…"): straight to the crop if the file exists.
    // Settings only shows the picker once the file is confirmed, so a wrong path leaves the Usuario tab as it was
    property string rutaPedida: ""
    function abrirRuta(v) {
        let s = String(v || "").trim()
        if (s.length >= 2 && ((s[0] === '"' && s[s.length - 1] === '"') || (s[0] === "'" && s[s.length - 1] === "'"))) s = s.slice(1, -1).trim()
        if (s.indexOf("file://") === 0) {
            s = s.slice(7)
            if (s.indexOf("localhost/") === 0) s = s.slice(9)
            try { s = decodeURIComponent(s) } catch (e) {}
        }
        const home = raiz.home
        if (s === "~") s = home
        else if (s.indexOf("~/") === 0) s = home + s.slice(1)
        else if (s.indexOf("$HOME/") === 0) s = home + s.slice(5)
        if (s === "") return
        rutaPedida = s
        comprobarRuta.running = true
    }
    Process {
        id: comprobarRuta
        command: ["test", "-f", raiz.rutaPedida]
        onExited: (c) => {
            if (c !== 0) { Avisos.mostrar(Idioma.t("No encuentro esa imagen"), raiz.rutaPedida, "error"); return }
            inicio.running = false
            raiz.conTeclas = false; raiz.enCarpetas = false
            const r = raiz.rutaPedida
            raiz.carpeta = r.replace(/\/[^/]*$/, "") || "/"
            raiz.fotoRecorte = r
            raiz.encontrada()
            raiz.forceActiveFocus()
        }
    }
    function escapar() { if (fotoRecorte !== "") fotoRecorte = ""; else raiz.cerrar() }

    Process { id: inicio
        command: ["sh", "-c",
            "pic=$(xdg-user-dir PICTURES 2>/dev/null); [ -d \"$pic\" ] && [ \"$pic\" != \"$HOME\" ] || { [ -d \"$HOME/Imágenes\" ] && pic=\"$HOME/Imágenes\" || { [ -d \"$HOME/Pictures\" ] && pic=\"$HOME/Pictures\" || pic=\"\"; }; }; "
            + "dl=$(xdg-user-dir DOWNLOAD 2>/dev/null); [ -d \"$dl\" ] && [ \"$dl\" != \"$HOME\" ] || { [ -d \"$HOME/Descargas\" ] && dl=\"$HOME/Descargas\" || { [ -d \"$HOME/Downloads\" ] && dl=\"$HOME/Downloads\" || dl=\"\"; }; }; "
            + "printf '%s\n%s\n' \"$pic\" \"$dl\""]
        stdout: StdioCollector { onStreamFinished: {
            const l = text.split("\n")
            raiz.carpetaImagenes = (l[0] || "").trim()
            raiz.carpetaDescargas = (l[1] || "").trim()
        } } }

    function elegir(ruta) { fotoRecorte = ruta }

    // Keyboard: arrows move over the pictures, up from the first row reaches the folders, Enter picks or opens, Backspace goes up.
    property bool conTeclas: false
    property bool enCarpetas: false
    property int iCarpeta: 0
    function subir() { if (carpeta !== "/") carpeta = carpeta.replace(/\/[^/]+\/?$/, "") || "/" }
    onCarpetaChanged: { iCarpeta = 0; rejilla.currentIndex = 0; enCarpetas = false }
    function verCarpeta() {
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
    Keys.onPressed: (k) => {
        if (k.key === Qt.Key_Escape) { raiz.escapar(); k.accepted = true; return }
        if (raiz.fotoRecorte !== "") {
            if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter) { vistaRecorte.aceptar(); k.accepted = true; return }
            if (k.key === Qt.Key_Backspace) { raiz.fotoRecorte = ""; k.accepted = true; return }
            return
        }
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

    FolderListModel { id: carpetas; folder: Irokai.url(raiz.carpeta); showFiles: false; showDirsFirst: true; showHidden: false; sortField: FolderListModel.Name }
    FolderListModel { id: imagenes; folder: Irokai.url(raiz.carpeta); showDirs: false; caseSensitive: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.bmp", "*.gif", "*.avif"]
        sortField: FolderListModel.Time }

    // (solid underneath: the card is see-through and the rows of Settings showed behind its text)
    Rectangle { anchors.fill: parent; radius: tarjeta.radius; color: Paleta.alfa(Paleta.fondo, 1) }
    Tarjeta { id: tarjeta; anchors.fill: parent }
    ColumnLayout {
        visible: raiz.pasoRecorte < 1
        opacity: 1 - raiz.pasoRecorte
        enabled: raiz.fotoRecorte === ""
        transform: Translate { y: -8 * raiz.pasoRecorte }
        anchors.fill: parent; anchors.margins: 18; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Boton { icono: "󰁍"; enabled: raiz.carpeta !== "/"; onPulsado: raiz.subir() }
            Boton { icono: "󰋜"; activo: raiz.carpeta === raiz.home; onPulsado: raiz.carpeta = raiz.home }
            Boton { visible: raiz.carpetaImagenes !== ""; icono: "󰉏"; texto: Idioma.t("Imágenes"); activo: raiz.carpeta === raiz.carpetaImagenes; onPulsado: raiz.carpeta = raiz.carpetaImagenes }
            Boton { visible: raiz.carpetaDescargas !== ""; icono: "󰉍"; texto: Idioma.t("Descargas"); activo: raiz.carpeta === raiz.carpetaDescargas; onPulsado: raiz.carpeta = raiz.carpetaDescargas }
            Texto { text: raiz.carpeta.replace(raiz.home, "~"); font.weight: Font.DemiBold; elide: Text.ElideMiddle; Layout.fillWidth: true }
            Texto { text: imagenes.count + Idioma.t(" imágenes"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            Boton { icono: "󰅖"; onPulsado: raiz.cerrar() }
        }
        Flickable {
            id: lista
            Layout.fillWidth: true; Layout.preferredHeight: Math.min(flujo.implicitHeight, 34 * 3 + 6 * 2); visible: carpetas.count > 0; clip: true
            contentHeight: flujo.implicitHeight; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Flow {
                id: flujo; width: parent.width; spacing: 6
                Repeater {
                    id: botones
                    model: carpetas
                    Boton { required property int index; activo: raiz.conTeclas && raiz.enCarpetas && index === raiz.iCarpeta; required property string fileName; required property string filePath; icono: "󰉋"; texto: fileName; onPulsado: raiz.carpeta = filePath }
                }
            }
        }
        // thumbnails
        GridView {
            id: rejilla
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 150))); cellHeight: cellWidth
            model: imagenes; keyNavigationEnabled: false; highlightMoveDuration: Estilo.rapido
            delegate: Item {
                id: celda
                required property int index
                required property string filePath
                required property string fileName
                readonly property bool marcada: zona.containsMouse || (raiz.conTeclas && !raiz.enCarpetas && GridView.isCurrentItem)
                width: rejilla.cellWidth; height: rejilla.cellHeight
                Rectangle {
                    anchors.fill: parent; anchors.margins: 5; radius: Estilo.radioPeq; clip: true
                    color: Paleta.velo(0.06); border.width: celda.marcada ? 3 : 0; border.color: Paleta.acento
                    Behavior on border.width { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                    scale: zona.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } }
                    Image { anchors.fill: parent; anchors.margins: celda.marcada ? 4 : 1; source: Irokai.url(filePath); fillMode: Image.PreserveAspectCrop; autoTransform: true
                        asynchronous: true; sourceSize: Qt.size(320, 320); cache: false
                        Behavior on anchors.margins { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } } }
                    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.elegir(filePath) }
                }
            }
            Texto { anchors.centerIn: parent; visible: imagenes.count === 0; text: carpetas.count > 0 ? Idioma.t("Aquí no hay imágenes: entra en una de las carpetas de arriba") : Idioma.t("No hay imágenes en esta carpeta"); color: Paleta.suave }
        }
    }

    RecorteAvatar {
        id: vistaRecorte
        visible: raiz.pasoRecorte > 0
        opacity: raiz.pasoRecorte
        enabled: raiz.fotoRecorte !== ""
        transform: Translate { y: 10 * (1 - raiz.pasoRecorte) }
        anchors.fill: parent; anchors.margins: 18
        ruta: raiz.fotoRecorte
        onVolver: raiz.fotoRecorte = ""
        onCerrar: raiz.cerrar()
        onGuardado: { Ajustes.a.imagenesUltima = raiz.carpeta; raiz.fotoRecorte = ""; raiz.cerrar() }
    }
}
