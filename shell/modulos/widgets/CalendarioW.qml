import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Month calendar (starts on Monday, marks today; arrows change month), with optional week numbers and upcoming events
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property int nEventos: Agenda.hay ? Cat.opcion(datos, "eventos") : 0
    // with a day selected (click on the calendar), its events; otherwise the upcoming ones
    readonly property var proximos: !Agenda.hay ? [] : cal.elegido ? Agenda.delDia(new Date(cal.elegido)).slice(0, 8) : nEventos > 0 ? Agenda.proximos(nEventos) : []
    readonly property int anchoFecha: Ajustes.a.reloj24 ? 74 : 92
    implicitWidth: Cat.opcion(datos, "semanas") ? 322 : 300
    implicitHeight: cal.implicitHeight + 32 + (lista.visible ? lista.implicitHeight + 12 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Calendario { id: cal; acento: raiz.ac; anillo: raiz.datos.fondo === false && !raiz.datos.velado; semanas: Cat.opcion(raiz.datos, "semanas"); x: 16; y: 16; width: parent.width - 32 }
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
                Texto { width: raiz.anchoFecha; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: Paleta.suave
                    text: modelData.todoDia ? modelData.inicio.slice(8, 10) + "/" + modelData.inicio.slice(5, 7) : modelData.inicio.slice(8, 10) + "/" + modelData.inicio.slice(5, 7) + " " + Reloj.deTexto(modelData.inicio.slice(11, 16)) }
                Texto { width: parent.width - raiz.anchoFecha - 19; anchors.verticalCenter: parent.verticalCenter; text: modelData.titulo; elide: Text.ElideRight; font.pixelSize: 12 }
            }
        }
    }
}
