import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../../servicios/BateriaPc.js" as BP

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
                d.forEach((v, i) => c.lineTo(width - (d.length - 1 - i) * paso, height - v * (height - 8)))
                c.lineTo(width, height); c.closePath()
                c.fillStyle = Qt.rgba(Paleta.neon.r, Paleta.neon.g, Paleta.neon.b, 0.22); c.fill()
                c.beginPath(); d.forEach((v, i) => { const x = width - (d.length - 1 - i) * paso, y = height - v * (height - 8); i ? c.lineTo(x, y) : c.moveTo(x, y) })
                c.strokeStyle = Paleta.neon; c.lineWidth = 2; c.stroke()
            }
        }
        RowLayout {
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 10; spacing: Math.round(8 * Estilo.aire)
            Icono { text: g.icono; color: Paleta.neon }
            Texto { text: g.titulo }
        }
        Texto { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; text: g.valor; font.bold: true; font.pixelSize: Math.round(18 * Estilo.escala) }
    }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: Math.round(10 * Estilo.aire)
        Texto { text: "Sistema"; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos }
        // "gauges" face (Centre → Bar → "Sistema" panel): big rings, like the performance panels in "Riel"
        RowLayout {
            visible: panel.medidores; Layout.fillWidth: true; Layout.topMargin: 4; spacing: 0
            Repeater {
                model: [
                    { v: Sistema.cpu, c: Math.round(Sistema.cpu * 100) + "%", s: Sistema.temperatura ? Math.round(Sistema.temperatura) + "°C" : "", e: "CPU", t: Sistema.temperatura > 85 ? Paleta.error : Paleta.acento, si: true },
                    { v: Sistema.ram, c: (Sistema.ram * Sistema.ramTotalGB).toFixed(1), s: "de " + Math.round(Sistema.ramTotalGB) + " GB", e: "RAM", t: Paleta.secundario, si: true },
                    { v: Math.max(0, Sistema.gpu), c: Math.round(Math.max(0, Sistema.gpu) * 100) + "%", s: "", e: "Gráfica", t: Paleta.terciario, si: Sistema.gpu >= 0 },
                    { v: Sistema.discoTotal ? Sistema.discoUsado / Sistema.discoTotal : 0, c: Sistema.discoTotal ? Math.round(Sistema.discoUsado / Sistema.discoTotal * 100) + "%" : "—",
                      s: Sistema.discoTotal ? Math.round((Sistema.discoTotal - Sistema.discoUsado) / 1e9) + " GB libres" : "", e: "Disco", t: Sistema.discoTotal && Sistema.discoUsado / Sistema.discoTotal > 0.9 ? Paleta.error : Paleta.acento, si: true } ]
                Item {
                    required property var modelData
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
            Grafica { titulo: "RAM"; icono: "󰍛"; serie: panel.historial.ram; valor: (Sistema.ram * Sistema.ramTotalGB).toFixed(1) + " / " + Math.round(Sistema.ramTotalGB) + " GB" }
            Grafica { Layout.columnSpan: 2; visible: Sistema.gpu >= 0; titulo: "Gráfica"; icono: "󰢮"; serie: panel.historial.gpu; valor: Math.round(Math.max(0, Sistema.gpu) * 100) + "%" }
        }
        // Laptop battery: charge, time and health (how long it lasts compared with new)
        RowLayout {
            readonly property var d: UPower.displayDevice
            // (health only comes from the real battery, not the "display device" that aggregates them)
            readonly property var bat: UPower.devices.values.find(x => x.isLaptopBattery && x.healthSupported) || null
            visible: !!d && d.isLaptopBattery && d.isPresent; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Icono { text: "󰁹"; color: Paleta.neon }
            Texto { Layout.fillWidth: true; elide: Text.ElideRight; color: Paleta.suave
                text: !parent.d ? "" : "Batería " + BP.resumen({ pc: parent.d.percentage * 100,
                    estado: parent.d.state === UPowerDeviceState.FullyCharged ? "llena" : parent.d.state === UPowerDeviceState.Charging ? "cargando" : parent.d.state === UPowerDeviceState.Discharging ? "descargando" : "",
                    salud: parent.bat ? parent.bat.healthPercentage : -1,
                    seg: parent.d.state === UPowerDeviceState.Charging ? parent.d.timeToFull : parent.d.timeToEmpty }) }
        }
        RowLayout {
            Layout.fillWidth: true
            Texto { text: "Procesos"; font.bold: true; Layout.fillWidth: true }
            Texto { text: "CPU"; color: Paleta.suave; Layout.preferredWidth: 50; horizontalAlignment: Text.AlignRight }
            Texto { text: "RAM"; color: Paleta.suave; Layout.preferredWidth: 70; horizontalAlignment: Text.AlignRight }
            Item { Layout.preferredWidth: 64 }
        }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 2
            model: Sistema.procesos
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 34; radius: Estilo.radioPeq
                color: zona.containsMouse ? Paleta.capa : "transparent"
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 4
                    Texto { text: modelData.nombre; Layout.fillWidth: true; elide: Text.ElideRight   // (ps gives 15 characters at most: the "×N" fits after it)
                        Texto { visible: (modelData.n || 1) > 1; text: "×" + modelData.n; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                            anchors { left: parent.left; leftMargin: Math.min(parent.contentWidth, parent.width - width) + 6; verticalCenter: parent.verticalCenter } } }
                    Texto { text: modelData.cpu.toFixed(1) + "%"; Layout.preferredWidth: 50; horizontalAlignment: Text.AlignRight; color: modelData.cpu > 25 ? Paleta.error : Paleta.texto }
                    Texto { text: modelData.ramMB >= 1024 ? (modelData.ramMB / 1024).toFixed(1) + " GB" : modelData.ramMB + " MB"; Layout.preferredWidth: 70; horizontalAlignment: Text.AlignRight; color: Paleta.suave }
                    Row {
                        Layout.preferredWidth: 64; spacing: 2; opacity: modelData.propio && (zona.containsMouse || b1.containsMouse) ? 1 : 0
                        enabled: modelData.propio   // (only your processes, and not the desktop's vital ones)
                        Boton { id: b1; icono: "󰅖"; implicitHeight: 28; implicitWidth: 30; onPulsado: Sistema.cerrarProcesos(modelData.pids || [modelData.pid], false) }
                        Boton { icono: "󰚌"; implicitHeight: 28; implicitWidth: 30; colorActivo: Paleta.error; onPulsado: Sistema.cerrarProcesos(modelData.pids || [modelData.pid], true) }
                    }
                }
            }
        }
        Texto { Layout.fillWidth: true; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; wrapMode: Text.Wrap
            text: "󰅖 cerrar con calma · 󰚌 forzar el cierre (si una app se ha colgado) · ×N: la app tiene N procesos y se cierran todos" }
    }
}
