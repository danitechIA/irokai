import QtQuick
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat
import "../../servicios"

// Notes: free text that saves itself (~/.config/irokai/notas/<n>.txt, one per widget)
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 300; implicitHeight: 220
    // Each note is tied to the widget's uid. Tying it to the list position (notas/0.txt, 1.txt…) shuffled notes
    // around when an earlier widget was removed. Old notes are copied once to their fixed file ("nota<n>", the same on
    // every display, so two copies of the widget don't pick different names).
    readonly property string dir: Quickshell.env("HOME") + "/.config/irokai/notas/"
    readonly property string archivo: datos.uid ? dir + datos.uid + ".txt" : ""
    Component.onCompleted: if (!datos.uid && datos.i !== undefined) {
        const u = "nota" + datos.i
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1"; [ -f "$1/$2.txt" ] && cp -n "$1/$2.txt" "$1/$3.txt"; true', "sh", dir, String(datos.i), u])
        migrar.u = u; migrar.start()
    }
    Timer { id: migrar; property string u; interval: 400; onTriggered: Widgets_.cambiar(raiz.datos.i, "uid", u) }
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 12; text: Cat.opcion(raiz.datos, "titulo"); color: raiz.ac; font.weight: Font.DemiBold }
    // watches the file: if the note is on both displays, what you type on one shows up on the other (without overwriting it)
    FileView { id: fv; path: raiz.archivo; printErrors: false; atomicWrites: true; watchChanges: true
        onFileChanged: if (!campo.activeFocus) reload()
        onLoaded: if (!campo.activeFocus) campo.text = text() }
    Timer { id: guardar; interval: 800; onTriggered: fv.setText(campo.text) }
    Flickable {
        x: 16; y: 38; width: parent.width - 32; height: parent.height - 50; clip: true
        contentHeight: campo.implicitHeight; boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: campo; width: parent.width; wrapMode: TextEdit.Wrap; color: Paleta.texto; selectByMouse: true
            font.family: Estilo.fuente; font.pixelSize: Estilo.texto
            onTextChanged: if (activeFocus) guardar.restart()
            Texto { visible: !campo.text && !campo.activeFocus; text: "Escribe aquí…"; color: Paleta.suave }
        }
    }
}
