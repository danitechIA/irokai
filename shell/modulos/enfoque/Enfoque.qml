import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S
import "../lanzador/Tempo.js" as Tempo

// Focus (Super+Shift+O): on the left the round (work and break) with its ring; on the right your tasks, timers and alarms
// ("10 min pasta", "19:30") and a stopwatch. Space starts and pauses, R starts over, S skips to the break or back.
Panel {
    id: panel
    nombre: "enfoque"
    desde: "centro"
    ancho: Math.round(780 * Estilo.escala); alto: Math.round(520 * Estilo.escala)
    readonly property var e: S.Enfoque.e
    readonly property color tono: e.descanso ? Paleta.terciario : Paleta.acento
    readonly property int minT: S.Enfoque.trabajo / 60
    readonly property int minP: S.Enfoque.pausa / 60
    readonly property var ritmos: { const r = ["25/5", "50/10", "90/15"], m = minT + "/" + minP; return r.indexOf(m) < 0 ? r.concat([m]) : r }
    function rato(min) { return min < 60 ? min + " min" : Math.floor(min / 60) + " h" + (min % 60 ? " " + min % 60 + " min" : "") }
    onAbriendo: teclas.forceActiveFocus()

    component Caja: Rectangle { radius: Math.round(Estilo.radio * 0.9); color: Paleta.velo(0.045); border.width: 1; border.color: Paleta.velo(0.06) }

    Tarjeta { anchors.fill: parent }
    Item { id: teclas; focus: true
        Keys.onPressed: (k) => {
            if (k.key === Qt.Key_Space) S.Enfoque.alternar()
            else if (k.key === Qt.Key_R) S.Enfoque.reiniciar()
            else if (k.key === Qt.Key_S) S.Enfoque.saltar()
            else if (k.key === Qt.Key_T) tareas.escribir()
            else return
            k.accepted = true
        } }

    RowLayout {
        anchors.fill: parent; anchors.margins: 18; spacing: 16

        // ── the round
        ColumnLayout {
            Layout.preferredWidth: Math.round(300 * Estilo.escala); Layout.maximumWidth: Layout.preferredWidth; Layout.fillHeight: true; spacing: Math.round(12 * Estilo.aire)
            Item { Layout.fillHeight: true }
            Medidor {
                Layout.alignment: Qt.AlignHCenter
                tam: Math.round(236 * Estilo.escala); grosor: 12; barrido: 360; inicio: -90; tono: panel.tono
                valor: panel.e.quedan / Math.max(1, panel.e.descanso ? S.Enfoque.pausa : S.Enfoque.trabajo)
                cifra: Tempo.queda(panel.e.quedan * 1000)
                sub: panel.e.descanso ? Idioma.t("Descanso") : Idioma.t("Concentración")
            }
            RowLayout { Layout.alignment: Qt.AlignHCenter; spacing: Math.round(8 * Estilo.aire)
                Boton { icono: "󰑐"; implicitWidth: 40; implicitHeight: 40; onPulsado: S.Enfoque.reiniciar() }
                Boton { icono: panel.e.corriendo ? "󰏤" : "󰐊"; texto: panel.e.corriendo ? Idioma.t("Pausa") : Idioma.t("Empezar"); activo: true; colorActivo: panel.tono
                    implicitWidth: Math.round(128 * Estilo.escala); implicitHeight: 40; onPulsado: S.Enfoque.alternar() }
                Boton { icono: "󰒭"; implicitWidth: 40; implicitHeight: 40; onPulsado: S.Enfoque.saltar() }
            }
            Opciones { Layout.alignment: Qt.AlignHCenter; opciones: panel.ritmos; valores: panel.ritmos; actual: panel.minT + "/" + panel.minP; tinte: Paleta.acento
                onElegido: (v) => { const p = v.split("/"); S.Enfoque.duraciones(+p[0], +p[1]) } }
            Item { Layout.fillHeight: true }
            RowLayout { Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Icono { text: "󰂛"; tam: 16; color: Paleta.suave }
                Texto { text: Idioma.t("Sin avisos mientras me concentro"); Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Estilo.textoPeq + 1 }
                Interruptor { marcado: Ajustes.a.enfoqueSilencio; onCambiado: (v) => Ajustes.a.enfoqueSilencio = v } }
            RowLayout { Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Icono { text: "󰄲"; tam: 16; color: Paleta.suave }
                Texto { Layout.fillWidth: true; font.pixelSize: Estilo.textoPeq + 1; color: Paleta.suave; elide: Text.ElideRight
                    text: { const h = S.Pomodoros.hoy; return !h.rondas ? Idioma.t("Hoy todavía ninguna ronda") : Idioma.t("Hoy") + ": " + h.rondas + " " + (h.rondas === 1 ? Idioma.t("ronda") : Idioma.t("rondas")) + " · " + panel.rato(h.minutos) } } }
        }

        // ── tasks, timers, stopwatch
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: Math.round(12 * Estilo.aire)
            Caja { Layout.fillWidth: true; Layout.fillHeight: true
                ListaTareas { id: tareas; anchors.fill: parent; uid: panel.pedido || panel.visible ? S.Enfoque.uidTareas : "" } }
            Caja {
                Layout.fillWidth: true; implicitHeight: tempo.implicitHeight + 24
                ColumnLayout {
                    id: tempo
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 } spacing: 6
                    RowLayout { Layout.fillWidth: true; spacing: 6
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 34; radius: Estilo.radioPeq; color: Paleta.velo(0.07); border.width: 1
                            border.color: falla.running ? Paleta.error : campo.activeFocus ? Paleta.acento : Paleta.velo(0.08)
                            TextInput { id: campo; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 80
                                color: Paleta.texto; selectionColor: Paleta.acento; font.family: Estilo.fuente; font.pixelSize: Estilo.texto
                                // "10 min pasta", "19:30", or just as in the launcher ("alarma 7:30")
                                onAccepted: { const t = Tempo.leer(text) || Tempo.leer("temporizador " + text); if (t) { S.Temporizadores.anadir(t.ms, t.nombre, t.etiqueta); text = "" } else falla.restart() }
                                Timer { id: falla; interval: 900 }
                                Texto { anchors.verticalCenter: parent.verticalCenter; visible: !campo.text; width: parent.width; elide: Text.ElideRight; color: Paleta.suave; text: Idioma.t("10 min pasta · 19:30") } }
                        }
                        Repeater { model: [5, 10, 30]
                            Boton { required property int modelData; texto: modelData + "′"; implicitWidth: 44; onPulsado: { const t = Tempo.leer("t " + modelData + " min"); S.Temporizadores.anadir(t.ms, "", t.etiqueta) } } }
                    }
                    Repeater { model: S.Temporizadores.lista.slice(0, 3)
                        RowLayout { id: tt; required property var modelData; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Icono { text: "󰔛"; tam: 15; color: Paleta.acento }
                            Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: tt.modelData.nombre || Idioma.t(tt.modelData.etiqueta || "Temporizador") }
                            Texto { text: Tempo.queda(tt.modelData.fin - S.Temporizadores.ahora); font.features: { "tnum": 1 }; font.weight: Font.DemiBold }
                            Boton { icono: "󰅖"; tamIcono: 13; implicitWidth: 28; implicitHeight: 26; onPulsado: S.Temporizadores.quitar(tt.modelData.id) } } }
                    Texto { visible: S.Temporizadores.lista.length > 3; text: Idioma.t("y ") + (S.Temporizadores.lista.length - 3) + Idioma.t(" más"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                }
            }
            Caja {
                Layout.fillWidth: true; implicitHeight: 58
                RowLayout { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 12; spacing: Math.round(8 * Estilo.aire)
                    Icono { text: "󱎫"; tam: 18; color: S.Enfoque.contando ? Paleta.acento : Paleta.suave }
                    Texto { readonly property real c: S.Enfoque.cronometro; font.pixelSize: Math.round(22 * Estilo.escala); font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                        text: Tempo.queda(Math.floor(c / 1000) * 1000) + "," + Math.floor(c % 1000 / 100) }
                    Texto { Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        text: S.Enfoque.vueltas.length ? Idioma.t("Vuelta") + " " + S.Enfoque.vueltas.length + " · " + Tempo.queda(Math.floor((S.Enfoque.vueltas[0] - (S.Enfoque.vueltas[1] || 0)) / 1000) * 1000) : Idioma.t("Cronómetro") }
                    Boton { visible: S.Enfoque.cronometro > 0; icono: S.Enfoque.contando ? "󰈻" : "󰑐"; implicitWidth: 38; onPulsado: S.Enfoque.contando ? S.Enfoque.vuelta() : S.Enfoque.aCero() }
                    Boton { icono: S.Enfoque.contando ? "󰏤" : "󰐊"; implicitWidth: 38; activo: S.Enfoque.contando; onPulsado: S.Enfoque.contar() }
                }
            }
        }
    }
}
