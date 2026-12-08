import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"

// Una fila de ajuste: icono, texto, explicación y su control
Item {
    id: raiz
    property var f
    property int tono: 0
    property int orden: 0
    readonly property color t: Estilo.tono(tono)
    readonly property real altoArriba: Math.max(60, col.implicitHeight + 22)
    // pastillas que no caben al lado del título entero (letra grande, ventana estrecha): van debajo del texto
    // (antes el título se cortaba: «Qué pant…» con las 4 opciones de pantallas)
    readonly property bool opsAbajo: f.tipo === "opciones" && width > 0 && !!opsFila.item
                                     && opsFila.item.implicitWidth > width - 24 - 36 - 36 - Math.min(titulo.implicitWidth, 260)
    implicitHeight: altoArriba + (opsAbajo && opsDebajo.item ? opsDebajo.item.implicitHeight + 10 : 0)
    // Cada fila crea SOLO el control de su tipo (Loader activo según f.tipo). Antes creaba todos —interruptor, deslizador,
    // dos juegos de opciones, botones, campo de texto— y escondía los que no tocaban: ~6 veces los elementos necesarios y la
    // pestaña Barra (70 filas) tardaba ~200 ms en montarse (04/12/2026, dev/rendimiento.py)
    Rectangle { anchors.fill: parent; radius: 14; color: Paleta.velo(zona.containsMouse ? 0.08 : 0.04); border.width: 1; border.color: Paleta.velo(0.06)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
    // entrada en cascada
    opacity: 0; transform: Translate { id: desliz; y: 10 }
    Component.onCompleted: aparecer.start()
    SequentialAnimation { id: aparecer
        PauseAnimation { duration: Ajustes.a.listasCascada ? Math.min(raiz.orden, 14) * 22 : 0 }
        ParallelAnimation {
            NumberAnimation { target: raiz; property: "opacity"; to: 1; duration: Estilo.normal; easing.type: Easing.OutCubic }
            NumberAnimation { target: desliz; property: "y"; to: 0; duration: Estilo.lento; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaEntrada } } }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    RowLayout {
        anchors.left: parent.left; anchors.right: parent.right; height: raiz.altoArriba; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: Math.round(12 * Estilo.aire)
        Item { implicitWidth: 36; implicitHeight: 36
            Rectangle { anchors.fill: parent; radius: 10; color: raiz.t }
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
        // Número: deslizador + valor; la rueda del ratón y el arrastre van al paso del ajuste
        Loader { active: raiz.f.tipo === "numero"; visible: active; sourceComponent: Component { Row {
            spacing: Math.round(10 * Estilo.aire)
            Texto { text: raiz.f.etiqueta || ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; width: 58; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
            Deslizador {
                width: 190; tinte: raiz.t; anchors.verticalCenter: parent.verticalCenter
                valor: raiz.f.tipo === "numero" ? (raiz.f.valor - raiz.f.min) / (raiz.f.max - raiz.f.min) : 0
                onMovido: (t) => { const p = raiz.f.paso || 1; let v = raiz.f.min + t * (raiz.f.max - raiz.f.min)
                    // pasos contados desde el mínimo y sin salirse: con mínimo 0,25 y paso 0,02 el 25 % no se podía poner (daba 26 %)
                    v = Math.min(raiz.f.max, Math.max(raiz.f.min, raiz.f.min + Math.round((v - raiz.f.min) / p) * p))
                    raiz.f.cambiar(Math.round(v * 1000) / 1000) }
            }
        } } }
        // Volver al valor de fábrica (solo si se ha cambiado). Su hueco se guarda siempre en las filas de ajuste: si no, al
        // tocar un interruptor que vuelve al valor de fábrica el botón desaparecía y el interruptor saltaba 42 px bajo el
        // ratón (el segundo clic caía en el vacío; 04/12/2026, clics reales)
        Item { visible: !!raiz.f.clave; implicitWidth: 30; implicitHeight: 30
            Boton { anchors.fill: parent; visible: !Ajustes.esDeFabrica(raiz.f.clave); icono: "󰑐"; onPulsado: Ajustes.restablecer(raiz.f.clave) } }
        Loader { active: raiz.f.tipo === "boton"; visible: active
            sourceComponent: Component { Boton { texto: raiz.f.texto || ""; colorActivo: raiz.t; onPulsado: raiz.f.hacer() } } }
        Loader { active: raiz.f.tipo === "botones"; visible: active; sourceComponent: Component { Row {
            spacing: 6
            Repeater { model: raiz.f.botones || []
                Boton { required property var modelData; texto: modelData[0]; colorActivo: raiz.t; onPulsado: modelData[1]() } }
        } } }
        Loader { active: raiz.f.tipo === "texto"; visible: active; sourceComponent: Component { Item {
            implicitWidth: 220; implicitHeight: 32
            Rectangle { anchors.fill: parent; radius: 10; color: Paleta.velo(0.07); border.width: 1; border.color: entrada.activeFocus ? raiz.t : Paleta.velo(0.08) }
            TextInput { id: entrada; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }   // (con margen 8 por todos lados quedaban 16 px y el texto salía cortado por abajo)
                font.pixelSize: Estilo.textoPeq + 1; text: raiz.f.valor || ""; color: Paleta.texto; font.family: Estilo.fuente; clip: true
                // los campos de «añadir» (guardar perfil, importar, calendario) se vacían al aplicarse: si no, parecía que no había pasado nada
                onAccepted: { raiz.f.cambiar(text.trim()); if (!raiz.f.valor) { text = ""; focus = false } }
                Texto { anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; font.pixelSize: parent.font.pixelSize; visible: !parent.text && !parent.activeFocus; text: raiz.f.nota || "Automática"; color: Paleta.suave } }
        } } }
    }
    Loader { id: opsDebajo; active: raiz.opsAbajo; x: 12 + 36 + 12; y: raiz.altoArriba - 8
        sourceComponent: Component { Opciones { tinte: raiz.t; opciones: raiz.f.opciones || []; valores: raiz.f.valores || []; actual: raiz.f.valor; onElegido: (v) => raiz.f.cambiar(v) } } }
}
