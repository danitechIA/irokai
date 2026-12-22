import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Grupos.js" as G

// Notification centre with the month calendar (right click on the clock)
Panel {
    id: panel
    nombre: "notificaciones"
    desde: "derecha"
    // next to the clock you clicked, not floating halfway down the screen
    alturaLado: Ajustes.a.barraPosicion === "abajo" ? 1 : 0
    ancho: Math.round(420 * Math.max(1, 0.1 + 0.9 * Estilo.escala))
    // as tall as what it has to say, up to a limit: with no notifications it was a 760 px card with a bell in the middle
    readonly property int tope: Math.min(screen.height - 110, 760)
    alto: Math.min(tope, col.implicitHeight + 32)
    readonly property bool vacio: Notificaciones.lista.length === 0
    property var desplegadas: []     // apps showing all their notifications (otherwise 3 and "Ver N más")
    onAbriendo: { desplegadas = []; elegido = -1; caja.forceActiveFocus() }     // collapsed again every time it opens
    // keyboard: ↑/↓ choose, Enter opens it (or unfolds the group), Delete removes it, L leaves it for later (then 1, 2 or 3), M do not disturb
    property int elegido: -1
    readonly property var filas: G.vista(Notificaciones.agrupada, desplegadas)
    // the mark follows its notification: by position, one arriving moved it to another, and Delete removed the wrong one
    property string marcada: ""
    onElegidoChanged: marcada = elegido >= 0 && elegido < filas.length ? filas[elegido].id : ""
    onFilasChanged: {
        if (elegido < 0) return
        const i = filas.findIndex(f => f.id === marcada)
        if (i >= 0) elegido = i; else marcada = filas.length ? filas[Math.min(elegido, filas.length - 1)].id : ""
    }
    function desplegar(m) { desplegadas = m.mas ? desplegadas.concat([m.app]) : desplegadas.filter(a => a !== m.app) }
    caja.Keys.onPressed: (k) => {
        const n = avisos.count, e = Math.min(elegido, n - 1), m = e >= 0 ? filas[e] : null, grupo = !!m && !!(m.mas || m.menos)
        if (k.key === Qt.Key_Down || k.key === Qt.Key_Up) { if (n) { elegido = Math.max(0, Math.min(n - 1, e + (k.key === Qt.Key_Down ? 1 : -1))); avisos.verElegido() } }
        else if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier)) Notificaciones.recuperar()
        else if (k.key === Qt.Key_M) { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 }
        else if (!m) return
        else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter) { if (grupo) desplegar(m); else avisos.itemAtIndex(e).item.abrir() }
        else if (k.key === Qt.Key_Delete && !grupo) Notificaciones.quitar(m.id)
        else if (k.key === Qt.Key_L && !grupo) { const t = avisos.itemAtIndex(e).item; t.eligiendo = !t.eligiendo }
        else if (k.key >= Qt.Key_1 && k.key <= Qt.Key_3 && !grupo && avisos.itemAtIndex(e).item.eligiendo) avisos.itemAtIndex(e).item.luego(k.key - Qt.Key_1)
        else return
        k.accepted = true
    }
    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        id: col
        anchors.fill: parent; anchors.margins: 16; spacing: Math.round(12 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true
            Texto { text: Idioma.t("Avisos"); font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos; Layout.fillWidth: true; elide: Text.ElideRight; Layout.minimumWidth: Math.min(implicitWidth, 150) }
            // (it gives way to the title: with large text in English one was drawn over the other)
            Texto { text: Idioma.t("No molestar"); color: Paleta.suave; Layout.fillWidth: true; Layout.maximumWidth: Math.ceil(implicitWidth); elide: Text.ElideRight; horizontalAlignment: Text.AlignRight }
            Interruptor { marcado: Ajustes.a.noMolestar; onCambiado: (v) => { Ajustes.a.noMolestar = v; Ajustes.a.noMolestarFin = 0 } }
            Boton { icono: "󰎟"; texto: Idioma.t("Vaciar"); visible: Notificaciones.lista.length > 0; onPulsado: Notificaciones.limpiar() }
            Boton { icono: "󰕌"; texto: Idioma.t("Deshacer"); visible: panel.vacio && Notificaciones.limpiados.length > 0; onPulsado: Notificaciones.recuperar() }
        }
        RowLayout {      // the ones left for later
            visible: Notificaciones.pospuestos.length > 0; Layout.fillWidth: true
            Icono { text: "󰥔"; tam: 15; color: Paleta.acento }
            Texto { Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                readonly property var l: Notificaciones.pospuestos
                text: !l.length ? "" : (l.length === 1 ? (l[0].titulo || l[0].app) : l.length + Idioma.t(" para luego")) + " · " + Reloj.horaDe(new Date(l[0].fin)) }
            Boton { texto: Idioma.t("Ahora"); implicitHeight: 26; onPulsado: Notificaciones.devolver(() => true) }
        }
        ListView {
            id: avisos
            // the chosen one stays in sight when the list changes or it grows
            function verElegido() { if (panel.elegido >= 0 && count) positionViewAtIndex(Math.min(panel.elegido, count - 1), ListView.Contain) }
            onCountChanged: Qt.callLater(verElegido)
            onContentHeightChanged: Qt.callLater(verElegido)
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: panel.vacio ? 96 : Math.min(160, contentHeight)
            Layout.preferredHeight: panel.vacio ? 96 : contentHeight
            clip: true; spacing: Math.round(8 * Estilo.aire)
            // only the ids: with the list itself, dismissing one notification destroyed and rebuilt them all, and nothing could slide
            model: ScriptModel { values: panel.filas.map(f => f.id) }
            ScrollBar.vertical: ScrollBar {}
            delegate: Column {
                id: celda
                required property string modelData
                required property int index
                readonly property int lugar: panel.filas.findIndex(f => f.id === modelData)
                property var ultimo: null      // it leaves with its text still on
                readonly property var dato: lugar >= 0 ? panel.filas[lugar] : ultimo
                onDatoChanged: if (dato) ultimo = dato
                readonly property string app: dato ? dato.app || "" : ""
                property bool primera: false
                readonly property bool _primera: lugar === 0 || (lugar > 0 && panel.filas[lugar - 1].app !== panel.filas[lugar].app)
                on_PrimeraChanged: if (lugar >= 0) primera = _primera
                Component.onCompleted: primera = _primera
                readonly property alias item: carga.item
                width: ListView.view.width
                Item {      // the app's name, over its first notification
                    visible: celda.primera; width: parent.width; height: 34
                    Texto { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: celda.app || Idioma.t("Otras"); font.weight: Font.DemiBold; color: Paleta.suave }
                    Row {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        readonly property bool callada: Notificaciones.callada(celda.app)
                        Boton { icono: parent.callada ? "󰂛" : "󰂚"; texto: parent.callada ? Idioma.t("Silenciada") : ""; implicitHeight: 26
                            onPulsado: Notificaciones.callar(celda.app, !parent.callada) }
                        Boton { icono: "󰅖"; implicitHeight: 26; implicitWidth: 30; onPulsado: Notificaciones.quitarApp(celda.app) }
                    }
                }
                Loader {
                    id: carga
                    readonly property bool elegida: celda.index === panel.elegido
                    width: parent.width
                    sourceComponent: !celda.dato ? null : celda.dato.mas || celda.dato.menos ? fila : aviso
                    Component { id: aviso; Aviso { n: celda.dato; mostrarApp: false; elegida: carga.elegida; onCerrar: Notificaciones.quitar(celda.modelData) } }
                    Component { id: fila
                        Boton { implicitHeight: 30; texto: celda.dato.mas ? Idioma.t("Ver ") + celda.dato.mas + Idioma.t(" más") : Idioma.t("Ver menos"); icono: celda.dato.mas ? "󰅀" : "󰅃"
                            activo: carga.elegida; onPulsado: panel.desplegar(celda.dato) } }
                }
            }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Estilo.normal } }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Estilo.rapido } }
            displaced: Transition { NumberAnimation { properties: "y"; duration: Estilo.normal; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Estilo.normal } }
            Column {
                anchors.centerIn: parent; visible: Notificaciones.lista.length === 0; spacing: Math.round(8 * Estilo.aire)
                Icono { text: Ajustes.a.noMolestar ? "󰂛" : "󰂚"; tam: 32; color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
                Texto { text: Idioma.t("Todo al día"); color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
        // muted apps with nothing in the list: otherwise there would be no way to bring them back
        Flow {
            id: mudas
            readonly property var apps: Notificaciones.calladas.filter(a => !Notificaciones.lista.some(n => n.app === a))
            Layout.fillWidth: true; visible: apps.length > 0; spacing: 6
            Repeater { model: mudas.apps
                Boton { required property string modelData
                    implicitHeight: 28; icono: "󰂛"; texto: modelData || Idioma.t("Otras"); onPulsado: Notificaciones.callar(modelData, false) } }
        }
        // on short screens the calendar hides: otherwise, with many notifications, the list shrank to ~60 px and showed
        // half a notification (300 notifications on a 500 px screen)
        Calendario { Layout.fillWidth: true; visible: panel.tope >= 620 }
    }
}
