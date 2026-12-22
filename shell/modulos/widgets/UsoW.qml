import QtQuick
import Quickshell.Widgets
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Today's screen time: the total, the last seven days in bars and the apps in front the longest (servicios/Uso.qml, only on this computer)
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool encendido: Ajustes.a.usoActivo
    readonly property var apps: encendido ? Uso.primeras.slice(0, Cat.opcion(datos, "apps")) : []
    readonly property real mayor: Math.max(3600, ...Uso.semana.map(d => d.total))      // (an hour of scale at least, as in the Centre)
    readonly property bool pideVelo: !encendido
    implicitWidth: 290; implicitHeight: encendido ? 112 + (apps.length ? 10 + apps.length * 30 : Cat.opcion(datos, "apps") > 0 ? 28 : 0) : 132
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        visible: !raiz.encendido; anchors.centerIn: parent; width: parent.width - 36; spacing: 12
        Texto { width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: Idioma.t("Cuenta cuánto usas cada app. Se queda en este equipo."); color: Paleta.suave; font.pixelSize: 12 }
        Boton { anchors.horizontalCenter: parent.horizontalCenter; icono: "󰔟"; texto: Idioma.t("Activar"); activo: true; onPulsado: Ajustes.a.usoActivo = true }
    }
    Column {
        visible: raiz.encendido; x: 18; y: 16; width: parent.width - 36; spacing: 14
        Item {
            width: parent.width; height: 76
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2; width: parent.width - barras.width - 12
                Texto { text: Idioma.t("Hoy"); color: raiz.ac; font.pixelSize: 12; font.weight: Font.DemiBold }
                Texto { width: parent.width; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13; text: Uso.texto(Uso.totalHoy); font.pixelSize: 24; font.weight: Font.DemiBold; font.family: Estilo.fuenteTitulo } }
            Row {
                id: barras
                anchors.right: parent.right; anchors.bottom: parent.bottom; spacing: 6
                Repeater {
                    model: raiz.encendido ? Uso.semana : []
                    Column {
                        id: dia
                        required property var modelData
                        required property int index
                        spacing: 4
                        Item { width: 12; height: 56
                            Rectangle { width: 12; height: Math.max(4, 56 * dia.modelData.total / raiz.mayor); anchors.bottom: parent.bottom; radius: 4; color: dia.index === 6 ? raiz.ac : Paleta.alfa(raiz.ac, 0.35) } }
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.fecha(dia.modelData.fecha, "ddd").charAt(0).toUpperCase(); font.pixelSize: 9; color: Paleta.suave }
                    }
                }
            }
        }
        Texto { visible: raiz.apps.length === 0 && Cat.opcion(raiz.datos, "apps") > 0; text: Idioma.t("Aún no hay nada de hoy"); color: Paleta.suave; font.pixelSize: 11 }
        Column {
            width: parent.width; spacing: 10
            Repeater {
                model: raiz.apps
                Item {
                    id: ap
                    required property var modelData
                    readonly property var app: Apps.porId(modelData.clase)
                    width: parent.width; height: 20
                    IconImage { implicitSize: 18; anchors.verticalCenter: parent.verticalCenter; source: Irokai.icono(ap.app ? ap.app.icon : "", "application-x-executable") }
                    Texto { x: 26; width: parent.width - 26 - cuanto.width - 8; elide: Text.ElideRight; text: Apps.nombre(ap.modelData.clase); font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    Texto { id: cuanto; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Uso.texto(ap.modelData.s); color: Paleta.suave; font.pixelSize: 11 }
                }
            }
        }
    }
}
