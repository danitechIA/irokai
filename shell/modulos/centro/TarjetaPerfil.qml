import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"

// One of your saved desktops (Centre → Profiles): the picture taken when it was saved, its name and what can be done with it.
// Click: put it on. f = {t, foto, activo, hacer(), renombrar(name), acciones: [[glyph, name, function, asks first?]]}
Item {
    id: raiz
    property var f: ({})
    property int tono: 0
    readonly property color t: Estilo.tono(tono)
    readonly property bool encima: hh.hovered
    property bool escribiendo: false
    property int seguro: -1          // action waiting for its second click (delete)
    implicitHeight: col.implicitHeight + 20
    HoverHandler { id: hh; onHoveredChanged: if (!hovered) raiz.seguro = -1 }
    function empezar() { escribiendo = true; campo.text = f.t; campo.forceActiveFocus(); campo.selectAll() }
    function acabar(guardar) {
        const v = campo.text.trim(); escribiendo = false
        if (guardar && v && v !== f.t) f.renombrar(v)
    }

    Chaflan { anchors.fill: parent; corte: 14
        relleno: raiz.f.activo ? Paleta.alfa(raiz.t, 0.16) : Paleta.velo(raiz.encima ? 0.1 : 0.045)
        borde: raiz.f.activo ? raiz.t : Paleta.velo(raiz.encima ? 0.16 : 0.07); brillo: raiz.encima }
    MouseArea { id: zona; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: !raiz.escribiendo; onClicked: raiz.f.hacer() }
    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; spacing: 6
        scale: zona.pressed ? 0.98 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.rapido } }
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: Math.round(width * 9 / 16); clip: true
            radius: Math.round(8 * Estilo.radioPeq / 12); color: Paleta.velo(0.06)
            Icono { anchors.centerIn: parent; text: "󰍹"; tam: 30; color: Paleta.alfa(raiz.t, 0.7); visible: foto.status !== Image.Ready }
            Image { id: foto; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; sourceSize.width: 400
                source: raiz.f.foto || ""; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Estilo.normal } } }
            Rectangle { visible: !!raiz.f.activo; anchors { top: parent.top; right: parent.right; margins: 6 }
                width: puesto.implicitWidth + 16; height: 20; radius: 10; color: raiz.t
                Texto { id: puesto; anchors.centerIn: parent; text: Idioma.t("Puesto"); font.pixelSize: Math.round(10 * Estilo.escala); font.weight: Font.DemiBold; color: Estilo.sobreTono(raiz.tono) } }
        }
        Item {
            Layout.fillWidth: true; implicitHeight: 24
            Texto { visible: !raiz.escribiendo; anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight
                text: raiz.f.t || ""; font.weight: Font.DemiBold; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.texto }
            Rectangle { visible: raiz.escribiendo; anchors.fill: parent; radius: Math.min(8, Estilo.radioPeq); color: Paleta.velo(0.08); border.width: 1; border.color: raiz.t
                // (same rule as the CLI: letters, digits, spaces, "-" and "_", 31 at most)
                TextInput { id: campo; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 31
                    color: Paleta.texto; selectionColor: Paleta.alfa(raiz.t, 0.5); selectedTextColor: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.textoPeq + 1
                    onAccepted: raiz.acabar(true); onActiveFocusChanged: if (!activeFocus && raiz.escribiendo) raiz.acabar(true)
                    Keys.onEscapePressed: raiz.acabar(false) } }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Repeater {
                model: raiz.f.acciones || []
                Rectangle {
                    id: ac
                    required property var modelData
                    required property int index
                    readonly property bool pregunta: raiz.seguro === index
                    Layout.fillWidth: true; implicitHeight: 28; radius: Math.min(height / 2, Estilo.radioPeq)
                    color: pregunta ? Paleta.error : za.containsMouse ? Paleta.velo(0.14) : Paleta.velo(0.05)
                    Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                    Icono { anchors.centerIn: parent; text: ac.pregunta ? "󰄬" : ac.modelData[0]; tam: 15; color: ac.pregunta ? Paleta.fondo : za.containsMouse ? Paleta.texto : Paleta.suave }
                    MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (!containsMouse && ac.pregunta) raiz.seguro = -1
                        onClicked: { if (ac.modelData[2] === null) raiz.empezar(); else if (ac.modelData[3] && !ac.pregunta) raiz.seguro = ac.index; else { raiz.seguro = -1; ac.modelData[2]() } } }
                    readonly property bool nombrada: za.containsMouse
                    onNombradaChanged: pista.text = nombrada ? Idioma.t(modelData[1]) : pista.text === Idioma.t(modelData[1]) ? "" : pista.text
                    onPreguntaChanged: if (pregunta) pista.text = Idioma.t("Pulsa otra vez para borrarlo")
                }
            }
        }
        // what the button under the pointer does (icons alone don't say it)
        Texto { id: pista; Layout.fillWidth: true; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Estilo.textoPeq; color: Paleta.suave; text: "" }
    }
}
