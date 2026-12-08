import QtQuick
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat
import "../../servicios"

// Notas: texto libre que se guarda solo (~/.config/irokai/notas/<n>.txt, una por widget)
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 300; implicitHeight: 220
    // Cada nota va con el uid del widget. Antes iba con su posición en la lista (notas/0.txt, 1.txt…): al quitar un widget
    // de delante, las notas se cambiaban de sitio. Las antiguas se copian una vez a su archivo fijo («nota<n>», igual en
    // todas las pantallas, para que dos copias del widget no elijan nombres distintos).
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
    // vigila el archivo: si la nota está en las dos pantallas, lo que escribes en una aparece en la otra (y no lo pisa)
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
