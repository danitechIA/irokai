import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Calendario del mes (empieza en lunes, marca hoy; flechas para cambiar de mes), con nº de semana y próximos eventos opcionales
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property int nEventos: Agenda.hay ? Cat.opcion(datos, "eventos") : 0
    // con un día elegido (clic en el calendario), sus eventos; si no, los próximos
    readonly property var proximos: !Agenda.hay ? [] : cal.elegido ? Agenda.delDia(new Date(cal.elegido)).slice(0, 8) : nEventos > 0 ? Agenda.proximos(nEventos) : []
    implicitWidth: Cat.opcion(datos, "semanas") ? 322 : 300
    implicitHeight: cal.implicitHeight + 32 + (lista.visible ? lista.implicitHeight + 12 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Calendario { id: cal; acento: raiz.ac; semanas: Cat.opcion(raiz.datos, "semanas"); x: 16; y: 16; width: parent.width - 32 }
    Column {
        id: lista
        visible: raiz.proximos.length > 0
        x: 16; y: cal.y + cal.height + 12; width: parent.width - 32; spacing: 4
        Rectangle { width: parent.width; height: 1; color: Paleta.alfa(Paleta.texto, 0.08) }
        Repeater {
            model: raiz.proximos
            Row {
                required property var modelData
                spacing: 8; width: lista.width
                Rectangle { width: 3; height: 16; radius: 2; color: raiz.ac; anchors.verticalCenter: parent.verticalCenter }
                Texto { width: 74; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: Paleta.suave
                    text: modelData.todoDia ? modelData.inicio.slice(8, 10) + "/" + modelData.inicio.slice(5, 7) : modelData.inicio.slice(8, 10) + "/" + modelData.inicio.slice(5, 7) + " " + modelData.inicio.slice(11, 16) }
                Texto { width: parent.width - 74 - 19; anchors.verticalCenter: parent.verticalCenter; text: modelData.titulo; elide: Text.ElideRight; font.pixelSize: 12 }
            }
        }
    }
}
