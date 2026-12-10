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
    ancho: revista ? 900 + 2 * margen : pestanas ? 860 + 2 * margen : dash ? 780 + 2 * 12 : 780
    alto: (revista ? caraRevista.implicitHeight : pestanas ? caraPestanas.implicitHeight : dash ? caraDash.implicitHeight - 2 * margen + 2 * 12 : cuerpo.implicitHeight) + 2 * margen
    readonly property int margen: 22
    // asks for CPU/RAM figures only while visible. The panel is created already open (there's no "change" on open): counting
    // only on close left the counter negative and the bar and widgets stopped measuring
    property bool pide: false
    function pedir(si) { if (si !== pide) { Sistema.usuarios += si ? 1 : -1; pide = si } }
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
                Texto { text: Qt.formatDateTime(Reloj.fecha, "HH:mm"); font.pixelSize: Math.round(52 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Estilo.pesoTitulos }
                Texto { text: Estilo.fechaLarga(Reloj.fecha); color: Paleta.suave; font.pixelSize: Math.round(15 * Estilo.escala) }
            }
            Item { Layout.fillWidth: true }
            // current weather, right-aligned
            RowLayout {
                visible: panel.hayT; spacing: Math.round(12 * Estilo.aire)
                ColumnLayout {
                    spacing: 0
                    Texto { Layout.alignment: Qt.AlignRight; text: panel.hayT ? Tiempo.texto(panel.t.actual.codigo) + " · " + panel.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : ""
                        font.weight: Font.DemiBold }
                    Texto { Layout.alignment: Qt.AlignRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        text: panel.hayT ? "Sensación " + panel.t.actual.sensacion + "° · Viento " + panel.t.actual.viento + " km/h · Humedad " + panel.t.actual.humedad + "%" : "" }
                    Texto { Layout.alignment: Qt.AlignRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        visible: panel.hayT && panel.t.dias && panel.t.dias.length > 0
                        text: visible ? "Máx " + panel.t.dias[0].max + "° · Mín " + panel.t.dias[0].min + "°" : "" }
                }
                Texto { text: panel.hayT ? panel.t.actual.temp + "°" : ""; font.pixelSize: Math.round(44 * Estilo.escala); font.family: Estilo.fuenteTitulo; font.weight: Font.Light }
                Rectangle {
                    implicitWidth: 56; implicitHeight: 56; radius: Math.round(28 * Estilo.radio / 18); color: Paleta.alfa(Paleta.secundario, 0.22)
                    Icono { anchors.centerIn: parent; text: panel.hayT ? Tiempo.icono(panel.t.actual.codigo, panel.t.actual.dia) : ""; tam: 30; color: Paleta.secundario }
                }
            }
            Texto { visible: !Tiempo.hay; text: Tiempo.error || "Cargando el tiempo…"; color: Paleta.suave }
        }

        // ── Next hours: equal-width columns that fit whole (nothing cut at the edge); the wheel steps hour by hour
        Caja {
            Layout.fillWidth: true; implicitHeight: 142; visible: panel.hayT; tono: Paleta.secundario
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: Math.round(8 * Estilo.aire)
                Titulo { kanji: "時"; titulo: "Próximas horas"; tono: Paleta.secundario }
                ListView {
                    id: horas
                    Layout.fillWidth: true; Layout.fillHeight: true
                    orientation: ListView.Horizontal; clip: true; spacing: 0
                    snapMode: ListView.SnapToItem; boundsBehavior: Flickable.StopAtBounds
                    readonly property int visibles: Math.max(4, Math.floor(width / 64))
                    model: panel.hayT ? Tiempo.proximas(24) : []
                    delegate: Item {
                        required property var modelData
                        required property int index
                        width: horas.width / horas.visibles; height: horas.height
                        Rectangle {   // "now" highlighted
                            anchors.fill: parent; anchors.margins: 1; radius: Math.round(14 * Estilo.radio / 18); visible: index === 0
                            color: Paleta.alfa(Paleta.secundario, 0.22)
                        }
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 7; spacing: 4
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.hora
                                font.pixelSize: Estilo.textoPeq; color: index === 0 ? Paleta.secundario : Paleta.suave; font.bold: index === 0 }
                            Icono { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.icono(modelData.codigo, modelData.dia); tam: 18 }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.temp + "°"; font.weight: Font.DemiBold }
                        }
                        // rain: small drop and % at the bottom, only when there's a real chance
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                            anchors.bottomMargin: 4
                            visible: modelData.lluvia > 10; text: "󰖌" + modelData.lluvia + "%"; font.pixelSize: Math.round(10 * Estilo.escala); color: Paleta.terciario }
                    }
                }
            }
        }

        // ── Atmosphere: sun arc, moon and gauges (Centre → Bar → "Atmósfera en Hoy")
        Caja {
            Layout.fillWidth: true; implicitHeight: 118; visible: panel.hayT && Ajustes.a.hoyAtmosfera; tono: Paleta.terciario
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
                        titulo: calHoy.elegido ? Estilo.mayus(Qt.locale("es_ES").toString(new Date(calHoy.elegido), "dddd d MMMM")) : "Próximos eventos" }
                    Repeater {
                        model: !Agenda.hay ? [] : calHoy.elegido ? Agenda.delDia(new Date(calHoy.elegido)).slice(0, 6) : Agenda.proximos(4)
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
                            Rectangle { implicitWidth: 3; implicitHeight: 30; radius: 2; color: Estilo.tono(modelData.cal || 0) }
                            ColumnLayout { spacing: 0; Layout.fillWidth: true
                                Texto { text: modelData.titulo; elide: Text.ElideRight; Layout.fillWidth: true; font.weight: Font.DemiBold }
                                Texto { color: Paleta.suave; font.pixelSize: Estilo.textoPeq; elide: Text.ElideRight; Layout.fillWidth: true
                                    text: Estilo.mayus(Qt.locale("es_ES").toString(new Date(modelData.inicio), "ddd d MMM")) + (modelData.todoDia ? " · todo el día" : " · " + modelData.inicio.slice(11, 16)) + (modelData.lugar ? " · " + modelData.lugar : "") } }
                        }
                    }
                    Texto { visible: Agenda.hay && (calHoy.elegido ? Agenda.delDia(new Date(calHoy.elegido)).length === 0 : Agenda.proximos(1).length === 0)
                        text: calHoy.elegido ? "Nada ese día" : "Nada en los próximos días"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
                    Item { visible: Agenda.hay; implicitHeight: 4 }

                    Titulo { kanji: "週"; titulo: "Esta semana"; tono: Paleta.terciario; Layout.bottomMargin: 2 }
                    Repeater {
                        id: semana
                        model: panel.hayT ? panel.t.dias : []
                        // the bar spans the week's coldest to warmest (as on phones); a fixed −5…40 °C range made every bar a similar sliver
                        readonly property real bajo: model.length ? Math.min(...model.map(d => d.min)) : 0
                        readonly property real alto: model.length ? Math.max(...model.map(d => d.max)) : 1
                        readonly property real rango: Math.max(1, alto - bajo)
                        RowLayout {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true; spacing: 6; implicitHeight: 26
                            Texto { text: index === 0 ? "Hoy" : Qt.locale("es_ES").toString(new Date(modelData.fecha + "T12:00"), "ddd")
                                Layout.preferredWidth: 38; font.capitalization: Font.Capitalize; font.weight: index === 0 ? Font.Bold : Font.Normal }
                            Icono { text: Tiempo.icono(modelData.codigo); tam: 17; Layout.preferredWidth: 22; horizontalAlignment: Text.AlignHCenter }
                            Texto { text: modelData.lluvia > 10 ? modelData.lluvia + "%" : ""; color: Paleta.terciario; font.pixelSize: Estilo.textoPeq; Layout.preferredWidth: 32 }
                            Texto { text: modelData.min + "°"; color: Paleta.suave; Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight }
                            Rectangle {
                                Layout.fillWidth: true; Layout.minimumWidth: 40; implicitHeight: 6; radius: 3; color: Paleta.velo(0.10)
                                Rectangle { x: Math.min(parent.width - width, parent.width * Math.max(0, (modelData.min - semana.bajo) / semana.rango))
                                    width: Math.max(8, parent.width * (modelData.max - modelData.min) / semana.rango); height: 6; radius: 3
                                    gradient: Gradient { orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: Paleta.terciario } GradientStop { position: 1; color: Paleta.secundario } } }
                            }
                            Texto { text: modelData.max + "°"; Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }

        // ── Music and system
        Reproductor { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Repeater {
                model: [["󰻠", "CPU", Sistema.cpu], ["󰍛", "RAM", Sistema.ram]]
                Caja {
                    id: cajaS
                    required property var modelData
                    required property int index
                    readonly property color c: modelData[2] > 0.85 ? Paleta.error : index === 0 ? Paleta.acento : Paleta.secundario
                    tono: c
                    Layout.fillWidth: true; implicitHeight: 46; radius: Math.round(16 * Estilo.radio / 18)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: Math.round(10 * Estilo.aire)
                        Icono { text: modelData[0]; color: cajaS.c }
                        Texto { text: modelData[1]; font.weight: Font.DemiBold; Layout.preferredWidth: 34 }
                        Rectangle { Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Paleta.velo(0.10)
                            // (not animated: it changes every 2 s and animating it meant ~65 full-screen frames each time; an open,
                            // idle "Hoy" used ~8 % of the GPU. dev/rendimiento.py)
                            Rectangle { width: parent.width * modelData[2]; height: 6; radius: 3; color: cajaS.c } }
                        Texto { text: Math.round(modelData[2] * 100) + "%"; Layout.preferredWidth: 40; horizontalAlignment: Text.AlignRight; font.weight: Font.DemiBold }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("sistema") }
                }
            }
        }
    }
}
