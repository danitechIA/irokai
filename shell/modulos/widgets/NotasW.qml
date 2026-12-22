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
    // around when an earlier widget was removed (Widgets_.ponerUids copies the old ones to their fixed file).
    readonly property string dir: Quickshell.env("HOME") + "/.config/irokai/notas/"
    readonly property string archivo: datos.uid ? dir + datos.uid + ".txt" : ""
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 12; text: raiz.datos && raiz.datos.titulo !== undefined ? raiz.datos.titulo : Idioma.t(Cat.opcion(raiz.datos, "titulo")); color: raiz.ac; font.weight: Font.DemiBold }
    // watches the file: if the note is on both displays, what you type on one shows up on the other (without overwriting it)
    ArchivoVigilado { id: fv; path: raiz.archivo
        onFileChanged: if (!campo.activeFocus) reload()
        onLoaded: if (!campo.activeFocus) campo.text = text() }
    Timer { id: guardar; interval: 800; onTriggered: fv.setText(campo.text) }
    // changing desktop or restarting right after typing: the last words are written before leaving (waiting for the disk)
    function yaMismo() { if (!guardar.running || !fv.path) return; guardar.stop(); fv.blockWrites = true; fv.setText(campo.text); fv.blockWrites = false }
    Component.onDestruction: yaMismo()
    Connections { target: Ajustes; function onASalvo() { raiz.yaMismo() } }
    Flickable {
        id: hoja; x: 16; y: 38; width: parent.width - 32; height: parent.height - 50; clip: true
        contentHeight: campo.implicitHeight; boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: campo; width: parent.width; height: Math.max(implicitHeight, hoja.height); wrapMode: TextEdit.Wrap; color: Paleta.texto; selectByMouse: true
            font.family: Estilo.fuente; font.pixelSize: Estilo.texto
            onTextChanged: if (activeFocus) guardar.restart()
            onActiveFocusChanged: if (!activeFocus && guardar.running) { guardar.stop(); fv.setText(text) }      // (a reload in that 0.8 s brought the old text back)
            Texto { visible: !campo.text && !campo.activeFocus; text: Idioma.t("Escribe aquí…"); color: Paleta.suave }
        }
    }
}
