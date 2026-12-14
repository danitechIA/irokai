import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"

// A settings row: icon, text, description and its control
Item {
    id: raiz
    property var f
    property int tono: 0
    property int orden: 0
    readonly property color t: Estilo.tono(tono)
    readonly property real altoArriba: Math.max(60, col.implicitHeight + 22)
    // pills that don't fit beside the full title (large font, narrow window) go under the text
    // (otherwise the title got cut: "Qué pant…" with the 4 display options)
    readonly property bool opsAbajo: f.tipo === "opciones" && width > 0 && !!opsFila.item
                                     && opsFila.item.implicitWidth > width - 24 - 36 - 36 - Math.min(titulo.implicitWidth, 260)
    implicitHeight: altoArriba + (opsAbajo && opsDebajo.item ? opsDebajo.item.implicitHeight + 10 : 0)
    // Each row creates ONLY the control for its type (Loader active according to f.tipo). Creating all of them (switch,
    // slider, two option sets, buttons, text field) and hiding the unused ones meant ~6× the needed items, and the
    // Bar tab (70 rows) took ~200 ms to build (dev/rendimiento.py)
    Rectangle { anchors.fill: parent; radius: Math.round(14 * Estilo.radio / 18); color: Paleta.velo(zona.containsMouse ? 0.08 : 0.04); border.width: 1; border.color: Paleta.velo(zona.containsMouse ? 0.12 : 0.06)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Behavior on border.color { ColorAnimation { duration: Estilo.rapido } } }
    // cascading entry
    property bool animar: true   // false: a row that appears because of a click shows up in place, no cascade
    opacity: animar ? 0 : 1; transform: Translate { id: desliz; y: raiz.animar ? 10 : 0 }
    Component.onCompleted: if (animar) aparecer.start()
    SequentialAnimation { id: aparecer
        PauseAnimation { duration: Ajustes.a.listasCascada ? Math.min(raiz.orden, 14) * 22 : 0 }
        ParallelAnimation {
            NumberAnimation { target: raiz; property: "opacity"; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
            NumberAnimation { target: desliz; property: "y"; to: 0; duration: Estilo.lento; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaEntrada } } }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    RowLayout {
        anchors.left: parent.left; anchors.right: parent.right; height: raiz.altoArriba; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: Math.round(12 * Estilo.aire)
        Item { implicitWidth: 36; implicitHeight: 36
            Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: raiz.t }
            Icono { anchors.centerIn: parent; text: raiz.f.i; tam: 17; color: Estilo.sobreTono(raiz.tono) } }
        ColumnLayout {
            id: col; Layout.fillWidth: true; spacing: 1
            Texto { id: titulo; text: raiz.f.t; Layout.fillWidth: true; elide: Text.ElideRight; font.weight: Font.Medium; color: Paleta.texto }
            Texto { text: raiz.f.sub; visible: text !== ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
        }
        Loader { active: raiz.f.tipo === "interruptor"; visible: active
            sourceComponent: Component { Interruptor { tinte: raiz.t; sobreTinte: Estilo.sobreTono(raiz.tono); marcado: !!raiz.f.valor; onCambiado: (v) => raiz.f.cambiar(v) } } }
        Loader { id: opsFila; active: raiz.f.tipo === "opciones"; visible: active && !raiz.opsAbajo
            sourceComponent: Component { Opciones { tinte: raiz.t; opciones: raiz.f.opciones || []; valores: raiz.f.valores || []; actual: raiz.f.valor; onElegido: (v) => raiz.f.cambiar(v) } } }
        // Number: slider + value; mouse wheel and dragging move in the setting's step
        Loader { active: raiz.f.tipo === "numero"; visible: active; sourceComponent: Component { Row {
            spacing: Math.round(10 * Estilo.aire)
            Texto { text: raiz.f.etiqueta || ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; width: 58; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
            Deslizador {
                width: 190; tinte: raiz.t; anchors.verticalCenter: parent.verticalCenter
                valor: raiz.f.tipo === "numero" ? (raiz.f.valor - raiz.f.min) / (raiz.f.max - raiz.f.min) : 0
                onMovido: (t) => { const p = raiz.f.paso || 1; let v = raiz.f.min + t * (raiz.f.max - raiz.f.min)
                    // steps counted from the minimum and clamped: with minimum 0.25 and step 0.02, 25 % couldn't be set (it gave 26 %)
                    v = Math.min(raiz.f.max, Math.max(raiz.f.min, raiz.f.min + Math.round((v - raiz.f.min) / p) * p))
                    raiz.f.cambiar(Math.round(v * 1000) / 1000) }
            }
        } } }
        // Reset to default (only if changed). Its slot is always reserved on setting rows: otherwise flipping a switch
        // back to its default made the button vanish and the switch jumped 42 px under the
        // pointer (the second click landed on nothing)
        Item { visible: !!raiz.f.clave; implicitWidth: 30; implicitHeight: 30
            Boton { anchors.fill: parent; visible: !Ajustes.esDeFabrica(raiz.f.clave); icono: "󰑐"; onPulsado: Ajustes.restablecer(raiz.f.clave) } }
        // A fixed state (e.g. "Necesario" in Arranque): a quiet label, not a button that does nothing when clicked
        Loader { active: raiz.f.tipo === "etiqueta"; visible: active; sourceComponent: Component { Rectangle {
            implicitWidth: et.implicitWidth + 22; implicitHeight: 26; radius: 13; color: "transparent"; border.width: 1; border.color: Paleta.velo(0.14)
            Texto { id: et; anchors.centerIn: parent; text: raiz.f.texto || ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } } } }
        Loader { active: raiz.f.tipo === "boton"; visible: active
            sourceComponent: Component { Boton { texto: raiz.f.texto || ""; colorActivo: raiz.t; onPulsado: raiz.f.hacer() } } }
        Loader { active: raiz.f.tipo === "botones"; visible: active; sourceComponent: Component { Row {
            spacing: 6
            Repeater { model: raiz.f.botones || []
                Boton { required property var modelData; texto: modelData[0]; colorActivo: raiz.t; onPulsado: modelData[1]() } }
        } } }
        // Colour: swatch + hex field + eyedropper (any colour on screen)
        Loader { active: raiz.f.tipo === "color"; visible: active; sourceComponent: Component { Row {
            spacing: Math.round(8 * Estilo.aire)
            Rectangle { width: 32; height: 32; radius: Math.round(10 * Estilo.radioPeq / 12); color: raiz.f.valor || "transparent"; border.width: 1; border.color: Paleta.velo(0.25) }
            Item { width: 110; height: 32
                Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.velo(0.07); border.width: 1; border.color: hex.activeFocus ? raiz.t : Paleta.velo(0.08) }
                TextInput { id: hex; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                    font.pixelSize: Estilo.textoPeq + 1; font.family: Estilo.fuenteMono; text: raiz.f.valor || ""; color: Paleta.texto; clip: true; maximumLength: 7
                    onAccepted: { const v = "#" + text.trim().replace(/^#/, ""); if (/^#[0-9a-fA-F]{6}$/.test(v)) raiz.f.cambiar(v.toLowerCase()); focus = false } } }
            Boton { icono: "󰈊"; onPulsado: raiz.f.cuentagotas() }
        } } }
        Loader { active: raiz.f.tipo === "texto"; visible: active; sourceComponent: Component { Item {
            implicitWidth: 220; implicitHeight: 32
            Rectangle { anchors.fill: parent; radius: Math.round(10 * Estilo.radioPeq / 12); color: Paleta.velo(0.07); border.width: 1; border.color: entrada.activeFocus ? raiz.t : Paleta.velo(0.08) }
            TextInput { id: entrada; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }   // (with an 8 margin all round only 16 px were left and the text was clipped at the bottom)
                font.pixelSize: Estilo.textoPeq + 1; text: raiz.f.valor || ""; color: Paleta.texto; font.family: Estilo.fuente; clip: true
                // the "add" fields (save profile, import, calendar) clear themselves on apply; otherwise it looked like nothing happened
                onAccepted: { raiz.f.cambiar(text.trim()); if (!raiz.f.valor) { text = ""; focus = false } }
                Texto { anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; font.pixelSize: parent.font.pixelSize; visible: !parent.text && !parent.activeFocus; text: raiz.f.nota || "Automática"; color: Paleta.suave } }
        } } }
    }
    Loader { id: opsDebajo; active: raiz.opsAbajo; x: 12 + 36 + 12; y: raiz.altoArriba - 8
        sourceComponent: Component { Opciones { tinte: raiz.t; opciones: raiz.f.opciones || []; valores: raiz.f.valores || []; actual: raiz.f.valor; onElegido: (v) => raiz.f.cambiar(v) } } }
}
