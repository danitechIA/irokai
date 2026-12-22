import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// "Hoy" (Super+O): drops down from the bar's side. Header (seal, time, date and current weather), the next hours,
// calendar and week (with your events), music and system. Each section sits in its own glass box with a palette tone
// (accent, secondary, tertiary), per Irokai's visual language.
Panel {
    id: panel
    nombre: "hoy"
    desde: Ajustes.a.hoyCara === "pestanas" || Ajustes.a.hoyCara === "dash" ? "arriba" : Ajustes.a.barraPosicion   // from the bar's side (the tabbed one drops from the top, as in "Riel")
    readonly property bool revista: Ajustes.a.hoyCara === "revista"   // "revista" face (HoyRevista.qml) or the full regular one
    readonly property bool pestanas: Ajustes.a.hoyCara === "pestanas" // "pestanas" face (HoyPestanas.qml, the "Riel" one)
    readonly property bool dash: Ajustes.a.hoyCara === "dash"         // "dash" face (HoyDash.qml, the "Pastillas" one)
    // (with large text the cards ran off the right edge: it widens with the letters, and Panel shrinks it if the screen is small)
    ancho: Math.round((revista ? 900 + 2 * margen : pestanas ? 860 + 2 * margen : dash ? 780 + 2 * 12 : 780) * Math.max(1, Estilo.escala))
    alto: (revista ? caraRevista.implicitHeight : pestanas ? caraPestanas.implicitHeight : dash ? caraDash.implicitHeight - 2 * margen + 2 * 12 : cuerpo.implicitHeight) + 2 * margen
    readonly property int margen: 22
    // asks for CPU/RAM figures only while visible. The panel is created already open (there's no "change" on open): counting
    // only on close left the counter negative and the bar and widgets stopped measuring
    property bool pide: false
    function pedir(si) { if (si !== pide) { Sistema.usuarios += si ? 1 : -1; Sistema.usuariosDisco += si ? 1 : -1; pide = si } }
    onAbiertoChanged: pedir(abierto)
    Component.onCompleted: pedir(abierto)
    Component.onDestruction: pedir(false)
    readonly property var t: Tiempo.datos
    readonly property bool hayT: Tiempo.hay && t !== null

    // section box: a soft veil of its tone, thin border in the same tone
    component Caja: Rectangle {
        property color tono: Paleta.acento
        radius: Math.round(20 * Estilo.radio / 18)
        color: Paleta.alfa(tono, Paleta.claro ? 0.10 : 0.12)
        border.width: 1; border.color: Paleta.alfa(tono, 0.30)
    }
    // section title: kanji in its tone, name, and whatever goes on the right
    component Titulo: RowLayout {
        property string kanji
        property string titulo
        property color tono: Paleta.acento
        spacing: Math.round(8 * Estilo.aire)
        Texto { text: parent.kanji; color: parent.tono; font.bold: true; font.pixelSize: Math.round(15 * Estilo.escala) }
        Texto { text: parent.titulo; font.weight: Font.DemiBold }
    }

    Tarjeta { anchors.fill: parent }
    Loader {
        id: cargaRevista
        active: panel.revista; x: panel.margen; y: panel.margen; width: parent.width - 2 * panel.margen
        sourceComponent: HoyRevista { width: cargaRevista.width }
    }
    readonly property var caraRevista: cargaRevista.item || ({ implicitHeight: 0 })
    Loader {
        id: cargaPestanas
        active: panel.pestanas; x: panel.margen; y: panel.margen; width: parent.width - 2 * panel.margen
        sourceComponent: HoyPestanas { width: cargaPestanas.width }
    }
    readonly property var caraPestanas: cargaPestanas.item || ({ implicitHeight: 0 })
    Loader {
        id: cargaDash
        active: panel.dash; x: 12; y: 12; width: parent.width - 24
        sourceComponent: HoyDash { width: cargaDash.width }
    }
    readonly property var caraDash: cargaDash.item || ({ implicitHeight: 0 })
    ColumnLayout {
        id: cuerpo
        visible: !panel.revista && !panel.pestanas && !panel.dash
        x: panel.margen; y: panel.margen; width: parent.width - 2 * panel.margen
        spacing: Math.round(14 * Estilo.aire)

        // ── Header: seal with the kanji, time and date · current weather on the right
        RowLayout {
            Layout.fillWidth: true; spacing: 16
            Rectangle {
                implicitWidth: 64; implicitHeight: 64; radius: Math.round(18 * Estilo.radio / 18); color: Paleta.acento
                Texto { anchors.centerIn: parent; text: Sistema.kanji; color: Paleta.sobreAcento; font.pixelSize: Math.round(26 * Estilo.escala); font.bold: true }
            }
            ColumnLayout {
                spacing: -4
                // (12 h: "pm" small next to it; at full size it pushed the whole panel past its right edge)
                Row { id: horaG; spacing: 6; readonly property var partes: Reloj.horaDe(Reloj.fecha).split(" ")
                    Texto { id: cifras; text: horaG.partes[0]; font.pixelSize: Math.round(52 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
                    Texto { visible: text !== ""; anchors.baseline: cifras.baseline; text: horaG.partes[1] || ""; font.pixelSize: Math.round(20 * Estilo.escala); font.family: Estilo.fuenteTitulo; color: Paleta.suave } }
                Texto { text: Estilo.fechaLarga(Reloj.fecha); color: Paleta.suave; font.pixelSize: Math.round(15 * Estilo.escala) }
            }
            Item { visible: !panel.hayT; Layout.fillWidth: true }
            // current weather, right-aligned (a long city name gets cut, it doesn't push)
            RowLayout {
                Layout.fillWidth: true; visible: panel.hayT; spacing: Math.round(12 * Estilo.aire)
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: panel.hayT ? Tiempo.texto(panel.t.actual.codigo) + " · " + panel.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : ""
                        font.weight: Font.DemiBold }
                    Texto { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        text: panel.hayT ? Idioma.t("Sensación ") + Tiempo.grados(panel.t.actual.sensacion) + Idioma.t(" · Viento ") + panel.t.actual.viento + Idioma.t(" km/h · Humedad ") + panel.t.actual.humedad + "%" : "" }
                    Texto { Layout.alignment: Qt.AlignRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        visible: panel.hayT && panel.t.dias && panel.t.dias.length > 0
                        text: visible ? Idioma.t("Máx ") + Tiempo.grados(Tiempo.hoy.max) + Idioma.t(" · Mín ") + Tiempo.grados(Tiempo.hoy.min) : "" }
                }
                Texto { text: panel.hayT ? Tiempo.grados(panel.t.actual.temp) : ""; font.pixelSize: Math.round(44 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Font.Light }
                Rectangle {
                    implicitWidth: 56; implicitHeight: 56; radius: Math.round(28 * Estilo.radio / 18); color: Paleta.alfa(Paleta.secundario, 0.22)
                    Icono { anchors.centerIn: parent; text: panel.hayT ? Tiempo.icono(panel.t.actual.codigo, panel.t.actual.dia) : ""; tam: 30; color: Paleta.secundario }
                }
            }
        }

        // ── Next hours: the temperature as a curve; the wheel moves through them
        Caja {
            Layout.fillWidth: true; implicitHeight: proximas.implicitHeight + 28; visible: panel.hayT; tono: Paleta.secundario
            ColumnLayout {
                id: proximas
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: Math.round(8 * Estilo.aire)
                Titulo { kanji: "時"; titulo: Idioma.t("Próximas horas"); tono: Paleta.secundario }
                CurvaHoras { Layout.fillWidth: true; tono: Paleta.secundario }
            }
        }

        // ── Atmosphere: sun arc, moon and gauges (Centre → Bar → "Atmósfera en Hoy")
        Caja {
            Layout.fillWidth: true; implicitHeight: 120; visible: panel.hayT && Ajustes.a.hoyAtmosfera; tono: Paleta.terciario
            Atmosfera { anchors.fill: parent; anchors.margins: 14 }
        }

        // ── Calendar | week (and your events)
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Caja {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; tono: Paleta.acento
                implicitHeight: calHoy.implicitHeight + 28
                Calendario { id: calHoy; anchors.fill: parent; anchors.margins: 14 }
            }
            Caja {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; tono: Paleta.terciario
                implicitHeight: derecha.implicitHeight + 28
                ColumnLayout {
                    id: derecha
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 6
                    // upcoming events from your calendars (if any); with a day clicked on the calendar, that day's
                    Titulo { visible: Agenda.hay; kanji: "予"; tono: Paleta.terciario
                        titulo: calHoy.elegido ? Estilo.mayus(Idioma.fecha(new Date(calHoy.elegido), "dddd d MMMM")) : Idioma.t("Próximos eventos") }
                    Repeater {
                        model: !Agenda.hay ? [] : calHoy.elegido ? Agenda.delDia(new Date(calHoy.elegido)).slice(0, 6) : Agenda.proximos(4)
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Rectangle { implicitWidth: 3; implicitHeight: 30; radius: 2; color: Estilo.tono(modelData.cal || 0) }
                            ColumnLayout { spacing: 0; Layout.fillWidth: true
                                Texto { text: modelData.titulo; elide: Text.ElideRight; Layout.fillWidth: true; font.weight: Font.DemiBold }
                                Texto { color: Paleta.suave; font.pixelSize: Estilo.textoPeq; elide: Text.ElideRight; Layout.fillWidth: true
                                    text: Estilo.mayus(Idioma.fecha(new Date(modelData.inicio), "ddd d MMM")) + (modelData.todoDia ? Idioma.t(" · todo el día") : " · " + Reloj.deTexto(modelData.inicio.slice(11, 16))) + (modelData.lugar ? " · " + modelData.lugar : "") } }
                            Boton { visible: !!modelData.enlace; implicitHeight: 28; texto: Idioma.t("Entrar"); onPulsado: Agenda.entrar(modelData) }
                        }
                    }
                    Texto { visible: Agenda.hay && (calHoy.elegido ? Agenda.delDia(new Date(calHoy.elegido)).length === 0 : Agenda.proximos(1).length === 0)
                        text: calHoy.elegido ? Idioma.t("Nada ese día") : Idioma.t("Nada en los próximos días"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                    Item { visible: Agenda.hay; implicitHeight: 4 }

                    Titulo { kanji: "週"; titulo: Idioma.t("Esta semana"); tono: Paleta.terciario; Layout.bottomMargin: 2 }
                    SemanaTiempo { visible: panel.hayT; Layout.fillWidth: true }
                    Item { visible: !panel.hayT; Layout.fillWidth: true; Layout.fillHeight: true; implicitHeight: sinT.implicitHeight + 24; SinTiempo { id: sinT; anchors.centerIn: parent } }
                }
            }
        }

        // ── Music and system
        Reproductor { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Repeater {
                id: recursos
                model: datos.length          // (its length, not the list: SistemaW.qml)
                readonly property var datos: [["󰻠", "CPU", Sistema.cpu, 0.85, Paleta.acento, ""], ["󰍛", "RAM", Sistema.ram, 0.85, Paleta.secundario, ""]]
                    .concat(Sistema.temperatura > 0 ? [["󰔏", Idioma.t("Temp."), Sistema.temperatura / 100, 0.88, Paleta.terciario, Tiempo.grados(Sistema.temperatura)]] : [])
                    .concat(Sistema.discoTotal > 0 ? [["󰋊", Idioma.t("Disco"), Sistema.discoUsado / Sistema.discoTotal, 0.92, Paleta.acento, ""]] : [])
                Caja {
                    id: cajaS
                    required property int index
                    readonly property var modelData: recursos.datos[index] || ["", "", 0, 1, Paleta.acento, ""]
                    readonly property color c: modelData[2] > modelData[3] ? Paleta.error : modelData[4]
                    tono: c
                    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 56; radius: Math.round(16 * Estilo.radio / 18)
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 12; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Icono { text: modelData[0]; color: cajaS.c; tam: 16 }
                            Texto { text: modelData[1]; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight }
                            Texto { text: modelData[5] || Math.round(modelData[2] * 100) + "%"; font.weight: Font.DemiBold; color: modelData[2] > modelData[3] ? Paleta.error : Paleta.texto }
                        }
                        Rectangle { Layout.fillWidth: true; implicitHeight: 5; radius: 2.5; color: Paleta.velo(0.10)
                            // (not animated: it changes every 2 s and animating it meant ~65 full-screen frames each time; an open,
                            // idle "Hoy" used ~8 % of the GPU. dev/rendimiento.py)
                            Rectangle { width: parent.width * Math.min(1, modelData[2]); height: parent.height; radius: 2.5; color: cajaS.c } }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("sistema") }
                }
            }
        }
    }
}
