import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Ajustes rápidos (clic en la zona de sistema de la barra): mosaicos, volumen por app, brillo, wifi y bluetooth
Panel {
    id: panel
    nombre: "rapidos"
    desde: Ajustes.a.barraPosicion   // del lado de la barra (también lateral)
    // junto a la zona de sistema (al final de la barra). Estuvo dentro del comentario de arriba desde 5dc314f y el
    // panel salía en el centro de la pantalla (06/12/2026, perfil «Tareas»)
    alineacion: 1
    ancho: 380; alto: Math.max(col.implicitHeight + 32, altoVista)
    // Wi-Fi y Bluetooth: el panel no encoge mientras sigues en la vista. Con la barra abajo crece hacia arriba, y al
    // apagar el Wi-Fi (la lista desaparece) el interruptor saltaba ~370 px lejos del ratón (04/12/2026, clics reales)
    property real altoVista: 0
    Connections { target: col; function onImplicitHeightChanged() {
        if (panel.vista === "wifi" || panel.vista === "bluetooth") panel.altoVista = Math.max(panel.altoVista, col.implicitHeight + 32) } }
    property string vista: "inicio"     // inicio | wifi | bluetooth | sonido
    property string encendido: Sistema.encendido()
    Timer { interval: 60000; repeat: true; running: panel.visible; onTriggered: panel.encendido = Sistema.encendido() }
    // perfiles de EasyEffects («irokai ecualizador»): se miran al abrir la vista de sonido; sin EasyEffects, lista vacía
    property var perfilesEq: []
    property string perfilEq: ""        // el último que se eligió desde aquí
    onVistaChanged: { altoVista = 0; if (vista === "sonido" && !eq.running) eq.running = true }
    Process { id: eq; command: [Irokai.bin, "ecualizador", "lista"]
        stdout: StdioCollector { onStreamFinished: panel.perfilesEq = text.split("\n").filter(x => x) } }
    // sin adaptador (el USB de Bluetooth quitado con la vista abierta): vuelve al inicio en vez de una lista vacía
    Connections { target: Bluetooth; function onDisponibleChanged() { if (!Bluetooth.disponible && panel.vista === "bluetooth") panel.vista = "inicio" } }
    // «sonido», «wifi» o «bluetooth» abre directamente esa vista (clic derecho en el volumen de la barra)
    property bool dndOpciones: false
    onAbriendo: { dndOpciones = false; altoVista = 0; vista = ["sonido", "wifi", "bluetooth"].indexOf(Paneles.argumento) >= 0 ? Paneles.argumento : "inicio"
                  if (vista === "wifi") Red.escanear(); Red.refrescar(); modo.reload(); Pantalla.buscarExternos(); Pantalla.releerBrillo() }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(Pipewire.nodes.values.filter(n => n.isStream)) }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property string modoActual: (modo.loaded ? modo.text().trim() : "") || "normal"
    FileView { id: modo; path: Quickshell.env("HOME") + "/.local/state/irokai/modo"; printErrors: false; watchChanges: true; onFileChanged: reload() }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        id: col
        x: 16; y: 16; width: parent.width - 32; spacing: Math.round(12 * Estilo.aire)

        // Cabecera: usuario y botones de sesión
        RowLayout {
            Layout.fillWidth: true
            // tu foto (~/.face, la de la pantalla de bloqueo) o, si no hay, el kanji de la estética
            Item { implicitWidth: 38; implicitHeight: 38
                Rectangle { anchors.fill: parent; radius: 12; color: Paleta.acento; visible: foto.status !== Image.Ready }
                Texto { anchors.centerIn: parent; visible: foto.status !== Image.Ready; text: Sistema.kanji.slice(0, 1); font.pixelSize: 20; font.bold: true; color: Paleta.sobreAcento }
                ClippingRectangle { anchors.fill: parent; radius: 12; color: "transparent"; visible: foto.status === Image.Ready
                    Image { id: foto; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(76, 76); asynchronous: true; cache: false
                        source: Irokai.cara ? Irokai.url(Irokai.cara) : "" } } }
            ColumnLayout { spacing: 0; Layout.fillWidth: true
                Texto { text: (Quickshell.env("USER") || "Ajustes rápidos") + " · encendido " + panel.encendido; font.pixelSize: Estilo.textoPeq; color: Paleta.suave
                    elide: Text.ElideRight; Layout.fillWidth: true }
                Texto { text: Qt.formatDateTime(Reloj.fecha, "HH:mm") + " · " + (Red.nombre || "sin red"); font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true } }
            Boton { icono: "󰒓"; onPulsado: { Paneles.abrir("centro") } }
            Boton { icono: "󰌾"; onPulsado: { Paneles.cerrar(); Sesion.bloquear() } }
            Boton { icono: "󰐥"; onPulsado: Paneles.abrir("sesion") }
        }

        // Batería y disco en cifras (como «Pastillas»): la batería solo en portátiles; el disco se mide al abrir el panel
        RowLayout {
            visible: panel.vista === "inicio"; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Component.onCompleted: Sistema.medirDisco()
            Repeater {
                model: {
                    const r = [], b = UPower.displayDevice
                    if (b && b.isLaptopBattery) r.push([b.state === UPowerDeviceState.Charging ? "󰂄" : b.percentage < 0.2 ? "󰂃" : "󰁹",
                        Math.round(b.percentage * 100) + " %" + (b.state === UPowerDeviceState.Charging ? " · cargando"
                            : b.timeToEmpty > 0 ? " · " + Math.floor(b.timeToEmpty / 3600) + " h " + Math.floor(b.timeToEmpty % 3600 / 60) + " min" : "")])
                    if (Sistema.discoTotal > 0) r.push(["󰋊", Math.round(Sistema.discoUsado / 1e9) + " de " + Math.round(Sistema.discoTotal / 1e9) + " GB"])
                    return r
                }
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; implicitHeight: 30; radius: Estilo.radioPeq; color: Paleta.alfa(Paleta.texto, 0.06)
                    Row { anchors.centerIn: parent; spacing: 6
                        Texto { text: modelData[0]; color: Paleta.acento; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                        Texto { text: modelData[1]; font.pixelSize: Estilo.textoPeq; anchors.verticalCenter: parent.verticalCenter } }
                }
            }
        }

        // ── Inicio (como el Centro de control de macOS): módulos de cristal agrupados ──
        RowLayout {
            visible: panel.vista === "inicio"; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Modulo {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true
                Column {
                    x: 6; width: parent.width - 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Mosaico { width: parent.width; icono: Red.icono; titulo: Red.tipo === "cable" ? "Red" : "Wi-Fi"; activo: Red.tipo !== "ninguna" || Red.wifiEncendido
                        estado: Red.tipo === "cable" ? "Cable" : Red.nombre || (Red.wifiEncendido ? "Sin conectar" : "Apagado")
                        conMas: true; onPulsado: Red.alternarWifi(); onMas: { panel.vista = "wifi"; Red.escanear() } }
                    Mosaico { width: parent.width; icono: "󰂯"; titulo: "Bluetooth"; activo: Bluetooth.encendido; visible: Bluetooth.disponible
                        estado: Bluetooth.conectado ? Bluetooth.dispositivos.filter(d => d.connected).map(d => d.name).join(", ") : (Bluetooth.encendido ? "Encendido" : "Apagado")
                        conMas: true; onPulsado: Bluetooth.alternar(); onMas: panel.vista = "bluetooth" }
                    Mosaico { width: parent.width; icono: "󰕴"; titulo: "Mosaico auto"; activo: Ajustes.a.mosaico
                        estado: Ajustes.a.mosaico ? "En cuadrícula" : "Ventanas libres"
                        onPulsado: Ajustes.a.mosaico = !Ajustes.a.mosaico }   // (lo aplica servicios/Irokai.qml)
                }
                implicitHeight: 12 + (Bluetooth.disponible ? 3 : 2) * 48
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: Math.round(10 * Estilo.aire)
                Modulo {
                    Layout.fillWidth: true; implicitHeight: 58
                    Mosaico { anchors.fill: parent; anchors.margins: 6; icono: "󰂛"; titulo: "No molestar"; activo: Ajustes.a.noMolestar; conMas: true
                        estado: Ajustes.a.noMolestar ? (Ajustes.a.noMolestarFin > 0 ? "Hasta " + Qt.formatTime(new Date(Ajustes.a.noMolestarFin), "HH:mm") : "Activado")
                                : Notificaciones.lista.length ? Notificaciones.lista.length + " avisos" : ""
                        onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 }
                        onMas: panel.dndOpciones = !panel.dndOpciones }
                }
                // No molestar, ¿cuánto rato? (la flecha): las opciones salen EN LUGAR de estos dos botones. Antes se añadía
                // una fila, el panel (con la barra abajo) subía 47 px y bajo el ratón quedaba «Cafeína» (04/12/2026)
                Item {
                    Layout.fillWidth: true; implicitHeight: 84
                    RowLayout {
                        anchors.fill: parent; spacing: Math.round(10 * Estilo.aire); visible: !panel.dndOpciones
                        Repeater { model: panel.botones.slice(0, 2); BotonRapido { Layout.fillWidth: true; Layout.preferredWidth: 1 } }
                    }
                    ColumnLayout {
                        anchors.fill: parent; spacing: 3; visible: panel.dndOpciones
                        Repeater {
                            model: [["1 hora", 3600000], ["3 horas", 3 * 3600000], ["Hasta mañana", -1]]
                            Boton { required property var modelData; Layout.fillWidth: true; Layout.fillHeight: true; implicitHeight: 26; texto: modelData[0]
                                onPulsado: { Notificaciones.noMolestarDurante(modelData[1] < 0 ? Notificaciones.hastaManana() : modelData[1]); panel.dndOpciones = false } }
                        }
                    }
                }
            }
        }
        // El resto de botones (los elige cada uno: Centro → Barra y dock → Ajustes rápidos)
        GridLayout {
            visible: panel.vista === "inicio" && panel.botones.length > 2; Layout.fillWidth: true; columns: 4; columnSpacing: Math.round(10 * Estilo.aire); rowSpacing: Math.round(10 * Estilo.aire)
            Repeater { model: panel.botones.slice(2); BotonRapido { Layout.fillWidth: true; Layout.preferredWidth: 1 } }
        }

        // Lo que suena (solo si hay música)
        Reproductor { visible: panel.vista === "inicio" && Musica.actual !== null; Layout.fillWidth: true }

        // Pantalla y Sonido, cada uno en su módulo con título (como en macOS)
        Modulo {
            visible: panel.vista === "inicio" && (Pantalla.hayBrillo || Pantalla.tecladoMax > 0); Layout.fillWidth: true
            implicitHeight: 34 + (Pantalla.hayBrillo ? 36 : 0) + (Pantalla.tecladoMax > 0 ? 36 : 0)
            Texto { x: 14; y: 10; text: "Pantalla"; font.weight: Font.DemiBold; font.pixelSize: 13 }
            ColumnLayout { x: 8; y: 30; width: parent.width - 16; spacing: 4
                RowLayout { visible: Pantalla.hayBrillo; Layout.fillWidth: true; spacing: 6
                    Boton { implicitWidth: 34; icono: "󰃠"; onPulsado: Pantalla.fijarBrillo(Pantalla.brillo > 0.5 ? 0.3 : 1) }
                    Deslizador { Layout.fillWidth: true; valor: Pantalla.brillo; onMovido: (v) => Pantalla.fijarBrillo(v) } }
                // luz del teclado: niveles (como en macOS), clic en el icono = apagar/encender
                RowLayout { visible: Pantalla.tecladoMax > 0; Layout.fillWidth: true; spacing: 6
                    Boton { implicitWidth: 34; icono: Pantalla.tecladoNivel > 0 ? "󰌌" : "󰥻"; activo: Pantalla.tecladoNivel > 0
                        onPulsado: Pantalla.alternarTeclado() }
                    Deslizador { Layout.fillWidth: true; valor: Pantalla.tecladoMax ? Pantalla.tecladoNivel / Pantalla.tecladoMax : 0
                        onMovido: (v) => Pantalla.luzTeclado(v * Pantalla.tecladoMax) } } }
        }
        Modulo {
            visible: panel.vista === "inicio"; Layout.fillWidth: true; implicitHeight: sonidoCol.implicitHeight + 40
            Texto { x: 14; y: 10; text: "Sonido"; font.weight: Font.DemiBold; font.pixelSize: 13 }
          ColumnLayout { id: sonidoCol; x: 8; y: 30; width: parent.width - 16; spacing: 4
        RowLayout {
            Layout.fillWidth: true; spacing: 6
            Boton { implicitWidth: 34; icono: !panel.salida || panel.salida.audio.muted ? "󰝟" : "󰕾"; onPulsado: if (panel.salida) panel.salida.audio.muted = !panel.salida.audio.muted }
            Deslizador { Layout.fillWidth: true; apagado: !!panel.salida && panel.salida.audio.muted; valor: panel.salida ? panel.salida.audio.volume : 0; onMovido: (v) => { if (panel.salida) { panel.salida.audio.muted = false; panel.salida.audio.volume = v } } }
            Boton { id: masSonido; icono: "󰅂"; onPulsado: panel.vista = "sonido" }
        }
        RowLayout {
            visible: panel.entrada !== null; Layout.fillWidth: true; spacing: 6
            Boton { implicitWidth: 34; icono: panel.entrada && panel.entrada.audio.muted ? "󰍭" : "󰍬"; onPulsado: panel.entrada.audio.muted = !panel.entrada.audio.muted }
            Deslizador { Layout.fillWidth: true; apagado: !!panel.entrada && panel.entrada.audio.muted; valor: panel.entrada ? panel.entrada.audio.volume : 0; onMovido: (v) => { panel.entrada.audio.muted = false; panel.entrada.audio.volume = v } }
            Item { implicitWidth: masSonido.implicitWidth }   // (con 34 fijos la barra del micro no acababa donde la del volumen)
        }
          }
        }

        // Brillo de los monitores externos (DDC/CI), si los hay
        Repeater {
            model: panel.vista === "inicio" ? Pantalla.externos : []
            RowLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
                Boton { implicitWidth: 34; icono: "󰍹" }
                Deslizador { Layout.fillWidth: true; valor: modelData.brillo; onMovido: (v) => Pantalla.brilloExterno(modelData.bus, v) }
                Texto { text: modelData.nombre; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.preferredWidth: 34; elide: Text.ElideRight }
            }
        }

        // ── Sonido: salida y volumen de cada app ──
        ColumnLayout {
            visible: panel.vista === "sonido"; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Cabecera { titulo: "Sonido" }
            Texto { text: "Salida"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
            Repeater {
                model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
                Boton { required property var modelData; Layout.fillWidth: true; icono: "󰓃"
                    texto: modelData.description || modelData.nickname || modelData.name; activo: Pipewire.defaultAudioSink === modelData
                    // (wpctl: asignar solo preferredDefaultAudioSink no llegaba a PipeWire y la salida no cambiaba, 04/12/2026)
                    onPulsado: { Pipewire.preferredDefaultAudioSink = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]) } }
            }
            // micrófonos (antes no se podía elegir cuál usar desde aquí)
            Texto { text: "Entrada"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; visible: micros.count > 0 }
            Repeater {
                id: micros
                model: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && (n.properties["media.class"] || "").indexOf("Audio/Source") === 0)
                Boton { required property var modelData; Layout.fillWidth: true; icono: "󰍬"
                    texto: modelData.description || modelData.nickname || modelData.name; activo: Pipewire.defaultAudioSource === modelData
                    onPulsado: { Pipewire.preferredDefaultAudioSource = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]) } }
            }
            Texto { text: "Apps"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; visible: apps.count > 0 }
            Repeater {
                id: apps
                model: Pipewire.nodes.values.filter(n => n.isStream && n.isSink === false && n.audio && n.properties["media.class"] === "Stream/Output/Audio")
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 2
                    Texto { text: modelData.properties["application.name"] || modelData.name; elide: Text.ElideRight; Layout.fillWidth: true }
                    Deslizador { Layout.fillWidth: true; apagado: modelData.audio.muted; valor: modelData.audio.volume; onMovido: (v) => modelData.audio.volume = v }
                }
            }
            Texto { visible: apps.count === 0; text: "Ninguna app está sonando"; color: Paleta.suave }
            Texto { text: "Ecualizador (EasyEffects)"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; visible: panel.perfilesEq.length > 0 }
            Flow {
                Layout.fillWidth: true; spacing: 6; visible: panel.perfilesEq.length > 0
                Repeater {
                    model: panel.perfilesEq
                    Boton { required property string modelData; texto: modelData; implicitHeight: 30; activo: panel.perfilEq === modelData
                        onPulsado: { panel.perfilEq = modelData; Irokai.ejecutar(["ecualizador", modelData]) } }
                }
            }
        }

        // ── Wi-Fi ──
        ColumnLayout {
            visible: panel.vista === "wifi"; Layout.fillWidth: true; spacing: 6
            Cabecera { titulo: "Wi-Fi"
                Boton { visible: Red.wifiEncendido; icono: "󰑐"; onPulsado: Red.escanear() }
                Interruptor { marcado: Red.wifiEncendido; onCambiado: (v) => { if (v !== Red.wifiEncendido) Red.alternarWifi() } } }
            Repeater {
                model: Red.wifiEncendido ? Red.redes.slice(0, 10) : []
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 4
                    Boton { Layout.fillWidth: true; activo: modelData.activa
                        icono: ["󰤯","󰤟","󰤢","󰤥","󰤨"][Math.min(4, Math.floor(modelData.senal / 20))]
                        texto: modelData.ssid + (modelData.segura ? "  󰌾" : "")
                        onPulsado: { if (modelData.activa) return; if (modelData.segura) clave.ssid = modelData.ssid; else Red.conectar(modelData.ssid, "") } }
                }
            }
            RowLayout {
                id: clave; property string ssid: ""
                visible: ssid !== ""; Layout.fillWidth: true
                Rectangle { Layout.fillWidth: true; implicitHeight: 34; radius: Estilo.radioPeq; color: Paleta.capaAlta
                    TextInput { id: campo; anchors.fill: parent; anchors.margins: 9; color: Paleta.texto; echoMode: TextInput.Password; font.family: Estilo.fuente
                        onAccepted: { Red.conectar(clave.ssid, text); text = ""; clave.ssid = "" } } }
                Boton { icono: "󰄬"; onPulsado: campo.accepted() }
            }
            Texto { visible: Red.redes.length === 0 || !Red.wifiEncendido; color: Paleta.suave
                text: !Red.hayTarjeta ? "Este equipo no tiene Wi-Fi" : !Red.wifiEncendido ? "El Wi-Fi está apagado" : Red.escaneado ? "No se ve ninguna red Wi-Fi" : "Buscando redes…" }
            // VPN (WireGuard, OpenVPN… las de NetworkManager): solo si hay alguna
            Texto { visible: Red.vpns.length > 0; text: "VPN"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.topMargin: 6 }
            Repeater {
                model: Red.vpns
                Boton { required property var modelData; Layout.fillWidth: true; activo: modelData.activa
                    icono: modelData.activa ? "󰦝" : "󰦞"; texto: modelData.nombre + "  · " + modelData.tipo + (modelData.activa ? " · conectada" : "")
                    onPulsado: Red.alternarVpn(modelData) }
            }
        }

        // ── Bluetooth ──
        ColumnLayout {
            visible: panel.vista === "bluetooth"; Layout.fillWidth: true; spacing: 6
            Cabecera { titulo: "Bluetooth"
                Boton { icono: Bluetooth.adaptador && Bluetooth.adaptador.discovering ? "󰓛" : "󰑐"
                    visible: Bluetooth.encendido
                    onPulsado: if (Bluetooth.adaptador) Bluetooth.adaptador.discovering = !Bluetooth.adaptador.discovering }
                Interruptor { marcado: Bluetooth.encendido; onCambiado: (v) => { if (v !== Bluetooth.encendido) Bluetooth.alternar() } } }
            Repeater {
                // sin los que no tienen nombre (al buscar salían decenas de «68-FC-46-40-BD-99»), salvo los tuyos; como mucho 12
                model: Bluetooth.dispositivos.filter(d => d.name && (d.paired || d.connected || !/^([0-9a-f]{2}[-:]){5}[0-9a-f]{2}$/i.test(d.name)))
                           .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)).slice(0, 12)
                Boton { required property var modelData; Layout.fillWidth: true; activo: modelData.connected
                    icono: modelData.icon && modelData.icon.indexOf("audio") >= 0 ? "󰋋" : modelData.icon && modelData.icon.indexOf("input") >= 0 ? "󰍽" : "󰂯"
                    texto: modelData.name + (modelData.batteryAvailable ? "  " + Math.round(modelData.battery * 100) + "%" : "") + (modelData.paired && !modelData.connected ? "  · emparejado" : "")
                    onPulsado: modelData.connected ? modelData.disconnect() : modelData.connect() }
            }
            Texto { visible: Bluetooth.dispositivos.length === 0; text: Bluetooth.encendido ? "Pulsa buscar para ver dispositivos" : "El Bluetooth está apagado"; color: Paleta.suave }
        }
    }

    // Tarjeta de un grupo de controles (los «módulos» del Centro de control de macOS)
    component Modulo: Rectangle {
        radius: 18; color: Paleta.velo(0.07); border.width: 1; border.color: Paleta.velo(0.09)
    }

    // Botones cuadrados: catálogo (id → icono, nombre) y lo que hace cada uno
    readonly property var catalogo: ({ luz: ["󰖔", "Luz nocturna"], cafeina: ["󰅶", "Cafeína"], juego: ["󰊗", "Modo juego"], ahorro: ["󰌪", "Ahorro"],
        captura: ["󰄀", "Captura"], fondos: ["󰸉", "Fondos"], grabar: ["󰑋", "Grabar"], tema: ["󰔎", "Claro/oscuro"], color: ["󰈊", "Cuentagotas"],
        portapapeles: ["󰅌", "Portapapeles"], widgets: ["󰕮", "Widgets"], look: ["󰏘", "Otro look"], monitor: ["󰍛", "Monitor"], bloquear: ["󰌾", "Bloquear"], presentacion: ["󰐯", "Presentación"] })
    readonly property var botones: (Ajustes.a.rapidosBotones || []).filter(b => catalogo[b] !== undefined)
    function pulsar(b) {
        const sh = (c) => { Paneles.cerrar(); Quickshell.execDetached(["sh", "-c", "sleep 0.4; " + c]) }
        switch (b) {
        case "luz": Pantalla.alternarLuz(); break
        case "cafeina": Pantalla.cafeina = !Pantalla.cafeina; break
        case "juego": Irokai.ejecutar(["modo", "alternar-juego"]); break     // (lo decide el modo de verdad, no la copia del panel)
        case "ahorro": Irokai.ejecutar(["modo", "alternar-ahorro"]); break
        case "captura": Captura.editar(); break
        case "fondos": Paneles.abrir("fondos"); break
        case "grabar": Paneles.cerrar(); Irokai.ejecutar(["grabar"]); break
        case "tema": Irokai.ejecutar(["tema", "alternar"]); break
        case "color": sh("hyprpicker -a -n"); break
        case "portapapeles": Paneles.abrir("lanzador", ":"); break
        case "widgets": Paneles.cerrar(); Widgets_.editando = true; break
        case "look": Ajustes.lookSiguiente(); break
        case "monitor": Paneles.abrir("sistema"); break
        case "bloquear": Paneles.cerrar(); Sesion.bloquear(); break
        case "presentacion": Pantalla.presentar(!Pantalla.presentando); break
        }
    }
    component BotonRapido: Mosaico {
        required property string modelData
        forma: "cuadro"; icono: panel.catalogo[modelData][0]; titulo: panel.catalogo[modelData][1]
        activo: modelData === "luz" ? Pantalla.nocheAhora : modelData === "cafeina" ? Pantalla.cafeina
              : modelData === "juego" ? panel.modoActual === "juego" : modelData === "ahorro" ? panel.modoActual === "ahorro"
              : modelData === "presentacion" ? Pantalla.presentando : false
        onPulsado: panel.pulsar(modelData)
    }

    component Cabecera: RowLayout {
        property string titulo
        default property alias extra: hueco.data
        Layout.fillWidth: true
        Boton { icono: "󰁍"; onPulsado: panel.vista = "inicio" }
        Texto { text: parent.titulo; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos; Layout.fillWidth: true }
        Row { id: hueco }
    }
}
