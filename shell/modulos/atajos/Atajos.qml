import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Shortcut cheat sheet (Super+H): every key by category, with search. Reads Hyprland's actual binds.
Panel {
    id: panel
    nombre: "atajos"
    desde: "centro"; oscurecer: 0.4
    ancho: Math.min(1200, screen.width - 120); alto: Math.min(800, screen.height - 140)
    property var todos: []
    property string q: ""
    onAbriendo: { campo.text = ""; campo.forceActiveFocus(); lector.running = true }
    Process {
        id: lector
        // (without your config, e.g. right after installing or in tests: Irokai's defaults, never an empty panel)
        command: ["sh", "-c", 'H="$HOME/.config/hypr/config"; I="$H/irokai-atajos.lua"; [ -f "$I" ] || I="$1/../config/hypr/irokai-atajos.lua"; exec python3 "$1/atajos.py" --json "$H/binds.lua" "$I" "$H/irokai-atajos-usuario.lua"', "sh", Irokai.share]
        stdout: StdioCollector { onStreamFinished: { let t = []; try { t = JSON.parse(text) } catch (e) {} panel.todos = t.map(x => Object.assign({}, x, { k: Idioma.ingles ? x.k.split(" + ").map(Idioma.t).join(" + ") : x.k, d: Idioma.t(x.d), c: Idioma.t(x.c) })).concat(panel.lanzador) } }
    }
    // what you type in the launcher (not Hyprland keys, but it's where people look for "how do I calculate…")
    readonly property var lanzador: [["=", Idioma.t("Calcular: 2+2, 15% de 80, 5 km a mi, 3 horas a minutos")], [">", Idioma.t("Acciones de Irokai (fondo, modo juego, captura…)")],
        [":", Idioma.t("Portapapeles")], ["/", Idioma.t("Buscar archivos")], ["?", Idioma.t("Buscar en internet")], [".", Idioma.t("Emojis")], ["#", Idioma.t("Fondos")], ["!", Idioma.t("Ejecutar una orden")],
        ["t 10 min", Idioma.t("Temporizador (también «alarma 7:30»)")]].map(x => ({ k: x[0], d: x[1], c: Idioma.t("En el lanzador") }))
    readonly property var filtrados: { const p = Apps.plano(q); return p ? todos.filter(a => Apps.plano(a.k + " " + a.d + " " + a.c).indexOf(p) >= 0) : todos }
    readonly property var categorias: { const c = []; for (const a of filtrados) if (c.indexOf(a.c) < 0) c.push(a.c); return c }

    // As many columns as there are categories to show (a search that leaves one gets the whole width, not a third with its
    // texts cut), each category going to the shortest one so far
    readonly property int nColumnas: Math.max(1, Math.min(categorias.length, ancho < 900 ? 2 : 3))
    readonly property var columnas: {
        const r = [], alto = []; for (let i = 0; i < nColumnas; i++) { r.push([]); alto.push(0) }
        for (const c of categorias) { const i = alto.indexOf(Math.min(...alto)); r[i].push(c); alto[i] += 2 + filtrados.filter(a => a.c === c).length }
        return r }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 20; spacing: Math.round(14 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Icono { text: "󰌌"; tam: 26; color: Paleta.neon }
            Texto { text: Idioma.t("Atajos de teclado"); font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: Math.round(320 * Math.max(1, Estilo.escala)); height: Math.round(36 * Math.max(1, Estilo.escala)); color: "transparent"
                Chaflan { anchors.fill: parent; corte: 9; soportes: false; relleno: Paleta.alfa(Paleta.negro3, 0.9); borde: campo.activeFocus ? Paleta.neon : Paleta.alfa(Paleta.neon, 0.3) }
                TextInput { id: campo; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; verticalAlignment: TextInput.AlignVCenter
                    color: Paleta.texto; clip: true; font.family: Estilo.fuente; font.pixelSize: Estilo.texto; onTextChanged: { panel.q = text; lista.contentY = 0 }
                    Keys.onEscapePressed: { if (text) text = ""; else Paneles.cerrar() }
                    Keys.onDownPressed: lista.mover(90); Keys.onUpPressed: lista.mover(-90)
                    Keys.onPressed: e => { if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) { lista.mover((e.key === Qt.Key_PageDown ? 0.9 : -0.9) * lista.height); e.accepted = true } }
                    Texto { visible: !parent.text; text: Idioma.t("Buscar (p. ej. «captura» o «Super + N»)"); color: Paleta.suave; width: parent.width; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter } }
            }
            Boton { icono: "󰅖"; implicitWidth: 36; onPulsado: Paneles.cerrar() }
        }
        Flickable {
            id: lista
            function mover(d) { contentY = Math.max(0, Math.min(Math.max(0, contentHeight - height), contentY + d)) }
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            contentHeight: flujo.implicitHeight; boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
                visible: panel.todos.length > 0 && !panel.filtrados.length; anchors.horizontalCenter: parent.horizontalCenter; y: lista.height * 0.36; spacing: Math.round(8 * Estilo.aire)
                Icono { text: "󰌌"; tam: 40; color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
                Texto { text: Idioma.t("Ningún atajo con «" + panel.q + "»"); color: Paleta.suave; anchors.horizontalCenter: parent.horizontalCenter }
            }
            Row {
                id: flujo; width: parent.width - 12; spacing: 24
                Repeater {
                    model: panel.columnas
                    Column {
                        id: columna
                        required property var modelData
                        width: (flujo.width - flujo.spacing * (panel.nColumnas - 1)) / panel.nColumnas; spacing: 16
                        Repeater {
                            model: columna.modelData
                            Column {
                                id: categoria
                                required property string modelData
                                width: columna.width; spacing: 5
                                Texto { text: categoria.modelData; font.bold: true; color: Paleta.neon; bottomPadding: 4 }
                                Repeater {
                                    model: panel.filtrados.filter(a => a.c === categoria.modelData)
                                    Item {
                                        id: fila
                                        required property var modelData
                                        width: categoria.width; height: Math.max(teclas.height, dice.implicitHeight)
                                        Row {
                                            id: teclas; spacing: 3
                                            Repeater {
                                                model: fila.modelData.k.split(" + ")
                                                Rectangle {
                                                    required property string modelData
                                                    width: Math.max(24, t.implicitWidth + 12); height: 24; radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                                                    border.width: 1; border.color: Paleta.borde
                                                    Texto { id: t; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: Estilo.textoPeq }
                                                }
                                            }
                                        }
                                        Texto { id: dice; x: teclas.width + 10; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter
                                            text: fila.modelData.d; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
