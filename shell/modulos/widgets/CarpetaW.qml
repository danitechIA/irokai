import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// A folder on the desktop: its files as icons or as a list (pictures with their thumbnail), always up to date; a click opens
// them. With no folder chosen: the system's desktop folder or, if that one is empty, the downloads.
Item {
    id: raiz
    property var datos: ({})
    readonly property bool conImagen: true
    readonly property color ac: Estilo.tono(Cat.tono(datos))
    readonly property bool lista: datos.variante === "lista"
    readonly property int columnas: Math.max(1, Cat.opcion(datos, "columnas"))
    readonly property int cuantos: Cat.opcion(datos, "cuantos")
    readonly property string pedida: String(Cat.opcion(datos, "carpeta") || "").trim()
    property string carpeta: ""
    property bool buscada: false
    onPedidaChanged: { buscar.running = false; buscar.running = true }
    Process {
        id: buscar
        running: true
        command: ["sh", "-c", 'case "$1" in "") ;; "~"*) d="$HOME${1#"~"}"; [ -d "$d" ] && printf %s "$d"; exit ;; *) [ -d "$1" ] && printf %s "$1"; exit ;; esac'
            + '; for k in DESKTOP DOWNLOAD; do d="$(xdg-user-dir $k 2>/dev/null)"; [ -d "$d" ] && [ "$d" != "$HOME" ] && [ -n "$(ls "$d" 2>/dev/null)" ] && { printf %s "$d"; exit; }; done; printf %s "$HOME"', "sh", raiz.pedida]
        stdout: StdioCollector { onStreamFinished: { raiz.carpeta = text.replace(/(.)\/+$/, "$1"); raiz.buscada = true } }
    }
    FolderListModel {
        id: modelo
        folder: raiz.carpeta ? Irokai.url(raiz.carpeta) : ""
        showHidden: false; showDirsFirst: Cat.opcion(raiz.datos, "orden") !== "recientes"
        sortField: Cat.opcion(raiz.datos, "orden") === "recientes" ? FolderListModel.Time : FolderListModel.Name
        onStatusChanged: Qt.callLater(raiz.leer)
        onCountChanged: Qt.callLater(raiz.leer)
        onDataChanged: Qt.callLater(raiz.leer)
        onModelReset: Qt.callLater(raiz.leer)
    }
    onCuantosChanged: Qt.callLater(leer)
    // (a plain copy of the first ones: only touched when they really change, or every icon blinked on each download tick)
    property var archivos: []
    function leer() {
        const l = []
        if (carpeta && modelo.status === FolderListModel.Ready)
            for (let i = 0; i < Math.min(cuantos, modelo.count); i++)
                l.push({ n: modelo.get(i, "fileName"), ruta: modelo.get(i, "filePath"), dir: modelo.get(i, "fileIsDir"), ext: String(modelo.get(i, "fileSuffix")).toLowerCase() })
        if (JSON.stringify(l) !== JSON.stringify(archivos)) archivos = l
    }
    readonly property var clases: [
        [/^(jpe?g|png|webp|gif|avif|svg|bmp|heic|xcf|kra|psd)$/, "image-x-generic", "󰋩"], [/^(mp4|mkv|webm|mov|avi|m4v)$/, "video-x-generic", "󰕧"],
        [/^(mp3|flac|ogg|opus|wav|m4a|aac)$/, "audio-x-generic", "󰎈"], [/^pdf$/, "application-pdf", "󰈦"], [/^(zip|tar|gz|xz|zst|bz2|7z|rar|deb|rpm|pkg|iso)$/, "package-x-generic", "󰗄"],
        [/^(docx?|odt|rtf)$/, "x-office-document", "󰈙"], [/^(xlsx?|ods|csv)$/, "x-office-spreadsheet", "󰈛"], [/^(pptx?|odp)$/, "x-office-presentation", "󰈧"],
        [/^(sh|py|js|ts|c|h|cpp|rs|go|lua|qml|java|html|css|json)$/, "text-x-script", "󰈮"], [/^(desktop|appimage|exe|jar)$/, "application-x-executable", "󰘔"]]
    function clase(a) { return a.dir ? [null, "folder", "󰉋"] : clases.find(x => x[0].test(a.ext)) || [null, "text-x-generic", "󰈔"] }
    function dibujo(a) { return Irokai.icono(clase(a)[1], a.dir ? "inode-directory" : "text-x-generic") }   // ("" if the icon theme has neither: our own glyph instead)
    function conFoto(a) { return !a.dir && /^(jpe?g|png|webp|avif|bmp)$/.test(a.ext) }
    readonly property string titulo: !carpeta ? Idioma.t("Carpeta") : carpeta === Quickshell.env("HOME") ? Idioma.t("Carpeta personal") : carpeta.replace(/^.*\//, "") || "/"
    readonly property bool sobreFondo: datos.fondo === false && Ajustes.a.widgetsCaja === "nada"
    readonly property color tinta: sobreFondo ? Fondo.tinta(0.95, datos) : Paleta.texto

    readonly property int enFila: lista ? 1 : Math.max(2, Math.min(columnas, Math.max(1, archivos.length)))
    implicitWidth: lista ? 300 : Math.max(220, enFila * 92 + 28)
    implicitHeight: 52 + (archivos.length ? Math.ceil(archivos.length / enFila) * (lista ? 38 : 92) : 40) + 12
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Item {
        id: cabecera
        x: 18; y: 14; width: parent.width - 36; height: 28
        Icono { id: dibujoC; anchors.verticalCenter: parent.verticalCenter; text: "󰉋"; color: raiz.ac; tam: 18 }
        Texto { x: 28; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: raiz.titulo; font.weight: Font.DemiBold; color: zc.containsMouse ? raiz.ac : raiz.tinta }
        MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; enabled: raiz.carpeta !== ""; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", raiz.carpeta]) }
    }
    Texto {
        visible: raiz.archivos.length === 0; x: 18; y: 54; width: parent.width - 36; elide: Text.ElideRight; font.pixelSize: 12; color: raiz.sobreFondo ? raiz.tinta : Paleta.suave
        text: !raiz.buscada ? "" : raiz.carpeta ? Idioma.t("Carpeta vacía") : Idioma.t("No encuentro esa carpeta")
    }
    Grid {
        x: raiz.lista ? 10 : (parent.width - width) / 2; y: 50; columns: raiz.enFila
        Repeater {
            model: raiz.archivos
            Item {
                id: a
                required property var modelData
                width: raiz.lista ? raiz.width - 20 : 92; height: raiz.lista ? 38 : 92
                Rectangle { anchors.fill: parent; anchors.margins: 2; radius: Estilo.radioPeq; color: z.containsMouse ? Paleta.alfa(raiz.ac, 0.16) : "transparent"
                    Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                Item {
                    id: marco
                    readonly property int t: raiz.lista ? 26 : 46
                    width: t; height: t; x: raiz.lista ? 8 : (parent.width - t) / 2; y: raiz.lista ? 6 : 9
                    scale: z.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
                    IconImage { id: ico; anchors.fill: parent; visible: foto.status !== Image.Ready && source.toString() !== ""; source: raiz.dibujo(a.modelData) }
                    Icono { anchors.centerIn: parent; visible: !ico.visible && foto.status !== Image.Ready; text: raiz.clase(a.modelData)[2]; tam: marco.t * 0.86; color: raiz.ac }
                    ClippingRectangle { anchors.fill: parent; radius: raiz.lista ? 6 : 10; color: "transparent"; visible: foto.status === Image.Ready
                        Image { id: foto; anchors.fill: parent; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96)
                            source: raiz.conFoto(a.modelData) ? Irokai.url(a.modelData.ruta) : "" } }
                }
                Texto {
                    x: raiz.lista ? 44 : 5; y: raiz.lista ? 0 : 59; width: parent.width - x - 5; height: raiz.lista ? parent.height : 28
                    horizontalAlignment: raiz.lista ? Text.AlignLeft : Text.AlignHCenter; verticalAlignment: raiz.lista ? Text.AlignVCenter : Text.AlignTop
                    wrapMode: raiz.lista ? Text.NoWrap : Text.Wrap; maximumLineCount: raiz.lista ? 1 : 2; elide: raiz.lista ? Text.ElideMiddle : Text.ElideRight
                    text: a.modelData.n; font.pixelSize: raiz.lista ? 12 : 11; color: raiz.tinta
                }
                MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", a.modelData.ruta]) }
            }
        }
    }
}
