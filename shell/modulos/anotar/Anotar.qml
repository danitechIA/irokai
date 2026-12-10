import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Screen annotation (Super+Shift+A): draw over everything with the mouse. Colours, thickness, undo (Ctrl+Z),
// clear (Del), pen/arrow/rectangle (P/F/R), copy a screenshot with the drawing (Ctrl+C) and exit (Esc or the button).
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property bool abierto: Paneles.abierto === "anotar" && (!Hyprland.focusedMonitor || Hyprland.focusedMonitor.name === modelData.name)
    visible: abierto
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-anotar"
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var colores: [Paleta.acento, "#ff4d4d", "#ffd84d", "#4dd2ff", "#ffffff", "#111111"]
    property color tinta: colores[1]
    property int grosor: 4
    property string herramienta: "lapiz"     // lapiz | marcador | flecha | caja | texto
    property var trazos: []          // [{c, g, p: [Qt.point…]}]
    onTrazosChanged: lienzo.requestPaint()
    property var actual: null
    property bool capturando: false
    onAbiertoChanged: if (abierto) { trazos = []; escritura.visible = false; lienzo.requestPaint(); raiz.forceActiveFocus() }
    // text: a click opens a field to type in; Enter (or clicking outside) paints it, Esc discards it
    function fijarTexto() {
        if (escritura.visible && campo.text.trim())
            trazos = trazos.concat([{ c: tinta.toString(), g: grosor, h: "texto", p: [Qt.point(escritura.x, escritura.y)], t: campo.text }])
        escritura.visible = false; campo.text = ""; raiz.forceActiveFocus(); lienzo.requestPaint()
    }
    function tamTexto(g) { return 16 + g * 3 }

    function deshacer() { trazos = trazos.slice(0, -1); lienzo.requestPaint() }
    function borrar() { trazos = []; lienzo.requestPaint() }
    function copiar() {
        fijarTexto()
        capturando = true
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; grim -o \"$1\" - | wl-copy --type image/png && notify-send -a Irokai 'Captura con anotaciones copiada'", "sh", ventana.modelData.name])
        fin.restart()
    }
    Timer { id: fin; interval: 700; onTriggered: { ventana.capturando = false; Paneles.cerrar() } }

    Item {
        id: raiz
        anchors.fill: parent
        focus: true
        Keys.onPressed: (k) => {
            if (k.key === Qt.Key_Escape) Paneles.cerrar()
            else if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier)) ventana.deshacer()
            else if (k.key === Qt.Key_C && (k.modifiers & Qt.ControlModifier)) ventana.copiar()
            else if (k.key === Qt.Key_Delete || k.key === Qt.Key_Backspace) ventana.borrar()
            else if (k.key >= Qt.Key_1 && k.key <= Qt.Key_6) ventana.tinta = ventana.colores[k.key - Qt.Key_1]
            else if (k.key === Qt.Key_P) ventana.herramienta = "lapiz"
            else if (k.key === Qt.Key_F) ventana.herramienta = "flecha"
            else if (k.key === Qt.Key_R) ventana.herramienta = "caja"
            else if (k.key === Qt.Key_M) ventana.herramienta = "marcador"
            else if (k.key === Qt.Key_T) ventana.herramienta = "texto"
            else return
            k.accepted = true
        }
        // a nearly invisible veil: catches the mouse for drawing (and lets everything show through)
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.04) }
        Canvas {
            id: lienzo
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onPaint: {
                const c = getContext("2d"); c.reset(); c.lineCap = "round"; c.lineJoin = "round"
                const todos = ventana.actual ? ventana.trazos.concat([ventana.actual]) : ventana.trazos
                for (const t of todos) {
                    if (t.p.length < 1) continue
                    c.globalAlpha = t.h === "marcador" ? 0.35 : 1
                    c.strokeStyle = t.c; c.fillStyle = t.c; c.lineWidth = t.h === "marcador" ? t.g * 5 + 8 : t.g; c.beginPath()
                    const a = t.p[0], b = t.p[t.p.length - 1]
                    if (t.h === "texto") {
                        c.font = "bold " + ventana.tamTexto(t.g) + "px sans-serif"; c.textBaseline = "top"
                        // a thin dark outline: readable on any background
                        c.lineWidth = 3; c.strokeStyle = "rgba(0,0,0,0.55)"
                        const lineas = t.t.split("\n")
                        for (let i = 0; i < lineas.length; i++) { const y = a.y + i * ventana.tamTexto(t.g) * 1.25
                            c.strokeText(lineas[i], a.x, y); c.fillText(lineas[i], a.x, y) }
                        continue
                    }
                    if (t.h === "caja") { c.strokeRect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y)); continue }
                    if (t.h === "flecha") {
                        const ang = Math.atan2(b.y - a.y, b.x - a.x), L = Math.max(12, t.g * 4)
                        c.moveTo(a.x, a.y); c.lineTo(b.x, b.y); c.stroke()
                        c.beginPath(); c.moveTo(b.x, b.y)
                        c.lineTo(b.x - L * Math.cos(ang - 0.45), b.y - L * Math.sin(ang - 0.45))
                        c.lineTo(b.x - L * Math.cos(ang + 0.45), b.y - L * Math.sin(ang + 0.45)); c.closePath(); c.fill()
                        continue
                    }
                    c.moveTo(a.x, a.y)
                    for (let i = 1; i < t.p.length; i++) c.lineTo(t.p[i].x, t.p[i].y)
                    if (t.p.length === 1) c.lineTo(a.x + 0.1, a.y)
                    c.stroke()
                }
            }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.CrossCursor
            onPressed: (m) => {
                if (escritura.visible) { ventana.fijarTexto(); return }
                if (ventana.herramienta === "texto") { escritura.x = m.x; escritura.y = m.y; escritura.visible = true; campo.forceActiveFocus(); return }
                ventana.actual = { c: ventana.tinta.toString(), g: ventana.grosor, h: ventana.herramienta, p: [Qt.point(m.x, m.y)] }; lienzo.requestPaint() }
            // pen and highlighter: every point; arrow and box: just start and end
            onPositionChanged: (m) => { if (!ventana.actual) return
                if (ventana.actual.h === "lapiz" || ventana.actual.h === "marcador") ventana.actual.p.push(Qt.point(m.x, m.y)); else ventana.actual.p = [ventana.actual.p[0], Qt.point(m.x, m.y)]
                lienzo.requestPaint() }
            onReleased: { if (ventana.actual) ventana.trazos = ventana.trazos.concat([ventana.actual]); ventana.actual = null; lienzo.requestPaint() }
        }
        // the text field while typing (then it's painted onto the canvas)
        Item {
            id: escritura; visible: false
            width: Math.max(160, campo.contentWidth + 16); height: campo.contentHeight + 10
            Rectangle { anchors.fill: parent; anchors.margins: -4; radius: Math.round(6 * Estilo.radioPeq / 12); color: "transparent"; border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.5); visible: !ventana.capturando }
            TextEdit {
                id: campo; x: 0; y: 0; width: Math.max(160, contentWidth + 4)
                color: ventana.tinta; font.pixelSize: ventana.tamTexto(ventana.grosor); font.bold: true; font.family: "sans-serif"
                Keys.onPressed: (k) => {
                    if ((k.key === Qt.Key_Return || k.key === Qt.Key_Enter) && !(k.modifiers & Qt.ShiftModifier)) { ventana.fijarTexto(); k.accepted = true }
                    else if (k.key === Qt.Key_Escape) { campo.text = ""; ventana.fijarTexto(); k.accepted = true } }
            }
        }
        // Toolbar (hidden while copying the screenshot)
        Rectangle {
            visible: !ventana.capturando
            anchors.horizontalCenter: parent.horizontalCenter; y: 60
            width: herramientas.implicitWidth + 20; height: 48; radius: Math.round(24 * Estilo.radio / 18)
            color: Paleta.alfa(Paleta.fondo, 0.9); border.width: 1; border.color: Paleta.brilloBorde
            MouseArea { anchors.fill: parent }   // clicks here don't paint
            Row {
                id: herramientas; anchors.centerIn: parent; spacing: 8
                Repeater {
                    model: ventana.colores
                    Rectangle { required property var modelData; width: 26; height: 26; radius: Math.round(13 * Estilo.radioPeq / 12); anchors.verticalCenter: parent.verticalCenter
                        color: modelData; border.width: Qt.colorEqual(ventana.tinta, modelData) ? 3 : 1
                        border.color: Qt.colorEqual(ventana.tinta, modelData) ? Paleta.texto : Paleta.alfa(Paleta.texto, 0.3)
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ventana.tinta = parent.modelData } }
                }
                Rectangle { width: 1; height: 26; color: Paleta.alfa(Paleta.texto, 0.15); anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [2, 4, 8]
                    Rectangle { required property int modelData; width: 30; height: 30; radius: Math.round(15 * Estilo.radio / 18); anchors.verticalCenter: parent.verticalCenter
                        color: ventana.grosor === modelData ? Paleta.alfa(Paleta.texto, 0.16) : "transparent"
                        Rectangle { anchors.centerIn: parent; width: parent.modelData + 4; height: width; radius: width / 2; color: Paleta.texto }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ventana.grosor = parent.modelData } }
                }
                Rectangle { width: 1; height: 26; color: Paleta.alfa(Paleta.texto, 0.15); anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [["lapiz", "󰏫"], ["marcador", "󰸱"], ["flecha", "󰁜"], ["caja", "󰹞"], ["texto", "󰊄"]]
                    Boton { required property var modelData; icono: modelData[1]; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter
                        activo: ventana.herramienta === modelData[0]; onPulsado: ventana.herramienta = modelData[0] }
                }
                Rectangle { width: 1; height: 26; color: Paleta.alfa(Paleta.texto, 0.15); anchors.verticalCenter: parent.verticalCenter }
                Boton { icono: "󰕌"; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter; onPulsado: ventana.deshacer() }
                Boton { icono: "󰆴"; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter; onPulsado: ventana.borrar() }
                Boton { icono: "󰆏"; texto: "Copiar"; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter; onPulsado: ventana.copiar() }
                Boton { icono: "󰅖"; implicitHeight: 32; activo: true; anchors.verticalCenter: parent.verticalCenter; onPulsado: Paneles.cerrar() }
            }
        }
    }
}
