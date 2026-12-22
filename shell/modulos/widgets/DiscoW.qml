import QtQuick
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat

// Disk: free space on the system disk or on every mounted disk
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool todos: Cat.opcion(datos, "todos")
    // [{punto, usado 0..1, libre, total}], without repeating the same disk (btrfs mounts several subvolumes)
    property var discos: []
    implicitWidth: 260; implicitHeight: 62 + Math.max(1, discos.length) * (todos ? 52 : 34)
    function gb(b) { return b >= 1e12 ? Idioma.decimal(b / 1e12) + " TB" : (b / 1e9).toFixed(0) + " GB" }
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    Process { id: df
        command: ["timeout", "10", "df", "-B1", "--output=target,size,used,avail", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs", "-x", "vfat"]
        stdout: StdioCollector { onStreamFinished: {
            const vistos = {}, r = []
            for (const linea of text.trim().split("\n").slice(1)) {
                const c = linea.trim().split(/\s+/); if (c.length < 4) continue
                const [avail, used, size] = [Number(c.pop()), Number(c.pop()), Number(c.pop())]; const punto = c.join(" ")
                const k = size + ":" + used
                if (!(size > 0) || vistos[k] || punto.startsWith("/boot") || punto.startsWith("/snap")) continue
                vistos[k] = true
                r.push({ punto: punto, usado: used / size, libre: raiz.gb(avail) + Idioma.t(" libres"), total: Idioma.t("de ") + raiz.gb(size) })
            }
            r.sort((a, b) => a.punto === "/" ? -1 : b.punto === "/" ? 1 : a.punto.localeCompare(b.punto))
            raiz.discos = raiz.todos ? r.slice(0, 5) : r.filter(d => d.punto === "/").slice(0, 1)
        } } }
    onTodosChanged: df.running = true
    // (only while the widgets are on screen; coming back to an empty desktop reads it again)
    Timer { interval: 300000; repeat: true; triggeredOnStart: true; running: raiz.aLaVista; onTriggered: df.running = true }
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        x: 18; y: 16; width: parent.width - 36; spacing: 8
        Row { spacing: 8; Icono { text: "󰋊"; color: raiz.ac; tam: 18 } Texto { text: raiz.todos ? Idioma.t("Discos") : Idioma.t("Disco"); font.weight: Font.DemiBold } }
        Repeater {
            model: raiz.discos
            Column {
                required property var modelData
                width: parent.width; spacing: 4
                Texto { visible: raiz.todos; text: modelData.punto; font.pixelSize: 11; elide: Text.ElideMiddle; width: parent.width }
                // a click opens that disk in the file manager
                Rectangle { width: parent.width; height: 10; radius: 5; color: Paleta.velo(zd.containsMouse ? 0.2 : 0.1)
                    MouseArea { id: zd; anchors.fill: parent; anchors.margins: -12; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", modelData.punto]) }
                    Rectangle { width: parent.width * modelData.usado; height: parent.height; radius: 5; color: modelData.usado > 0.9 ? Paleta.error : raiz.ac } }
                Texto { text: modelData.libre + " " + modelData.total; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            }
        }
    }
}
