import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Tasks: a checklist. Type and press Enter to add; click the box = done; × = remove. Saves itself
// (~/.config/irokai/tareas/<uid>.json, one per widget, with its fixed id; the list is componentes/ListaTareas).
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool ocultarHechas: Cat.opcion(datos, "ocultarHechas")
    implicitWidth: 300; implicitHeight: Math.min(420, lista.altoContenido)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    ListaTareas {
        id: lista; anchors.fill: parent; uid: raiz.datos.uid || ""; ocultarHechas: raiz.ocultarHechas; ac: raiz.ac; sobreAc: Estilo.sobreTono(raiz.nTono)
        titulo: raiz.datos && raiz.datos.titulo !== undefined ? raiz.datos.titulo : Idioma.t(Cat.opcion(raiz.datos, "titulo"))
    }
}
