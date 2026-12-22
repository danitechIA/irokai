import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../compositor"
import "../../nucleo"
import "../../componentes"
import "../../componentes/Trazos.js" as T
import "../../servicios"

// Screenshot editor: the frozen screen. Drag to choose the area, or click a window to take it whole; the edges and the
// inside of the area move it afterwards. Tools and their keys, in componentes/Dibujo.qml.
// Enter copies, Ctrl+S saves, Ctrl+T copies the text in the area, Ctrl+A takes the whole screen, Esc cancels.
// Arrows move the area one pixel (Shift: 10) and with Ctrl resize it; U brings back the last area you used on this display.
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
    property var ventanas: []                      // what was open when the screen froze, for picking one with a click
    property var candidata: null                   // the window under the pointer while there's no area yet
    readonly property bool enZona: dibujo.herramienta === "zona"
    onAquiChanged: if (aqui) {
        sel = Qt.rect(0, 0, 0, 0); dibujo.vaciar(); dibujo.herramienta = "zona"; candidata = null; ventanas = abiertas()
        imagen.source = ""; imagen.source = Irokai.url(Captura.tmp); teclas.forceActiveFocus() }

    function abiertas() {
        const m = Escena.monitors.values.find(x => x.name === modelData.name), o = m && m.lastIpcObject || {}
        return Escena.toplevels.values.filter(v => v.lastIpcObject && v.lastIpcObject.at && v.lastIpcObject.size && v.workspace && m && v.workspace === m.activeWorkspace)
            .map((v, i) => { const d = v.lastIpcObject; return { x: d.at[0] - (o.x || 0), y: d.at[1] - (o.y || 0), width: d.size[0], height: d.size[1],
                flota: !!d.floating, orden: d.focusHistoryID !== undefined ? d.focusHistoryID : i } })
    }
    function cerrar() { Paneles.cerrar() }
    function ponerZona(z) { sel = Qt.rect(z.x, z.y, z.width, z.height) }
    Connections { target: Captura; enabled: ventana.aqui
        function onPedirExportar(x, y, w, h, guardar) { ventana.sel = Qt.rect(x, y, w, h)
            dibujo.trazos = [{ h: "rect", g: 4, c: "#ff3b30", p: [x + 10, y + 10, x + w - 10, y + h - 10] }, { h: "flecha", g: 4, c: "#ffcc00", p: [x + 20, y + h - 20, x + w / 2, y + h / 2] }]
            Qt.callLater(() => ventana.exportar(guardar ? "guardar" : "copiar")) } }
    // modo: copiar | guardar | texto
    function exportar(modo) {
        if (!hayZona || Captura.ocupado) return
        dibujo.fijarTexto()
        Captura.recordar(modelData.name, sel)
        const esc = imagen.sourceSize.width > 0 ? imagen.sourceSize.width / width : 1, z = sel
        lienzo.grabToImage(r => {
            const png = Irokai.temporal + "-captura-editada.png"
            r.saveToFile(png)
            Captura.terminar(png, z.x * esc, z.y * esc, z.width * esc, z.height * esc, modo)
            ventana.cerrar()
        }, Qt.size(imagen.sourceSize.width, imagen.sourceSize.height))
    }
    // one real pixel, also with a scaled display
    function empujar(dx, dy, k) {
        const paso = (k & Qt.ShiftModifier ? 10 : 1) * (imagen.sourceSize.width > 0 ? width / imagen.sourceSize.width : 1)
        if (hayZona) ponerZona(T.arrastrar(sel, k & Qt.ControlModifier ? "se" : "dentro", dx * paso, dy * paso, width, height))
    }
    // (cut to the screen: its resolution may have changed since)
    readonly property var ultima: { const z = Captura.zonas[modelData.name]; return z && z.x + z.width <= width && z.y + z.height <= height ? z : null }
    function repetir() { if (!ultima) return; ponerZona(ultima); candidata = null; if (enZona) dibujo.herramienta = "lapiz" }
    function deshacer() { if (!dibujo.deshacer()) { sel = Qt.rect(0, 0, 0, 0); dibujo.herramienta = "zona" } }

    // What gets exported: the screenshot + the drawing (without the editor's UI)
    Item {
        id: lienzo
        anchors.fill: parent
        Image { id: imagen; anchors.fill: parent; cache: false; smooth: true }
        Dibujo { id: dibujo; anchors.fill: parent; fuente: imagen; onDevolverTeclado: teclas.forceActiveFocus() }
    }
    // Outside the area, darkened
    Item {
        id: mano
        anchors.fill: parent
        readonly property color sombra: Qt.rgba(0, 0, 0, 0.5)
        // the bright part: the area or, before there is one, the window you'd take with a click
        readonly property var clara: ventana.hayZona ? ventana.sel : ventana.candidata
        Rectangle { width: parent.width; height: mano.clara ? mano.clara.y : parent.height; color: mano.sombra }
        Rectangle { visible: !!mano.clara; y: mano.clara ? mano.clara.y + mano.clara.height : 0; width: parent.width; height: parent.height - y; color: mano.sombra }
        Rectangle { visible: !!mano.clara; y: mano.clara ? mano.clara.y : 0; width: mano.clara ? mano.clara.x : 0; height: mano.clara ? mano.clara.height : 0; color: mano.sombra }
        Rectangle { visible: !!mano.clara; x: mano.clara ? mano.clara.x + mano.clara.width : 0; y: mano.clara ? mano.clara.y : 0; width: parent.width - x; height: mano.clara ? mano.clara.height : 0; color: mano.sombra }
        Rectangle { visible: !!mano.clara; x: mano.clara ? mano.clara.x - 1 : 0; y: mano.clara ? mano.clara.y - 1 : 0; width: mano.clara ? mano.clara.width + 2 : 0; height: mano.clara ? mano.clara.height + 2 : 0
            color: "transparent"; border.width: 2; border.color: ventana.hayZona ? Paleta.acento : Paleta.alfa(Paleta.acento, 0.7) }
        Repeater {
            model: ventana.hayZona ? [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]] : []
            Rectangle { required property var modelData; width: 10; height: 10; radius: 5; color: Paleta.acento; border.width: 2; border.color: "white"
                x: ventana.sel.x + ventana.sel.width * modelData[0] - 5; y: ventana.sel.y + ventana.sel.height * modelData[1] - 5 }
        }
        Rectangle {
            visible: ventana.hayZona; x: Math.min(parent.width - width - 4, ventana.sel.x); y: ventana.sel.y > 32 ? ventana.sel.y - 30 : ventana.sel.y + 8
            width: medida.implicitWidth + 16; height: 22; radius: Math.min(11, Estilo.radioPeq); color: Qt.rgba(0, 0, 0, 0.65)
            readonly property real esc: imagen.sourceSize.width > 0 ? imagen.sourceSize.width / Math.max(1, ventana.width) : 1      // (real pixels: what the file will measure)
            Texto { id: medida; anchors.centerIn: parent; font.pixelSize: Math.round(12 * Estilo.escala); color: "white"
                text: Math.round(ventana.sel.width * parent.esc) + " × " + Math.round(ventana.sel.height * parent.esc) }
        }
        Rectangle {
            visible: !ventana.hayZona && !raton.pressed; anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(parent.height * 0.08)
            width: ayuda.implicitWidth + 36; height: ayuda.implicitHeight + 20; radius: Math.min(height / 2, Estilo.radio); color: Qt.rgba(0, 0, 0, 0.65)
            Texto { id: ayuda; anchors.centerIn: parent; color: "white"; font.pixelSize: Math.round(15 * Estilo.escala); font.weight: Font.Medium
                readonly property string base: ventana.ventanas.length ? Idioma.t("Arrastra para elegir la zona o pulsa una ventana · Esc para salir") : Idioma.t("Arrastra para elegir la zona o pulsa para cogerla entera · Esc para salir")
                text: ventana.ultima ? base + " · " + Idioma.t("U: la última zona") : base }
        }

        ZonaRueda {
            id: raton
            anchors.fill: parent; hoverEnabled: true
            property real x0; property real y0
            property string parte: ""              // what's being dragged: "nueva", an edge ("n", "se"…), "dentro" or "" (drawing)
            property rect antes
            property string sobre: ""
            cursorShape: { const p = pressed ? parte : sobre
                return p === "dentro" ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : p === "n" || p === "s" ? Qt.SizeVerCursor : p === "e" || p === "o" ? Qt.SizeHorCursor
                    : p === "no" || p === "se" ? Qt.SizeFDiagCursor : p === "ne" || p === "so" ? Qt.SizeBDiagCursor : dibujo.herramienta === "texto" ? Qt.IBeamCursor : Qt.CrossCursor }
            // the edges always work; the inside moves the area only with the area tool (with the others you draw there)
            function agarre(x, y) { const a = T.asa(ventana.sel, x, y, 7); return a === "dentro" && !ventana.enZona ? "" : a }
            onPressed: (m) => {
                x0 = m.x; y0 = m.y; antes = ventana.sel
                if (dibujo.escribiendo) { dibujo.fijarTexto(); parte = "nada"; return }
                parte = agarre(m.x, m.y) || (ventana.enZona ? "nueva" : "")
                if (!parte) dibujo.pulsar(m.x, m.y)
            }
            onPositionChanged: (m) => {
                if (!pressed) { sobre = agarre(m.x, m.y); if (!ventana.hayZona) ventana.candidata = T.ventanaEn(ventana.ventanas, m.x, m.y, width, height); return }
                if (parte === "nada") return
                if (!parte) dibujo.mover(m.x, m.y, m.modifiers & Qt.ShiftModifier)
                else if (parte !== "nueva") ventana.ponerZona(T.arrastrar(antes, parte, m.x - x0, m.y - y0, width, height))
                else if (Math.abs(m.x - x0) > 4 || Math.abs(m.y - y0) > 4) {
                    ventana.candidata = null
                    const x = Math.max(0, Math.min(width, m.x)), y = Math.max(0, Math.min(height, m.y))
                    ventana.sel = Qt.rect(Math.min(x0, x), Math.min(y0, y), Math.abs(x - x0), Math.abs(y - y0)) }
            }
            onReleased: (m) => {
                if (parte === "nueva") {
                    // a click without dragging: that window, or the whole screen when there isn't one
                    if (Math.abs(m.x - x0) <= 4 && Math.abs(m.y - y0) <= 4 && antes.width <= 4) ventana.ponerZona(T.ventanaEn(ventana.ventanas, m.x, m.y, width, height) || Qt.rect(0, 0, width, height))
                    if (ventana.hayZona && antes.width <= 4) dibujo.herramienta = "lapiz"
                } else if (!parte) dibujo.soltar()
                parte = ""
            }
            onPaso: (s) => dibujo.cambiarGrosor(s)
        }

        // Toolbar, below the area (above if it doesn't fit; inside if neither does)
        HerramientasDibujo {
            id: barraH
            visible: ventana.hayZona && !(raton.pressed && raton.parte !== "")
            dibujo: ventana.elDibujo; conZona: true; transformOrigin: Item.TopLeft
            readonly property real abajo: ventana.sel.y + ventana.sel.height + 14
            readonly property bool cabeAbajo: abajo + height < parent.height - 8
            readonly property bool cabeArriba: ventana.sel.y - height - 44 > 8
            x: Math.max(8, Math.min(parent.width - width - 8, ventana.sel.x + ventana.sel.width / 2 - width / 2))
            y: cabeAbajo ? abajo : cabeArriba ? ventana.sel.y - height - 44 : parent.height - height - 24
            pistaAbajo: cabeAbajo && abajo + height + 36 < parent.height
            Boton { icono: "󰊄"; texto: Idioma.t("Copiar texto"); onEncimaChanged: barraH.senalar(encima, Idioma.t("Copia lo que pone en la zona") + " · Ctrl+T"); onPulsado: ventana.exportar("texto") }
            Boton { icono: "󰉉"; texto: Idioma.t("Guardar"); onEncimaChanged: barraH.senalar(encima, Idioma.t("Guardar") + " · Ctrl+S"); onPulsado: ventana.exportar("guardar") }
            Boton { icono: "󰆏"; texto: Idioma.t("Copiar"); activo: true; onEncimaChanged: barraH.senalar(encima, Idioma.t("Copiar") + " · Intro"); onPulsado: ventana.exportar("copiar") }
            Boton { icono: "󰅖"; implicitWidth: 36; onEncimaChanged: barraH.senalar(encima, Idioma.t("Salir") + " · Esc"); onPulsado: ventana.cerrar() }
        }
    }
    readonly property Dibujo elDibujo: dibujo

    Item {
        id: teclas; focus: true
        Keys.onPressed: (k) => {
            const ctrl = k.modifiers & Qt.ControlModifier
            if (k.key === Qt.Key_Escape) ventana.cerrar()
            else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter || (k.key === Qt.Key_C && ctrl)) ventana.exportar("copiar")
            else if (k.key === Qt.Key_S && ctrl) ventana.exportar("guardar")
            else if (k.key === Qt.Key_T && ctrl) ventana.exportar("texto")
            else if (k.key === Qt.Key_A && ctrl) { ventana.sel = Qt.rect(0, 0, ventana.width, ventana.height); if (ventana.enZona) dibujo.herramienta = "lapiz" }
            else if (k.key === Qt.Key_Left) ventana.empujar(-1, 0, k.modifiers)
            else if (k.key === Qt.Key_Right) ventana.empujar(1, 0, k.modifiers)
            else if (k.key === Qt.Key_Up) ventana.empujar(0, -1, k.modifiers)
            else if (k.key === Qt.Key_Down) ventana.empujar(0, 1, k.modifiers)
            else if (k.key === Qt.Key_U && !ctrl) ventana.repetir()
            else if (k.key === Qt.Key_V && !ctrl) dibujo.herramienta = "zona"
            else if (dibujo.tecla(k)) {}
            else if (k.key === Qt.Key_Z && ctrl) ventana.deshacer()
            else return
            k.accepted = true
        }
    }
}
