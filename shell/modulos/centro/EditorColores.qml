import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"

// Palette editor (Centre → Colours, at the top while editing). Simple: 6 colours, the related shades follow by themselves;
// «Todos los colores» shows the 18. Pick with the colour square + hue bar, suggested colours or the eyedropper; the preview
// on the left changes instantly and the whole desktop follows when you let go (one CLI call, not one per pixel dragged).
Item {
    id: raiz
    property var roles: []                 // [[key, name, group, hex], …] from `irokai paleta editar ver`
    signal aplicar(var pares)              // [key, hex, key, hex…] → irokai paleta editar poner …
    signal cuentagotas(string clave)
    signal guardar(string nombre)
    signal descartar()
    signal retocar(string como)            // sorprendeme | vivo | suave | calido | frio | claro | oscuro | contraste

    property var v: ({})                   // local values: the preview reacts at once
    // new data (opened, a one-tap adjustment, another palette): refresh the values and the picker's handles
    onRolesChanged: { const o = {}; for (const r of roles) o[r[0]] = r[3]; v = o; if (!sel) sel = "a1"; leer() }
    property string sel: "a1"
    property bool todos: false
    readonly property var sencillos: [["base", Idioma.t("Fondo")], ["sup0", Idioma.t("Tarjetas")], ["texto", Idioma.t("Texto")], ["a1", Idioma.t("Principal")], ["a2", Idioma.t("Secundario")], ["a3", Idioma.t("Terciario")]]
    readonly property var lista: todos ? roles.map(r => [r[0], r[1]]) : sencillos
    function col(k) { return v[k] || "#808080" }
    // WCAG contrast against the panel background: under 4.5 the text is hard to read, under 3 the accent buttons
    function lum(h) { const c = Qt.color(h); const f = (x) => x <= 0.03928 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4); return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b) }
    function ratio(a, b) { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05) }
    readonly property bool pocoContraste: !!v.base && (ratio(col("texto"), col("base")) < 4.5 || ratio(col("a1"), col("base")) < 3)
    readonly property bool esClaro: !!v.base && lum(col("base")) > 0.4
    function nombre(k) { const r = roles.find(x => x[0] === k); return r ? r[1] : k }

    // hsv of the selected colour (the picker edits it)
    property real hue: 0; property real sat: 0; property real val: 0
    onSelChanged: leer()
    function leer() { if (!v[sel]) return; const c = Qt.color(col(sel)); hue = Math.max(0, c.hsvHue); sat = c.hsvSaturation; val = c.hsvValue }
    function hex(c) { const h = (x) => ("0" + Math.round(x * 255).toString(16)).slice(-2); return "#" + h(c.r) + h(c.g) + h(c.b) }
    function mezcla(a, b, t) { const x = Qt.color(a), y = Qt.color(b); return hex(Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1)) }
    // set one colour; in simple mode the shades that hang on it follow
    function poner(k, h, enviar) {
        const o = Object.assign({}, v); o[k] = h
        if (!todos) {
            if (k === "base") { o.manto = hex(Qt.darker(h, 1.25)) }
            if (k === "sup0") { o.sup1 = mezcla(h, o.texto, 0.08); o.sup2 = mezcla(h, o.texto, 0.18) }
            if (k === "texto") { o.sub = mezcla(h, o.base, 0.3); o.borde = mezcla(h, o.base, 0.6) }
        }
        v = o
        if (enviar) envio.restart()
    }
    Timer { id: envio; interval: 180; onTriggered: { const p = []; for (const k in raiz.v) p.push(k, raiz.v[k]); raiz.aplicar(p) } }
    function desdeHsv(enviar) { poner(sel, hex(Qt.hsva(hue, sat, val, 1)), enviar) }

    implicitHeight: cuerpo.implicitHeight + 28
    Rectangle { anchors.fill: parent; radius: Math.round(16 * Estilo.radio / 18); color: Paleta.velo(0.04); border.width: 1; border.color: Paleta.velo(0.08) }

    ColumnLayout {
        id: cuerpo; anchors.fill: parent; anchors.margins: 14; spacing: Math.round(12 * Estilo.aire)
        RowLayout { Layout.fillWidth: true
            Texto { text: Idioma.t("Tu paleta"); font.pixelSize: Math.round(17 * Estilo.escala); font.weight: Font.DemiBold; Layout.fillWidth: true }
            Texto { text: Idioma.t("Pulsa un color y elígelo a la derecha. Se ve en todo el escritorio al soltar."); color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }

        RowLayout { Layout.fillWidth: true; spacing: 16
            // ── left: preview + colour chips ──
            ColumnLayout { Layout.preferredWidth: 330; Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire)
                // preview: a small window, a card, text and buttons in the palette's colours
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 150; radius: 12; color: raiz.col("manto"); border.width: 1; border.color: raiz.col("borde")
                    Rectangle { x: 10; y: 10; width: parent.width - 20; height: parent.height - 20; radius: 10; color: raiz.col("base")
                        Rectangle { x: 10; y: 10; width: parent.width * 0.55; height: parent.height - 20; radius: 8; color: raiz.col("sup0")
                            Column { x: 10; y: 10; spacing: 4
                                Text { text: Idioma.t("Hola"); font.pixelSize: 16; font.weight: Font.Bold; color: raiz.col("texto") }
                                Text { text: Idioma.t("Texto suave"); font.pixelSize: 11; color: raiz.col("sub") }
                                Row { spacing: 5; topPadding: 6
                                    Rectangle { width: 46; height: 18; radius: 9; color: raiz.col("a1"); Text { anchors.centerIn: parent; text: Idioma.t("Ok"); font.pixelSize: 10; color: raiz.col("manto") } }
                                    Rectangle { width: 18; height: 18; radius: 9; color: raiz.col("a2") }
                                    Rectangle { width: 18; height: 18; radius: 9; color: raiz.col("a3") } } } }
                        Column { anchors.right: parent.right; anchors.rightMargin: 10; y: 12; spacing: 6
                            Repeater { model: ["t0", "t1", "t2", "t3", "t4", "t5"]
                                Rectangle { required property string modelData; width: parent.parent.width * 0.3; height: 9; radius: 4; color: raiz.col(modelData) } } } } }
                // chips
                Flow { Layout.fillWidth: true; spacing: 6
                    Repeater { model: raiz.lista
                        Rectangle { required property var modelData
                            readonly property bool es: raiz.sel === modelData[0]
                            width: (330 - 12) / 3; height: 44; radius: 10
                            color: es ? Paleta.velo(0.14) : Paleta.velo(zc.containsMouse ? 0.09 : 0.05); border.width: es ? 2 : 1; border.color: es ? Paleta.acento : Paleta.velo(0.08)
                            Row { anchors.verticalCenter: parent.verticalCenter; x: 8; spacing: Math.round(8 * Estilo.aire)
                                Rectangle { width: 26; height: 26; radius: 13; color: raiz.col(modelData[0]); border.width: 1; border.color: Paleta.velo(0.3); anchors.verticalCenter: parent.verticalCenter }
                                Texto { text: modelData[1].replace("Terminal: ", "Term. "); width: parent.parent.width - 50; elide: Text.ElideRight; font.pixelSize: Estilo.textoPeq; anchors.verticalCenter: parent.verticalCenter } }
                            MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.sel = modelData[0] } } } }
                Boton { texto: raiz.todos ? Idioma.t("Solo los 6 básicos") : Idioma.t("Todos los colores (18)"); icono: raiz.todos ? "󰅃" : "󰅀"; onPulsado: raiz.todos = !raiz.todos }
            }

            // ── right: the picker ──
            ColumnLayout { Layout.fillWidth: true; Layout.alignment: Qt.AlignTop; spacing: Math.round(10 * Estilo.aire)
                Texto { text: raiz.nombre(raiz.sel); font.weight: Font.DemiBold }
                RowLayout { Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                    // saturation (→) / brightness (↑) square
                    Item { id: cuadro; objectName: "cuadro"; Layout.fillWidth: true; Layout.preferredHeight: 170
                        Rectangle { anchors.fill: parent; radius: 10; color: Qt.hsva(raiz.hue, 1, 1, 1) }
                        Rectangle { anchors.fill: parent; radius: 10; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "white" } GradientStop { position: 1; color: "#00ffffff" } } }
                        Rectangle { anchors.fill: parent; radius: 10; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "black" } } }
                        Rectangle { width: 18; height: 18; radius: 9; color: raiz.col(raiz.sel); border.width: 3; border.color: "white"
                            x: raiz.sat * cuadro.width - 9; y: (1 - raiz.val) * cuadro.height - 9 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.CrossCursor
                            function en(m, fin) { raiz.sat = Math.max(0, Math.min(1, m.x / width)); raiz.val = Math.max(0, Math.min(1, 1 - m.y / height)); raiz.desdeHsv(fin) }
                            onPressed: (m) => en(m, false); onPositionChanged: (m) => { if (pressed) en(m, false) }; onReleased: (m) => en(m, true) } }
                    // hue bar
                    Item { id: barra; objectName: "barraTono"; Layout.preferredWidth: 22; Layout.preferredHeight: 170
                        Rectangle { anchors.fill: parent; radius: 11
                            gradient: Gradient { GradientStop { position: 0; color: "#ff0000" } GradientStop { position: 0.17; color: "#ffff00" } GradientStop { position: 0.33; color: "#00ff00" }
                                GradientStop { position: 0.5; color: "#00ffff" } GradientStop { position: 0.67; color: "#0000ff" } GradientStop { position: 0.83; color: "#ff00ff" } GradientStop { position: 1; color: "#ff0000" } } }
                        Rectangle { width: 26; height: 8; radius: 4; x: -2; y: raiz.hue * barra.height - 4; color: "transparent"; border.width: 3; border.color: "white" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.SizeVerCursor
                            function en(m, fin) { raiz.hue = Math.max(0, Math.min(0.999, m.y / height)); if (raiz.sat < 0.05) raiz.sat = 0.6; if (raiz.val < 0.05) raiz.val = 0.8; raiz.desdeHsv(fin) }
                            onPressed: (m) => en(m, false); onPositionChanged: (m) => { if (pressed) en(m, false) }; onReleased: (m) => en(m, true) } }
                }
                // suggested: nice ready-made colours, one tap
                Texto { text: Idioma.t("Colores sugeridos"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                Flow { Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: ["#ff5c7a", "#ff8fb8", "#ff9e64", "#ffd166", "#a6e3a1", "#7fcf8a", "#4fc3f7", "#7aa2f7", "#b69cff", "#cba6f7", "#e6e6e6", "#9e9e9e",
                                "#0d0e12", "#14161c", "#1e1e2e", "#282a36", "#2e3440", "#1d1418", "#141a16", "#fafafa", "#f1ece4", "#ffffff", "#c8ffd2", "#00f0ff"]
                        Rectangle { required property string modelData; width: 26; height: 26; radius: 8; color: modelData; border.width: 1; border.color: Paleta.velo(0.25)
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { raiz.poner(raiz.sel, modelData, true); raiz.leer() } } } } }
                RowLayout { spacing: Math.round(8 * Estilo.aire)
                    Rectangle { width: 30; height: 30; radius: 8; color: raiz.col(raiz.sel); border.width: 1; border.color: Paleta.velo(0.3) }
                    Item { implicitWidth: 100; implicitHeight: 30
                        Rectangle { anchors.fill: parent; radius: 8; color: Paleta.velo(0.07) }
                        TextInput { id: campoHex; anchors.fill: parent; anchors.leftMargin: 10; verticalAlignment: Text.AlignVCenter; font.family: Estilo.fuenteMono; font.pixelSize: Estilo.textoPeq + 1
                            color: Paleta.texto; text: raiz.col(raiz.sel); maximumLength: 7
                            onAccepted: { const h = "#" + text.trim().replace(/^#/, ""); if (/^#[0-9a-fA-F]{6}$/.test(h)) { raiz.poner(raiz.sel, h.toLowerCase(), true); raiz.leer() } focus = false } } }
                    Boton { icono: "󰈊"; texto: Idioma.t("Coger de la pantalla"); onPulsado: raiz.cuentagotas(raiz.sel) }
                }
            }
        }

        // one-tap helpers: a random nice palette, light/dark and quick adjustments over every colour
        Flow { Layout.fillWidth: true; spacing: 6
            Boton { texto: Idioma.t("Sorpréndeme"); icono: "󰒝"; activo: true; colorActivo: Paleta.secundario; onPulsado: raiz.retocar("sorprendeme") }
            Boton { texto: raiz.esClaro ? Idioma.t("Pasar a oscuro") : Idioma.t("Pasar a claro"); icono: raiz.esClaro ? "󰖔" : "󰖙"; onPulsado: raiz.retocar(raiz.esClaro ? "oscuro" : "claro") }
            Boton { texto: Idioma.t("Más vivo"); icono: "󰌁"; onPulsado: raiz.retocar("vivo") }
            Boton { texto: Idioma.t("Más suave"); icono: "󰃝"; onPulsado: raiz.retocar("suave") }
            Boton { texto: Idioma.t("Más cálido"); icono: "󰖨"; onPulsado: raiz.retocar("calido") }
            Boton { texto: Idioma.t("Más frío"); icono: "󰜗"; onPulsado: raiz.retocar("frio") }
        }
        // readability warning, with the fix one tap away
        Rectangle { Layout.fillWidth: true; visible: raiz.pocoContraste; implicitHeight: 40; radius: 10; color: Qt.rgba(1, 0.6, 0.2, 0.14); border.width: 1; border.color: Qt.rgba(1, 0.6, 0.2, 0.4)
            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 6
                Texto { text: Idioma.t("󰀦  El texto o el color principal se leen mal sobre este fondo"); Layout.fillWidth: true; font.pixelSize: Estilo.textoPeq }
                Boton { texto: Idioma.t("Arreglar"); icono: "󰁨"; onPulsado: raiz.retocar("contraste") } } }

        // save / discard
        RowLayout { Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Item { implicitWidth: 220; implicitHeight: 34
                Rectangle { anchors.fill: parent; radius: 10; color: Paleta.velo(0.07); border.width: 1; border.color: nombreIn.activeFocus ? Paleta.acento : Paleta.velo(0.08) }
                TextInput { id: nombreIn; anchors.fill: parent; anchors.leftMargin: 10; verticalAlignment: Text.AlignVCenter; color: Paleta.texto; font.pixelSize: Estilo.textoPeq + 1; clip: true
                    onAccepted: guardarB.pulsado()
                    Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: Idioma.t("Nombre de tu paleta"); color: Paleta.suave; font.pixelSize: parent.font.pixelSize } } }
            Boton { id: guardarB; texto: Idioma.t("Guardar"); icono: "󰆓"; activo: true
                onPulsado: { const n = nombreIn.text.trim().replace(/\s+/g, "-").replace(/[^A-Za-z0-9_-]/g, ""); raiz.guardar(n || ("mi-paleta-" + Date.now().toString(36).slice(-4))) } }
            Item { Layout.fillWidth: true }
            Boton { texto: Idioma.t("Descartar"); icono: "󰜺"; onPulsado: raiz.descartar() }
        }
    }
}
