import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Screenshot editor: the frozen screen; drag to choose the area and draw on top.
// Tools: pen, rectangle, arrow, highlighter. Ctrl+Z undoes, Enter copies, Ctrl+S saves, Esc cancels.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property bool aqui: Paneles.abierto === "captura" && modelData.name === Captura.monitor
    visible: aqui
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-captura"
    WlrLayershell.keyboardFocus: aqui ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property rect sel: Qt.rect(0, 0, 0, 0)
    readonly property bool hayZona: sel.width > 4 && sel.height > 4
    property string herramienta: "zona"            // zona | lapiz | rect | flecha | resaltar
    property color tinta: "#ff3b30"
    property var trazos: []                         // [{t, c, p:[x,y,…]}]
    property var actual: null
    readonly property var colores: ["#ff3b30", "#ffcc00", "#34c759", "#0a84ff", "#ffffff", "#000000"]
    onAquiChanged: if (aqui) { sel = Qt.rect(0, 0, 0, 0); trazos = []; herramienta = "zona"; imagen.source = ""; imagen.source = Irokai.url(Captura.tmp); teclas.forceActiveFocus() }

    function cerrar() { Paneles.cerrar() }
    Connections { target: Captura; enabled: ventana.aqui
        function onPedirExportar(x, y, w, h, guardar) { ventana.sel = Qt.rect(x, y, w, h)
            ventana.trazos = [{ t: "rect", c: "#ff3b30", p: [x + 10, y + 10, x + w - 10, y + h - 10] }, { t: "flecha", c: "#ffcc00", p: [x + 20, y + h - 20, x + w / 2, y + h / 2] }]
            dibujo.requestPaint(); Qt.callLater(() => ventana.exportar(guardar)) } }
    function exportar(guardar) {
        if (!hayZona) return
        const esc = imagen.sourceSize.width > 0 ? imagen.sourceSize.width / width : 1
        lienzo.grabToImage(r => {
            const png = Irokai.temporal + "-captura-editada.png"
            r.saveToFile(png)
            Captura.terminar(png, sel.x * esc, sel.y * esc, sel.width * esc, sel.height * esc, guardar)
            ventana.cerrar()
        }, Qt.size(imagen.sourceSize.width, imagen.sourceSize.height))
    }

    // What gets exported: the screenshot + the drawing (without the editor's UI)
    Item {
        id: lienzo
        anchors.fill: parent
        Image { id: imagen; anchors.fill: parent; cache: false; smooth: true }
        Canvas {
            id: dibujo
            anchors.fill: parent
            onPaint: {
                const x = getContext("2d"); x.reset()
                for (const t of ventana.trazos.concat(ventana.actual ? [ventana.actual] : [])) pintar(x, t)
            }
            function pintar(x, t) {
                const p = t.p; if (p.length < 4) return
                x.strokeStyle = t.c; x.fillStyle = t.c; x.lineCap = "round"; x.lineJoin = "round"
                x.globalAlpha = t.t === "resaltar" ? 0.35 : 1
                x.lineWidth = t.t === "resaltar" ? 22 : 4
                if (t.t === "lapiz" || t.t === "resaltar") { x.beginPath(); x.moveTo(p[0], p[1]); for (let i = 2; i < p.length; i += 2) x.lineTo(p[i], p[i + 1]); x.stroke() }
                else {
                    const a = p[0], b = p[1], c = p[p.length - 2], d = p[p.length - 1]
                    if (t.t === "rect") { x.strokeRect(Math.min(a, c), Math.min(b, d), Math.abs(c - a), Math.abs(d - b)) }
                    else if (t.t === "flecha") {
                        x.beginPath(); x.moveTo(a, b); x.lineTo(c, d); x.stroke()
                        const ang = Math.atan2(d - b, c - a), l = 18
                        x.beginPath(); x.moveTo(c, d); x.lineTo(c - l * Math.cos(ang - 0.45), d - l * Math.sin(ang - 0.45))
                        x.lineTo(c - l * Math.cos(ang + 0.45), d - l * Math.sin(ang + 0.45)); x.closePath(); x.fill()
                    }
                }
                x.globalAlpha = 1
            }
        }
    }
    // Outside the area, darkened
    Item {
        id: mano
        anchors.fill: parent
        readonly property color sombra: Qt.rgba(0, 0, 0, 0.5)
        Rectangle { x: 0; y: 0; width: parent.width; height: ventana.hayZona ? ventana.sel.y : parent.height; color: mano.sombra }
        Rectangle { visible: ventana.hayZona; x: 0; y: ventana.sel.y + ventana.sel.height; width: parent.width; height: parent.height - y; color: mano.sombra }
        Rectangle { visible: ventana.hayZona; x: 0; y: ventana.sel.y; width: ventana.sel.x; height: ventana.sel.height; color: mano.sombra }
        Rectangle { visible: ventana.hayZona; x: ventana.sel.x + ventana.sel.width; y: ventana.sel.y; width: parent.width - x; height: ventana.sel.height; color: mano.sombra }
        Rectangle { visible: ventana.hayZona; x: ventana.sel.x - 1; y: ventana.sel.y - 1; width: ventana.sel.width + 2; height: ventana.sel.height + 2
            color: "transparent"; border.width: 2; border.color: Paleta.acento }
        Texto { visible: ventana.hayZona; x: ventana.sel.x; y: Math.max(4, ventana.sel.y - 22); font.pixelSize: Math.round(12 * Estilo.escala); color: "white"
            text: Math.round(ventana.sel.width) + " × " + Math.round(ventana.sel.height) }
        Texto { visible: !ventana.hayZona; anchors.centerIn: parent; color: "white"; font.pixelSize: Math.round(18 * Estilo.escala); font.weight: Font.DemiBold
            text: "Arrastra para elegir la zona · Esc para salir"; style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.6) }

        MouseArea {
            anchors.fill: parent
            cursorShape: ventana.herramienta === "zona" ? Qt.CrossCursor : Qt.PointingHandCursor
            property real x0; property real y0
            onPressed: (m) => {
                x0 = m.x; y0 = m.y
                if (ventana.herramienta === "zona") ventana.sel = Qt.rect(m.x, m.y, 0, 0)
                else ventana.actual = { t: ventana.herramienta, c: String(ventana.tinta), p: [m.x, m.y] }
            }
            onPositionChanged: (m) => {
                if (!pressed) return
                if (ventana.herramienta === "zona") ventana.sel = Qt.rect(Math.min(x0, m.x), Math.min(y0, m.y), Math.abs(m.x - x0), Math.abs(m.y - y0))
                else if (ventana.actual) {
                    const a = ventana.actual
                    if (a.t === "lapiz" || a.t === "resaltar") a.p.push(m.x, m.y); else a.p = [a.p[0], a.p[1], m.x, m.y]
                    dibujo.requestPaint()
                }
            }
            onReleased: {
                if (ventana.herramienta === "zona") { if (ventana.hayZona) ventana.herramienta = "lapiz" }
                else if (ventana.actual) { ventana.trazos = ventana.trazos.concat([ventana.actual]); ventana.actual = null; dibujo.requestPaint() }
            }
        }

        // Toolbar, below the area (or above if it doesn't fit)
        Rectangle {
            id: barraH
            visible: ventana.hayZona
            readonly property real abajo: ventana.sel.y + ventana.sel.height + 12
            x: Math.max(8, Math.min(parent.width - width - 8, ventana.sel.x + ventana.sel.width / 2 - width / 2))
            y: abajo + height < parent.height - 8 ? abajo : Math.max(8, ventana.sel.y - height - 12)
            width: filaH.implicitWidth + 16; height: 46; radius: Math.round(23 * Estilo.radio / 18)
            color: Paleta.alfa(Paleta.fondo, 0.94); border.width: 1; border.color: Paleta.brilloBorde
            Row {
                id: filaH; anchors.centerIn: parent; spacing: 4
                Repeater {
                    model: [["zona", "󰆞"], ["lapiz", "󰏫"], ["rect", "󰹞"], ["flecha", "󰁜"], ["resaltar", "󰸱"]]
                    Boton { required property var modelData; icono: modelData[1]; activo: ventana.herramienta === modelData[0]; implicitWidth: 36
                        onPulsado: ventana.herramienta = modelData[0] }
                }
                Rectangle { width: 1; height: 26; color: Paleta.velo(0.15); anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: ventana.colores
                    Rectangle { required property string modelData; width: 20; height: 20; radius: Math.round(10 * Estilo.radioPeq / 12); color: modelData; anchors.verticalCenter: parent.verticalCenter
                        border.width: Qt.colorEqual(ventana.tinta, modelData) ? 3 : 1; border.color: Qt.colorEqual(ventana.tinta, modelData) ? Paleta.acento : Paleta.velo(0.4)
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ventana.tinta = modelData } }
                }
                Rectangle { width: 1; height: 26; color: Paleta.velo(0.15); anchors.verticalCenter: parent.verticalCenter }
                Boton { icono: "󰕌"; implicitWidth: 36; onPulsado: ventana.deshacer() }
                Boton { icono: "󰆏"; texto: "Copiar"; activo: true; onPulsado: ventana.exportar(false) }
                Boton { icono: "󰉉"; texto: "Guardar"; onPulsado: ventana.exportar(true) }
                Boton { icono: "󰅖"; implicitWidth: 36; onPulsado: ventana.cerrar() }
            }
        }
    }
    function deshacer() {
        if (trazos.length) { trazos = trazos.slice(0, -1); dibujo.requestPaint() }
        else { sel = Qt.rect(0, 0, 0, 0); herramienta = "zona" }
    }

    Item {
        id: teclas; focus: true
        Keys.onPressed: (k) => {
            if (k.key === Qt.Key_Escape) ventana.cerrar()
            else if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier)) ventana.deshacer()
            else if (k.key === Qt.Key_S && (k.modifiers & Qt.ControlModifier)) ventana.exportar(true)
            else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter || (k.key === Qt.Key_C && (k.modifiers & Qt.ControlModifier))) ventana.exportar(false)
            else if (k.key === Qt.Key_A && (k.modifiers & Qt.ControlModifier)) { ventana.sel = Qt.rect(0, 0, ventana.width, ventana.height); ventana.herramienta = "lapiz" }
            else return
            k.accepted = true
        }
    }
}
