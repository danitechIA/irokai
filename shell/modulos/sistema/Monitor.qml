import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../../servicios/BateriaPc.js" as BP
import "../../servicios/Procesos.js" as PR

// System monitor: CPU, RAM, GPU, temperature (with history) and processes with "Cerrar" and "Forzar cierre"
Panel {
    id: panel
    nombre: "sistema"
    desde: "derecha"
    ancho: 460; alto: Math.min(screen.height - 110, 720)
    // the service keeps the history (60 points): if something was measuring (e.g. the System widget) the graph is ready on open
    readonly property var historial: Sistema.historial
    readonly property bool medidores: Ajustes.a.sistemaCara === "medidores"
    // (created already open: without this it only decremented on close and the counter went negative)
    property bool pide: false
    function pedir(si) { if (si !== pide) { Sistema.usuarios += si ? 1 : -1; pide = si; Sistema.verProcesos = si } }   // (the other display's copy doesn't turn it off)
    onAbiertoChanged: pedir(abierto)
    Component.onCompleted: pedir(abierto)
    Component.onDestruction: pedir(false)

    // processes: click "CPU" or "RAM" to sort; the order holds still while the mouse is over the list
    property string orden: "cpu"
    property var filas: []
    function colocar(quietos) { filas = PR.ordenar(Sistema.procesos, orden, quietos ? filas.map(f => f.nombre) : null) }
    onOrdenChanged: colocar(false)
    Connections { target: Sistema; enabled: panel.abierto; function onProcesosChanged() { panel.colocar(encimaLista.hovered && panel.filas.length > 0) } }
    readonly property real topeRed: Math.max.apply(null, historial.bajada.concat(historial.subida, [102400]))      // (at least 100 KB/s, or silence looked like a storm)

    component Titulo: Texto {
        id: tit
        required property string por
        color: panel.orden === por ? Paleta.neon : Paleta.suave; font.bold: panel.orden === por; horizontalAlignment: Text.AlignRight
        text: por.toUpperCase() + (panel.orden === por ? " ↓" : "")
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: panel.orden = tit.por }
    }
    component Grafica: Rectangle {
        id: g
        property string titulo
        property string icono
        property var serie: []
        property string valor
        Layout.fillWidth: true; implicitHeight: 86; radius: Estilo.radioPeq; color: Paleta.capa
        Canvas {
            id: lienzo; anchors.fill: parent; anchors.margins: 1
            property var datos: g.serie
            onDatosChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"); c.reset()
                const d = datos; if (d.length < 2) return
                const paso = width / 59
                c.beginPath(); c.moveTo(width - (d.length - 1) * paso, height)
                d.forEach((v, i) => c.lineTo(width - (d.length - 1 - i) * paso, height - v * (height - 38)))
                c.lineTo(width, height); c.closePath()
                c.fillStyle = Qt.rgba(Paleta.neon.r, Paleta.neon.g, Paleta.neon.b, 0.22); c.fill()
                c.beginPath(); d.forEach((v, i) => { const x = width - (d.length - 1 - i) * paso, y = height - v * (height - 38); i ? c.lineTo(x, y) : c.moveTo(x, y) })
                c.strokeStyle = Paleta.neon; c.lineWidth = 2; c.stroke()
            }
        }
        RowLayout {
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 10; spacing: Math.round(8 * Estilo.aire)
            Icono { text: g.icono; color: Paleta.neon }
            Texto { id: rotulo; text: g.titulo }
        }
        Texto { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; text: g.valor; font.bold: true; font.pixelSize: Math.round(18 * Estilo.escala)
            // (with large text "5.9 / 15 GB" ran over its own title)
            width: Math.min(implicitWidth, g.width - 58 - rotulo.implicitWidth); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
    }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: Math.round(10 * Estilo.aire)
        Texto { text: Idioma.t("Sistema"); font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos }
        // "gauges" face (Centre → Bar → "Sistema" panel): big rings, like the performance panels in "Riel"
        RowLayout {
            visible: panel.medidores; Layout.fillWidth: true; Layout.topMargin: 4; spacing: 0
            Repeater {
                id: medidas
                model: datos.length      // (its length, not the list: the gauges were destroyed and made again on every reading)
                readonly property var datos: [
                    { v: Sistema.cpu, c: Math.round(Sistema.cpu * 100) + "%", s: Sistema.temperatura ? Math.round(Sistema.temperatura) + "°C" : "", e: "CPU", t: Sistema.temperatura > 85 ? Paleta.error : Paleta.acento, si: true },
                    { v: Sistema.ram, c: Idioma.decimal(Sistema.ram * Sistema.ramTotalGB), s: Idioma.t("de ") + Math.round(Sistema.ramTotalGB) + " GB", e: "RAM", t: Paleta.secundario, si: true },
                    { v: Math.max(0, Sistema.gpu), c: Math.round(Math.max(0, Sistema.gpu) * 100) + "%", s: "", e: Idioma.t("Gráfica"), t: Paleta.terciario, si: Sistema.gpu >= 0 },
                    { v: Sistema.discoTotal ? Sistema.discoUsado / Sistema.discoTotal : 0, c: Sistema.discoTotal ? Math.round(Sistema.discoUsado / Sistema.discoTotal * 100) + "%" : "—",
                      s: Sistema.discoTotal ? Math.round(Sistema.discoLibre / 1e9) + Idioma.t(" GB libres") : "", e: Idioma.t("Disco"), t: Sistema.discoTotal && Sistema.discoUsado / Sistema.discoTotal > 0.9 ? Paleta.error : Paleta.acento, si: true } ]
                Item {
                    required property int index
                    readonly property var modelData: medidas.datos[index]
                    visible: modelData.si; Layout.fillWidth: true; implicitHeight: 112
                    Medidor { anchors.horizontalCenter: parent.horizontalCenter; tam: 92; valor: modelData.v; cifra: modelData.c; sub: modelData.s; etiqueta: modelData.e; tono: modelData.t }
                }
            }
        }
        RowLayout {
            visible: panel.medidores; Layout.fillWidth: true; spacing: Math.round(14 * Estilo.aire)
            Icono { text: "󰇚"; color: Paleta.secundario } Texto { text: Sistema.bonito(Sistema.bajada); color: Paleta.suave }
            Icono { text: "󰕒"; color: Paleta.terciario } Texto { text: Sistema.bonito(Sistema.subida); color: Paleta.suave }
            Item { Layout.fillWidth: true }
        }
        GridLayout {
            visible: !panel.medidores
            Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(8 * Estilo.aire); rowSpacing: Math.round(8 * Estilo.aire)
            Grafica { titulo: "CPU"; icono: "󰻠"; serie: panel.historial.cpu; valor: Math.round(Sistema.cpu * 100) + "%" + (Sistema.temperatura ? " · " + Math.round(Sistema.temperatura) + "°" : "") }
            Grafica { titulo: "RAM"; icono: "󰍛"; serie: panel.historial.ram; valor: Idioma.decimal(Sistema.ram * Sistema.ramTotalGB) + " / " + Math.round(Sistema.ramTotalGB) + " GB" }
            Grafica { titulo: Idioma.t("Red"); icono: "󰇚"; serie: panel.historial.bajada.map(v => v / panel.topeRed); valor: Sistema.bonito(Sistema.bajada); Layout.columnSpan: Sistema.gpu >= 0 ? 1 : 2 }
            Grafica { visible: Sistema.gpu >= 0; titulo: Idioma.t("Gráfica"); icono: "󰢮"; serie: panel.historial.gpu; valor: Math.round(Math.max(0, Sistema.gpu) * 100) + "%" }
        }
        // Laptop battery: charge, time and health (how long it lasts compared with new)
        RowLayout {
            readonly property var d: UPower.displayDevice
            // (health only comes from the real battery, not the "display device" that aggregates them)
            readonly property var bat: UPower.devices.values.find(x => x.isLaptopBattery && x.healthSupported) || null
            visible: !!d && d.isLaptopBattery && d.isPresent; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            IconoM { text: Signos.bateria; tam: 18; color: Signos.bateriaBaja ? Paleta.error : Paleta.neon }
            Texto { Layout.fillWidth: true; elide: Text.ElideRight; color: Signos.bateriaBaja ? Paleta.error : Paleta.suave
                text: !parent.d ? "" : Idioma.t("Batería ") + Idioma.partes(BP.resumen({ pc: parent.d.percentage * 100,
                    estado: parent.d.state === UPowerDeviceState.FullyCharged ? "llena" : parent.d.state === UPowerDeviceState.Charging ? "cargando" : parent.d.state === UPowerDeviceState.Discharging ? "descargando" : "",
                    salud: parent.bat ? parent.bat.healthPercentage : -1,
                    seg: parent.d.state === UPowerDeviceState.Charging ? parent.d.timeToFull : parent.d.timeToEmpty })) }
        }
        RowLayout {
            Layout.fillWidth: true
            Texto { text: Idioma.t("Procesos"); font.bold: true; Layout.fillWidth: true }
            Titulo { por: "cpu"; Layout.preferredWidth: Math.round(50 * Math.max(1, Estilo.escala)) }
            Titulo { por: "ram"; Layout.preferredWidth: Math.round(70 * Math.max(1, Estilo.escala)) }
            Item { Layout.preferredWidth: 64 }
        }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 2
            // (rows keep their identity between readings: a new list every 2 s sent the scroll back to the top)
            // (and only the names: with objectProp, a row that moved and changed at once kept its old figures and process ids)
            model: ScriptModel { values: panel.filas.map(f => f.nombre) }
            HoverHandler { id: encimaLista }
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                required property string modelData
                readonly property var fila: panel.filas.find(f => f.nombre === modelData) || ({ nombre: modelData, n: 1, cpu: 0, ramMB: 0, pids: [], propio: false })
                width: ListView.view.width; height: 34; radius: Estilo.radioPeq
                color: zona.containsMouse ? Paleta.capa : "transparent"
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 4
                    Texto { text: fila.nombre; Layout.fillWidth: true; elide: Text.ElideRight   // (ps gives 15 characters at most: the "×N" fits after it)
                        Texto { visible: (fila.n || 1) > 1; text: "×" + fila.n; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                            anchors { left: parent.left; leftMargin: Math.min(parent.contentWidth, parent.width - width) + 6; verticalCenter: parent.verticalCenter } } }
                    Texto { text: Idioma.decimal(fila.cpu) + "%"; Layout.preferredWidth: Math.round(50 * Math.max(1, Estilo.escala)); horizontalAlignment: Text.AlignRight; color: fila.cpu > 25 ? Paleta.error : Paleta.texto }
                    Texto { text: fila.ramMB >= 1024 ? Idioma.decimal(fila.ramMB / 1024) + " GB" : fila.ramMB + " MB"; Layout.preferredWidth: Math.round(70 * Math.max(1, Estilo.escala)); horizontalAlignment: Text.AlignRight; color: Paleta.suave }
                    Row {
                        Layout.preferredWidth: 64; spacing: 2; opacity: fila.propio && (zona.containsMouse || b1.containsMouse || Paneles.conTeclado) ? 1 : 0
                        enabled: fila.propio   // (only your processes, and not the desktop's vital ones)
                        Boton { id: b1; icono: "󰅖"; implicitHeight: 28; implicitWidth: 30; onPulsado: Sistema.cerrarProcesos(fila.pids, false) }
                        Boton { icono: "󰚌"; implicitHeight: 28; implicitWidth: 30; colorActivo: Paleta.error; onPulsado: Sistema.cerrarProcesos(fila.pids, true) }
                    }
                }
            }
        }
        Texto { Layout.fillWidth: true; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; wrapMode: Text.Wrap
            text: Idioma.t("󰅖 cerrar con calma · 󰚌  forzar el cierre (si una app se ha colgado) · ×N: la app tiene N procesos y se cierran todos") }
    }
}
