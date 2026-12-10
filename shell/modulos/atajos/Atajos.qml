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
        stdout: StdioCollector { onStreamFinished: { let t = []; try { t = JSON.parse(text) } catch (e) {} panel.todos = t.concat(panel.lanzador) } }
    }
    // what you type in the launcher (not Hyprland keys, but it's where people look for "how do I calculate…")
    readonly property var lanzador: [["=", "Calcular: 2+2, 15% de 80, 5 km a mi, 3 horas a minutos"], [">", "Acciones de Irokai (fondo, modo juego, captura…)"],
        [":", "Portapapeles"], ["/", "Buscar archivos"], ["?", "Buscar en internet"], [".", "Emojis"], ["#", "Fondos"], ["!", "Ejecutar una orden"],
        ["t 10 min", "Temporizador (también «alarma 7:30»)"]].map(x => ({ k: x[0], d: x[1], c: "En el lanzador" }))
    readonly property var filtrados: { const p = Apps.plano(q); return p ? todos.filter(a => Apps.plano(a.k + " " + a.d + " " + a.c).indexOf(p) >= 0) : todos }
    readonly property var categorias: { const c = []; for (const a of filtrados) if (c.indexOf(a.c) < 0) c.push(a.c); return c }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 20; spacing: Math.round(14 * Estilo.aire)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Icono { text: "󰌌"; tam: 26; color: Paleta.neon }
            Texto { text: "Atajos de teclado"; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 320; height: 36; color: "transparent"
                Chaflan { anchors.fill: parent; corte: 9; soportes: false; relleno: Paleta.alfa(Paleta.negro3, 0.9); borde: campo.activeFocus ? Paleta.neon : Paleta.alfa(Paleta.neon, 0.3) }
                TextInput { id: campo; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; verticalAlignment: TextInput.AlignVCenter
                    color: Paleta.texto; font.family: Estilo.fuente; onTextChanged: panel.q = text; Keys.onEscapePressed: Paneles.cerrar()
                    Texto { visible: !parent.text; text: "Buscar (p. ej. «captura» o «Super + N»)"; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
            }
            Boton { icono: "󰏫"; texto: "Cambiar teclas"; onPulsado: Paneles.abrir("centro", "atajos") }
        }
        Flickable {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            contentHeight: flujo.implicitHeight
            ScrollBar.vertical: ScrollBar {}
            Flow {
                id: flujo; width: parent.width; spacing: 16
                Repeater {
                    model: panel.categorias
                    ColumnLayout {
                        required property string modelData
                        width: (flujo.width - 32) / 3; spacing: 4
                        Texto { text: modelData; font.bold: true; color: Paleta.neon; Layout.bottomMargin: 4 }
                        Repeater {
                            model: panel.filtrados.filter(a => a.c === modelData)
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                                Row {
                                    spacing: 3
                                    Repeater {
                                        model: modelData.k.split(" + ")
                                        Rectangle {
                                            required property string modelData
                                            width: Math.max(24, t.implicitWidth + 12); height: 24; radius: Math.round(6 * Estilo.radioPeq / 12); color: Paleta.capaAlta
                                            border.width: 1; border.color: Paleta.borde
                                            Texto { id: t; anchors.centerIn: parent; text: modelData; font.pixelSize: Estilo.textoPeq }
                                        }
                                    }
                                }
                                Texto { text: modelData.d; Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                            }
                        }
                    }
                }
            }
        }
    }
}
