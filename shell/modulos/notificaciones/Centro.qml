import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Grupos.js" as G

// Centro de notificaciones con calendario del mes (clic derecho en la hora)
Panel {
    id: panel
    nombre: "notificaciones"
    desde: "derecha"
    ancho: 420; alto: Math.min(screen.height - 110, 760)
    property var desplegadas: []     // apps con todos sus avisos a la vista (si no, 3 y «Ver N más»)
    onAbriendo: desplegadas = []      // cada vez que se abre, plegadas otra vez
    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true
            Texto { text: "Avisos"; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos; Layout.fillWidth: true }
            Texto { text: "No molestar"; color: Paleta.suave }
            Interruptor { marcado: Ajustes.a.noMolestar; onCambiado: (v) => Ajustes.a.noMolestar = v }
            Boton { icono: "󰎟"; texto: "Borrar"; visible: Notificaciones.lista.length > 0; onPulsado: Notificaciones.limpiar() }
        }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 160
            clip: true; spacing: Math.round(8 * Estilo.aire)
            model: G.vista(Notificaciones.agrupada, panel.desplegadas)
            section.property: "app"
            section.delegate: Item {
                required property string section
                width: ListView.view.width; height: 34
                Texto { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: section || "Otras"; font.weight: Font.DemiBold; color: Paleta.suave }
                Boton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icono: "󰅖"; implicitHeight: 26; implicitWidth: 30
                    onPulsado: Notificaciones.quitarApp(section) }
            }
            ScrollBar.vertical: ScrollBar {}
            delegate: Loader {
                required property var modelData
                width: ListView.view.width
                sourceComponent: modelData.mas || modelData.menos ? fila : aviso
                Component { id: aviso; Aviso { n: modelData; mostrarApp: false; onCerrar: Notificaciones.quitar(modelData.id) } }
                Component { id: fila
                    Boton { implicitHeight: 30; texto: modelData.mas ? "Ver " + modelData.mas + " más" : "Ver menos"; icono: modelData.mas ? "󰅀" : "󰅃"
                        onPulsado: panel.desplegadas = modelData.mas ? panel.desplegadas.concat([modelData.app]) : panel.desplegadas.filter(a => a !== modelData.app) } }
            }
            displaced: Transition { NumberAnimation { properties: "y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
            Column {
                anchors.centerIn: parent; visible: Notificaciones.lista.length === 0; spacing: Math.round(8 * Estilo.aire)
                Icono { text: "󰂚"; tam: 42; color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
                Texto { text: "Todo al día"; color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
        // en pantallas bajas el calendario se esconde: si no, con muchos avisos la lista se quedaba en ~60 px y se veía medio
        // aviso cortado (auditoría de robustez: 300 avisos en una pantalla de 500 px)
        Calendario { Layout.fillWidth: true; visible: panel.alto >= 620 }
    }
}
