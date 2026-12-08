import QtQuick
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Tareas: lista con casillas. Escribe y Enter para añadir; clic en la casilla = hecha; × = quitar. Se guarda sola
// (~/.config/irokai/tareas/<uid>.json, una por widget, con su identificador fijo).
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool ocultarHechas: Cat.opcion(datos, "ocultarHechas")
    property var tareas: []          // [{t, h}]
    readonly property var vistas: ocultarHechas ? tareas.filter(x => !x.h) : tareas
    readonly property int pendientes: tareas.filter(x => !x.h).length
    implicitWidth: 300; implicitHeight: Math.min(420, 92 + Math.max(1, vistas.length) * 30)
    readonly property string archivo: datos.uid ? Quickshell.env("HOME") + "/.config/irokai/tareas/" + datos.uid + ".json" : ""
    Component.onCompleted: if (!datos.uid && datos.i !== undefined) Widgets_.cambiar(datos.i, "uid", "tareas" + datos.i)
    FileView { id: fv; path: raiz.archivo; printErrors: false; atomicWrites: true; watchChanges: true; onFileChanged: reload()   // (la otra pantalla)
        onLoaded: { try { const l = JSON.parse(text()); if (Array.isArray(l)) raiz.tareas = l.filter(x => x && typeof x.t === "string").slice(0, 100) }
            // roto: copia intacta antes de que la siguiente tarea lo sobrescriba (como shell.json)
            catch (e) { if (text().trim()) Quickshell.execDetached(["cp", "-f", fv.path, fv.path + ".roto"]) } } }
    function guardar(l) { tareas = l; if (archivo) fv.setText(JSON.stringify(l)) }
    function anadir(t) { t = t.trim(); if (t) guardar(tareas.concat([{ t: t.slice(0, 200), h: false }])) }
    function alternar(x) { guardar(tareas.map(y => y === x ? { t: y.t, h: !y.h } : y)) }
    function quitar(x) { guardar(tareas.filter(y => y !== x)) }

    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Row {
        x: 16; y: 12; spacing: 8
        Texto { text: Cat.opcion(raiz.datos, "titulo"); color: raiz.ac; font.weight: Font.DemiBold }
        Texto { text: raiz.pendientes ? raiz.pendientes + " por hacer" : raiz.tareas.length ? "Todo hecho" : ""; color: Paleta.suave; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
    }
    Flickable {
        x: 12; y: 36; width: parent.width - 24; height: parent.height - 36 - 50; clip: true
        contentHeight: col.implicitHeight; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col; width: parent.width; spacing: 2
            Repeater {
                model: raiz.vistas
                Item {
                    id: fila
                    required property var modelData
                    width: col.width; height: 28
                    Rectangle { anchors.fill: parent; radius: 8; color: zf.containsMouse ? Paleta.alfa(Paleta.texto, 0.06) : "transparent" }
                    MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                    Rectangle {
                        id: casilla; x: 4; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 6
                        color: fila.modelData.h ? raiz.ac : "transparent"; border.width: 2; border.color: fila.modelData.h ? raiz.ac : Paleta.alfa(Paleta.texto, 0.4)
                        Icono { anchors.centerIn: parent; visible: fila.modelData.h; text: "󰄬"; tam: 13; color: Estilo.sobreTono(raiz.nTono) }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.alternar(fila.modelData) }
                    }
                    Texto { x: 32; width: parent.width - 32 - 28; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                        text: fila.modelData.t; font.strikeout: fila.modelData.h; color: fila.modelData.h ? Paleta.suave : Paleta.texto }
                    Icono { visible: zf.containsMouse || zq.containsMouse; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                        text: "󰅖"; tam: 14; color: Paleta.suave
                        MouseArea { id: zq; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.quitar(fila.modelData) } }
                }
            }
            Texto { visible: raiz.vistas.length === 0; x: 6; text: "Sin tareas"; color: Paleta.suave }
        }
    }
    // añadir
    Rectangle {
        x: 12; width: parent.width - 24; height: 32; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; radius: 10
        color: Paleta.velo(0.07); border.width: 1; border.color: nueva.activeFocus ? raiz.ac : Paleta.velo(0.08)
        TextInput { id: nueva; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
            color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.texto; clip: true; maximumLength: 200
            onAccepted: { raiz.anadir(text); text = "" }
            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: "Nueva tarea… (Enter)"; color: Paleta.suave } }
    }
}
