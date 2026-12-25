import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Square (1:1) crop for your picture (~/.face), shown by ElegirAvatar once an image is picked. One size (recTam) for both
// sides, so the selection always stays square.
Item {
    id: raiz
    property string ruta: ""
    property bool guardando: false
    signal volver()
    signal guardado()
    signal cerrar()

    property real recX: 0
    property real recY: 0
    property real recTam: 100
    property bool arrastrando: false

    readonly property real imgAncho: img.paintedWidth
    readonly property real imgAlto: img.paintedHeight
    readonly property real imgX: img.x + (img.width - imgAncho) / 2
    readonly property real imgY: img.y + (img.height - imgAlto) / 2
    readonly property bool listo: img.status === Image.Ready && imgAncho > 4 && imgAlto > 4

    onListoChanged: if (listo) iniciarRecorte()
    onRutaChanged: if (listo) Qt.callLater(iniciarRecorte)
    function iniciarRecorte() {
        if (!listo) return
        const s = Math.min(imgAncho, imgAlto)
        recTam = s; recX = (imgAncho - s) / 2; recY = (imgAlto - s) / 2
    }

    // ~/.face has no extension, and Qt picks the image format from it: the 512×512 grab is written to ~/.face.tmp.png
    // and then moved onto ~/.face (same folder, so the replacement is atomic)
    readonly property string destino: Irokai.rutaCara
    readonly property string temporalPng: Irokai.rutaCara + ".tmp.png"

    function aceptar() {
        if (!listo || guardando || copia.status !== Image.Ready) return
        guardando = true
        esperaCaptura.restart()     // (a frame later, so the export copy is laid out with the current crop)
    }
    Timer { id: esperaCaptura; interval: 60; onTriggered: raiz.capturar() }
    function capturar() {
        salida.grabToImage(r => {
            if (!guardando) return
            if (!r || !r.saveToFile(raiz.temporalPng)) { raiz.fallo(); return }
            procMover.command = ["mv", "-f", raiz.temporalPng, raiz.destino]
            procMover.running = true
        }, Qt.size(Math.round(512 / Screen.devicePixelRatio), Math.round(512 / Screen.devicePixelRatio)))
    }
    function fallo() { guardando = false; Avisos.mostrar(Idioma.t("No se pudo guardar la foto"), raiz.ruta.split("/").pop(), "error") }
    Process { id: procMover
        onExited: (codigo) => {
            raiz.guardando = false
            if (codigo === 0) { Irokai.refrescarCara(); raiz.guardado() } else raiz.fallo()
        } }

    // Export copy: 512×512, clipped and fully transparent so it is never seen (opacity 0 still renders, so grabToImage works)
    Item {
        id: salida
        width: 512; height: 512; clip: true; z: -1; opacity: 0
        visible: raiz.ruta !== ""
        Image {
            id: copia
            autoTransform: true; asynchronous: false; cache: false; smooth: true
            fillMode: Image.Stretch
            source: raiz.ruta ? Irokai.url(raiz.ruta) : ""
            // same proportions as the preview (already oriented), scaled so the crop square is exactly 512 px
            readonly property real k: raiz.recTam > 0 ? 512 / raiz.recTam : 1
            width: raiz.imgAncho * k; height: raiz.imgAlto * k
            x: -raiz.recX * k; y: -raiz.recY * k
        }
    }

    ColumnLayout {
        anchors.fill: parent; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Boton { icono: "󰁍"; texto: Idioma.t("Volver"); enabled: !raiz.guardando; onPulsado: raiz.volver() }
            Texto { text: Idioma.t("Recortar foto"); font.weight: Font.DemiBold; elide: Text.ElideRight }
            Texto { text: raiz.ruta ? raiz.ruta.split("/").pop() : ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; elide: Text.ElideMiddle; Layout.fillWidth: true }
            Boton { icono: "󰅖"; enabled: !raiz.guardando; onPulsado: raiz.cerrar() }
        }
        Item {
            id: escenario
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            Rectangle { anchors.fill: parent; radius: Estilo.radioPeq; color: Paleta.velo(0.18) }
            Image {
                id: img
                anchors.fill: parent; anchors.margins: 14
                fillMode: Image.PreserveAspectFit; autoTransform: true
                asynchronous: true; cache: false
                source: raiz.ruta ? Irokai.url(raiz.ruta) : ""
                opacity: raiz.listo ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                onStatusChanged: if (status === Image.Ready) raiz.iniciarRecorte()
                onPaintedWidthChanged: if (status === Image.Ready) raiz.iniciarRecorte()
                onPaintedHeightChanged: if (status === Image.Ready) raiz.iniciarRecorte()
            }
            Item {
                id: marcoImg
                x: raiz.imgX; y: raiz.imgY; width: raiz.imgAncho; height: raiz.imgAlto
                visible: opacity > 0; opacity: raiz.listo ? 1 : 0; clip: true
                Behavior on opacity { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
                // Outside the square, darkened
                Rectangle { x: 0; y: 0; width: parent.width; height: Math.max(0, raiz.recY); color: Qt.rgba(0, 0, 0, 0.58) }
                Rectangle { x: 0; y: raiz.recY + raiz.recTam; width: parent.width; height: Math.max(0, parent.height - (raiz.recY + raiz.recTam)); color: Qt.rgba(0, 0, 0, 0.58) }
                Rectangle { x: 0; y: raiz.recY; width: Math.max(0, raiz.recX); height: raiz.recTam; color: Qt.rgba(0, 0, 0, 0.58) }
                Rectangle { x: raiz.recX + raiz.recTam; y: raiz.recY; width: Math.max(0, parent.width - (raiz.recX + raiz.recTam)); height: raiz.recTam; color: Qt.rgba(0, 0, 0, 0.58) }

                Item {
                    id: recorte
                    x: raiz.recX; y: raiz.recY; width: raiz.recTam; height: raiz.recTam
                    Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 1; border.color: Paleta.alfa(Qt.color("white"), 0.42); antialiasing: true }
                    // thirds, while dragging
                    Repeater { model: 2
                        Rectangle { required property int index; opacity: raiz.arrastrando ? 1 : 0; x: recorte.width * (index + 1) / 3; y: 0; width: 1; height: recorte.height; color: Paleta.alfa(Qt.color("white"), 0.25)
                            Behavior on opacity { NumberAnimation { duration: Estilo.rapido } } } }
                    Repeater { model: 2
                        Rectangle { required property int index; opacity: raiz.arrastrando ? 1 : 0; x: 0; y: recorte.height * (index + 1) / 3; width: recorte.width; height: 1; color: Paleta.alfa(Qt.color("white"), 0.25)
                            Behavior on opacity { NumberAnimation { duration: Estilo.rapido } } } }
                    Rectangle { anchors.fill: parent; color: "transparent"; border.width: 2; border.color: Paleta.acento }

                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.SizeAllCursor
                        property real despX: 0
                        property real despY: 0
                        onPressed: (m) => {
                            const p = mapToItem(marcoImg, m.x, m.y)
                            despX = p.x - raiz.recX; despY = p.y - raiz.recY
                            raiz.arrastrando = true
                        }
                        onPositionChanged: (m) => {
                            if (!pressed) return
                            const p = mapToItem(marcoImg, m.x, m.y)
                            raiz.recX = Math.max(0, Math.min(marcoImg.width - raiz.recTam, p.x - despX))
                            raiz.recY = Math.max(0, Math.min(marcoImg.height - raiz.recTam, p.y - despY))
                        }
                        onReleased: raiz.arrastrando = false
                        onCanceled: raiz.arrastrando = false
                    }

                    // corners ("no", "se"…): each keeps the opposite corner fixed and changes the one square size
                    Repeater {
                        model: ["no", "ne", "so", "se"]
                        Item {
                            id: asa
                            required property string modelData
                            readonly property bool izq: modelData === "no" || modelData === "so"
                            readonly property bool arr: modelData === "no" || modelData === "ne"
                            width: 26; height: 26
                            x: izq ? -width / 2 : recorte.width - width / 2
                            y: arr ? -height / 2 : recorte.height - height / 2
                            Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Paleta.acento; border.width: 2; border.color: "#ffffff"; antialiasing: true
                                scale: agarre.pressed ? 0.9 : agarre.containsMouse ? 1.2 : 1
                                Behavior on scale { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutCubic } } }
                            MouseArea {
                                id: agarre
                                anchors.fill: parent; hoverEnabled: true
                                cursorShape: (asa.modelData === "no" || asa.modelData === "se") ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                                property real anclaX: 0
                                property real anclaY: 0
                                onPressed: {
                                    anclaX = asa.izq ? (raiz.recX + raiz.recTam) : raiz.recX
                                    anclaY = asa.arr ? (raiz.recY + raiz.recTam) : raiz.recY
                                    raiz.arrastrando = true
                                }
                                onPositionChanged: (m) => {
                                    if (!pressed) return
                                    const p = mapToItem(marcoImg, m.x, m.y)
                                    const minS = Math.min(48, Math.min(marcoImg.width, marcoImg.height))
                                    const dx = asa.izq ? (anclaX - p.x) : (p.x - anclaX)
                                    const dy = asa.arr ? (anclaY - p.y) : (p.y - anclaY)
                                    const maxX = asa.izq ? anclaX : (marcoImg.width - anclaX)
                                    const maxY = asa.arr ? anclaY : (marcoImg.height - anclaY)
                                    const maxS = Math.max(minS, Math.min(maxX, maxY))
                                    const s = Math.max(minS, Math.min(maxS, Math.max(dx, dy)))
                                    raiz.recTam = s
                                    raiz.recX = asa.izq ? (anclaX - s) : anclaX
                                    raiz.recY = asa.arr ? (anclaY - s) : anclaY
                                }
                                onReleased: raiz.arrastrando = false
                                onCanceled: raiz.arrastrando = false
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Texto { text: Idioma.t("Arrastra el recuadro o las esquinas para encuadrar tu foto"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; elide: Text.ElideRight; Layout.fillWidth: true }
            Boton { texto: Idioma.t("Cancelar"); enabled: !raiz.guardando; onPulsado: raiz.volver() }
            Boton { activo: true; icono: "󰄬"; texto: raiz.guardando ? Idioma.t("Guardando…") : Idioma.t("Aceptar"); enabled: raiz.listo && !raiz.guardando; onPulsado: raiz.aceptar() }
        }
    }
}
