import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Apps: icons that launch apps with one click from the desktop (handy without a dock). The ones in the option, or the dock's pinned ones.
Item {
    id: raiz
    property var datos: ({})
    readonly property bool conImagen: true
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property int columnas: Cat.opcion(datos, "columnas")
    readonly property var ids: { const t = String(Cat.opcion(datos, "apps") || "").split(",").map(x => x.trim()).filter(x => x)
        return (t.length ? t : (Ajustes.a.dockFijados || [])).slice(0, 24) }
    // (looked up again when the installed app list changes: it isn't loaded yet at startup and the widget stayed empty)
    readonly property var apps: { const _ = DesktopEntries.applications.values.length; return ids.map(id => DesktopEntries.heuristicLookup(id)).filter(a => a !== null) }
    readonly property bool nombres: Cat.opcion(datos, "nombres")
    readonly property int celda: tam + (nombres ? 34 : 18)
    implicitWidth: apps.length ? Math.min(columnas, apps.length) * celda + 24 : 220
    implicitHeight: Math.max(1, Math.ceil(apps.length / Math.max(1, columnas))) * (tam + (nombres ? 36 : 18)) + 24
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Grid {
        anchors.centerIn: parent; columns: Math.max(1, raiz.columnas)
        Repeater {
            model: raiz.apps
            Item {
                id: a
                required property var modelData
                width: raiz.celda; height: raiz.tam + (raiz.nombres ? 36 : 18)
                Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 14; color: za.containsMouse ? Paleta.alfa(Paleta.texto, 0.08) : "transparent" }
                IconImage { id: ic; anchors.horizontalCenter: parent.horizontalCenter; y: 9; implicitSize: raiz.tam
                    source: Irokai.icono(a.modelData.icon, "application-x-executable")
                    scale: za.pressed ? 0.88 : 1; Behavior on scale { NumberAnimation { duration: Estilo.rapido } } }
                Texto { visible: raiz.nombres; anchors.horizontalCenter: parent.horizontalCenter; y: ic.y + raiz.tam + 4; width: parent.width - 6
                    horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: a.modelData.name; font.pixelSize: 11
                    color: raiz.datos.fondo === false && Ajustes.a.widgetsCaja === "nada" ? Fondo.tinta(0.95, raiz.datos) : Paleta.texto }
                MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Apps.abrir(a.modelData) }
            }
        }
    }
    Texto { anchors.centerIn: parent; visible: raiz.apps.length === 0; text: Idioma.t("Escribe apps en sus opciones"); color: Paleta.suave; font.pixelSize: 11 }
}
