import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// A checklist that saves itself (~/.config/irokai/tareas/<uid>.json). Type and press Enter to add; click the box = done;
// × = remove. Used by the Tasks widget and the Focus panel: with the same uid they show the same list.
Item {
    id: raiz
    property string uid: ""
    property string titulo: Idioma.t("Tareas")
    property bool ocultarHechas: false
    property color ac: Paleta.acento
    property color sobreAc: Paleta.sobreAcento
    function escribir() { nueva.forceActiveFocus() }
    property var tareas: []          // [{t, h}]
    // each one with its place "i": a Repeater hands out COPIES of the objects, so comparing them with === never matched and
    // neither the box nor the × did anything
    readonly property var vistas: tareas.map((x, i) => ({ t: x.t, h: !!x.h, i: i })).filter(x => !ocultarHechas || !x.h)
    // which task each row is (its text, numbered if repeated): ticking one keeps every row, so the box can fill in and the rest slide
    readonly property var filas: { const n = {}, m = {}; for (const x of vistas) { n["_" + x.t] = (n["_" + x.t] || 0) + 1; m[n["_" + x.t] + " " + x.t] = x } return m }
    readonly property int pendientes: tareas.filter(x => !x.h).length
    readonly property real altoContenido: 92 + Math.max(28, col.implicitHeight)
    readonly property string archivo: uid ? Quickshell.env("HOME") + "/.config/irokai/tareas/" + uid + ".json" : ""
    ArchivoVigilado { id: fv; path: raiz.archivo; onFileChanged: reload()   // (the other display)
        onLoaded: { try { const l = JSON.parse(text()); if (Array.isArray(l)) raiz.tareas = l.filter(x => x && typeof x.t === "string").slice(0, 100) }
            // broken: keep an intact copy before the next task overwrites it (like shell.json)
            catch (e) { if (text().trim()) Quickshell.execDetached(["cp", "-f", fv.path, fv.path + ".roto"]) } } }
    function guardar(l) { tareas = l; if (archivo) fv.setText(JSON.stringify(l)) }
    function anadir(t) { t = t.trim(); if (t) guardar(tareas.concat([{ t: t.slice(0, 200), h: false }])) }
    function alternar(i) { guardar(tareas.map((y, j) => j === i ? { t: y.t, h: !y.h } : y)) }
    // the × has no question, so for a few seconds the header offers to bring the task back to its place
    property var quitada: null       // { x, i }
    Timer { id: olvidarQuitada; interval: 8000; onTriggered: raiz.quitada = null }
    function quitar(i) { quitada = { x: tareas[i], i: i }; olvidarQuitada.restart(); guardar(tareas.filter((y, j) => j !== i)) }
    function deshacer() { if (!quitada) return; const l = tareas.slice(); l.splice(quitada.i, 0, quitada.x); quitada = null; olvidarQuitada.stop(); guardar(l) }

    Row {
        x: 16; y: 12; spacing: 8
        Texto { text: raiz.titulo; color: raiz.ac; font.weight: Font.DemiBold }
        Texto { text: raiz.pendientes ? raiz.pendientes + Idioma.t(" por hacer") : raiz.tareas.length ? Idioma.t("Todo hecho") : ""; color: Paleta.suave; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
    }
    Texto {
        visible: !!raiz.quitada; anchors.right: parent.right; anchors.rightMargin: 16; y: 13; text: Idioma.t("Deshacer"); color: raiz.ac; font.pixelSize: 11
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.deshacer() }
    }
    Flickable {
        x: 12; y: 36; width: parent.width - 24; height: parent.height - 36 - 50; clip: true
        contentHeight: col.implicitHeight; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col; width: parent.width; spacing: 2
            move: Transition { NumberAnimation { property: "y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Repeater {
                model: ScriptModel { values: Object.keys(raiz.filas) }
                Item {
                    id: fila
                    required property string modelData
                    property var ultimo: null
                    readonly property var dato: raiz.filas[modelData] || ultimo || ({ t: "", h: false, i: -1 })
                    onDatoChanged: ultimo = dato
                    width: col.width; height: Math.max(28, letras.implicitHeight + 8)      // (long ones were cut off with no way to read them)
                    Rectangle { anchors.fill: parent; radius: 8; color: zf.containsMouse ? Paleta.alfa(Paleta.texto, 0.06) : "transparent" }
                    MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                    Rectangle {
                        id: casilla; x: 4; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 6
                        color: fila.dato.h ? raiz.ac : "transparent"; border.width: 2; border.color: fila.dato.h ? raiz.ac : Paleta.alfa(Paleta.texto, 0.4)
                        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                        Icono { anchors.centerIn: parent; text: "󰄬"; tam: 13; color: raiz.sobreAc
                            visible: scale > 0; scale: fila.dato.h ? 1 : 0; Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } } }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.alternar(fila.dato.i) }
                    }
                    Texto { id: letras; x: 32; width: parent.width - 32 - 28; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap
                        text: fila.dato.t; font.strikeout: fila.dato.h; color: fila.dato.h ? Paleta.suave : Paleta.texto }
                    Icono { visible: zf.containsMouse || zq.containsMouse || Paneles.conTeclado; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                        text: "󰅖"; tam: 14; color: Paleta.suave
                        MouseArea { id: zq; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.quitar(fila.dato.i) } }
                }
            }
            Texto { visible: raiz.vistas.length === 0; x: 6; text: Idioma.t("Sin tareas"); color: Paleta.suave }
        }
    }
    // add
    Rectangle {
        x: 12; width: parent.width - 24; height: 32; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; radius: 10
        color: Paleta.velo(0.07); border.width: 1; border.color: nueva.activeFocus ? raiz.ac : Paleta.velo(0.08)
        TextInput { id: nueva; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
            color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.texto; clip: true; maximumLength: 200
            onAccepted: { raiz.anadir(text); text = "" }
            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: Idioma.t("Nueva tarea… (Enter)"); color: Paleta.suave } }
    }
}
