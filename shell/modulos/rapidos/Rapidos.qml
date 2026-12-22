import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../compositor"
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Repartir.js" as Repartir

// Quick settings (click the bar's system area): network, Bluetooth, your buttons, music, brightness and sound. The network,
// Bluetooth and sound lists are in VistaConexion.qml
Panel {
    id: panel
    nombre: "rapidos"
    desde: Ajustes.a.barraPosicion   // from the bar's side (side bars too)
    // next to the system area (at the end of the bar)
    alineacion: 1
    ancho: 380; alto: Math.max(col.implicitHeight + 32, altoVista)
    // Wi-Fi and Bluetooth: the panel doesn't shrink while you stay in the view. With the bar at the bottom it grows upwards, and
    // turning Wi-Fi off (the list disappears) made the switch jump ~370 px away from the mouse
    property real altoVista: 0
    Connections { target: col; function onImplicitHeightChanged() {
        if (panel.vista === "wifi" || panel.vista === "bluetooth") panel.altoVista = Math.max(panel.altoVista, col.implicitHeight + 32) } }
    property string vista: "inicio"     // inicio | wifi | bluetooth | sonido
    property string encendido: Sistema.encendido()
    Timer { interval: 60000; repeat: true; running: panel.visible; onTriggered: panel.encendido = Sistema.encendido() }
    onVistaChanged: { altoVista = 0; if (vista !== "inicio") conexion.abrir(vista); else conexion.vista = "" }
    onAbiertoChanged: if (!abierto) conexion.dejarDeBuscar()
    // no adapter (Bluetooth USB dongle removed with the view open): back to the start instead of an empty list
    Connections { target: Bluetooth; function onDisponibleChanged() { if (!Bluetooth.disponible && panel.vista === "bluetooth") panel.vista = "inicio" } }
    // "sonido", "wifi" or "bluetooth" opens that view directly (right click on the bar's volume)
    property bool dndOpciones: false
    caja.Keys.onPressed: (k) => k.accepted = caja.activeFocus && Sonido.tecla(k)      // (not while typing a Wi-Fi password)
    onAbriendo: { caja.forceActiveFocus(); dndOpciones = false; altoVista = 0; const v = ["sonido", "wifi", "bluetooth"].indexOf(Paneles.argumento) >= 0 ? Paneles.argumento : "inicio"
                  if (v === vista && v !== "inicio") conexion.abrir(v); vista = v
                  Red.refrescar(); Pantalla.buscarExternos(); Pantalla.releerBrillo(); Sistema.medirDisco(); panel.encendido = Sistema.encendido() }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) }
    readonly property bool inicio: vista === "inicio"
    Binding { target: Paneles; property: "sinNiveles"; value: panel.vista === "wifi" || panel.vista === "bluetooth" }

    Tarjeta { anchors.fill: parent }
    ColumnLayout {
        id: col
        x: 16; y: 16; width: parent.width - 32; spacing: Math.round(10 * Estilo.aire)

        // Header: user and session buttons
        RowLayout {
            visible: panel.inicio; Layout.fillWidth: true; spacing: 6
            // your picture (~/.face, the lock screen one) or, failing that, the look's kanji
            Item { implicitWidth: 38; implicitHeight: 38; Layout.rightMargin: 4
                Rectangle { anchors.fill: parent; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.acento; visible: foto.status !== Image.Ready }
                Texto { anchors.centerIn: parent; visible: foto.status !== Image.Ready; text: Sistema.kanji.slice(0, 1); font.pixelSize: Math.round(20 * Estilo.escala); font.bold: true; color: Paleta.sobreAcento }
                ClippingRectangle { anchors.fill: parent; radius: Math.round(12 * Estilo.radioPeq / 12); color: "transparent"; visible: foto.status === Image.Ready
                    Image { id: foto; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(76, 76); asynchronous: true; cache: false
                        source: Irokai.cara ? Irokai.url(Irokai.cara) : "" } } }
            ColumnLayout { spacing: 0; Layout.fillWidth: true
                Texto { text: Quickshell.env("USER") || Idioma.t("Ajustes rápidos"); font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                Texto { text: Idioma.t("Encendido ") + panel.encendido; font.pixelSize: Estilo.textoPeq; color: Paleta.suave; elide: Text.ElideRight; Layout.fillWidth: true } }
            Boton { icono: "󰒓"; onPulsado: Paneles.abrir("centro") }
            Boton { icono: "󰌾"; onPulsado: { Paneles.cerrar(); Sesion.bloquear() } }
            Boton { icono: "󰐥"; onPulsado: Paneles.abrir("sesion") }
        }

        // ── Connections and modes, two by two. An odd last one takes the whole row, so there's never a hole
        // (without Bluetooth the old left column was shorter than the right one)
        GridLayout {
            id: modos
            visible: panel.inicio; Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(10 * Estilo.aire); rowSpacing: columnSpacing
            readonly property int n: 2 + (Bluetooth.disponible ? 1 : 0) + (Escena.hyprland ? 1 : 0)
            Modo { icono: Red.icono; titulo: Red.tipo === "cable" || !Red.hayTarjeta ? Idioma.t("Red") : "Wi-Fi"; activo: Red.tipo !== "ninguna" || (Red.hayTarjeta && Red.wifiEncendido)
                estado: Red.conectando ? Idioma.t("Conectando…") : Red.tipo === "cable" ? Idioma.t("Cable") : Red.nombre || (Red.hayTarjeta && !Red.wifiEncendido ? Idioma.t("Apagado") : Idioma.t("Sin conectar"))
                conMas: true; onPulsado: Red.pulsar(); onMas: panel.vista = "wifi" }
            Modo { icono: "󰂯"; titulo: "Bluetooth"; activo: Bluetooth.encendido; visible: Bluetooth.disponible
                estado: Bluetooth.conectado ? Bluetooth.nombres : (Bluetooth.encendido ? Idioma.t("Encendido") : Idioma.t("Apagado"))
                conMas: true; onPulsado: Bluetooth.alternar(); onMas: panel.vista = "bluetooth" }
            Modo { icono: "󰂛"; titulo: Idioma.t("No molestar"); activo: Ajustes.a.noMolestar; conMas: true
                estado: Ajustes.a.noMolestar ? (Ajustes.a.noMolestarFin > 0 ? Idioma.t("Hasta ") + Reloj.horaDe(new Date(Ajustes.a.noMolestarFin)) : Idioma.t("Activado"))
                        : Notificaciones.lista.length === 1 ? Idioma.t("1 aviso") : Notificaciones.lista.length ? Notificaciones.lista.length + Idioma.t(" avisos") : Idioma.t("Apagado")
                onPulsado: { Ajustes.a.noMolestar = !Ajustes.a.noMolestar; Ajustes.a.noMolestarFin = 0 }
                Layout.columnSpan: !Escena.hyprland && modos.n % 2 ? 2 : 1      // (without "Mosaico" this one is the last)
                onMas: panel.dndOpciones = !panel.dndOpciones }
            Modo { icono: "󰕴"; titulo: Idioma.t("Mosaico auto"); activo: Ajustes.a.mosaico; visible: Escena.hyprland      // (it's a Hyprland rule)
                Layout.columnSpan: modos.n % 2 ? 2 : 1
                estado: Ajustes.a.mosaico ? Idioma.t("En cuadrícula") : Idioma.t("Ventanas libres")
                onPulsado: Ajustes.a.mosaico = !Ajustes.a.mosaico }   // (applied by servicios/Irokai.qml)
        }

        // Your buttons (Centre → Bar and dock → Quick settings), in full rows: 5 are 3 + 2, not 4 and one alone.
        // Do not disturb, for how long? (the arrow): the options appear IN PLACE of them. Adding a row
        // made the panel (with the bar at the bottom) rise 47 px and left "Cafeína" under the mouse
        Item {
            id: zonaBotones
            readonly property int hueco: Math.round(10 * Estilo.aire)
            readonly property var filas: Repartir.filas(panel.botones, 4)
            visible: panel.inicio && (filas.length > 0 || panel.dndOpciones); Layout.fillWidth: true
            implicitHeight: Math.max(1, filas.length) * 84 + (Math.max(1, filas.length) - 1) * hueco
            Column {
                width: parent.width; spacing: zonaBotones.hueco; visible: !panel.dndOpciones
                Repeater {
                    model: zonaBotones.filas
                    Row {
                        id: filaB
                        required property var modelData
                        width: parent.width; spacing: zonaBotones.hueco
                        Repeater { model: filaB.modelData; BotonRapido { width: (filaB.width - (filaB.modelData.length - 1) * filaB.spacing) / filaB.modelData.length } }
                    }
                }
            }
            ColumnLayout {
                anchors.fill: parent; spacing: 3; visible: panel.dndOpciones
                Repeater {
                    model: [[Idioma.t("1 hora"), 3600000], [Idioma.t("3 horas"), 3 * 3600000], [Idioma.t("Hasta mañana"), -1]]
                    Boton { required property var modelData; Layout.fillWidth: true; Layout.fillHeight: true; implicitHeight: 26; texto: modelData[0]
                        onPulsado: { Notificaciones.noMolestarDurante(modelData[1] < 0 ? Notificaciones.hastaManana() : modelData[1]); panel.dndOpciones = false } }
                }
            }
        }

        // What's playing (only with music)
        Reproductor { visible: panel.inicio && Musica.actual !== null; Layout.fillWidth: true }

        // Display and Sound, each in its own titled module (as on macOS)
        Modulo {
            visible: panel.inicio && (Pantalla.hayBrillo || Pantalla.tecladoMax > 0 || Pantalla.externos.length > 0); Layout.fillWidth: true
            titulo: Idioma.t("Pantalla")
            FilaNivel { visible: Pantalla.hayBrillo; Layout.fillWidth: true; icono: Pantalla.brillo > 0.5 ? "󰃠" : "󰃞"; valor: Pantalla.brillo
                onIconoPulsado: Pantalla.fijarBrillo(Pantalla.brillo > 0.5 ? 0.3 : 1); onMovido: (v) => Pantalla.fijarBrillo(Math.max(0.01, v)) }
            // external monitors (DDC/CI), if any
            Repeater {
                model: panel.inicio ? Pantalla.externos : []
                FilaNivel { required property var modelData; Layout.fillWidth: true; icono: "󰍹"; titulo: modelData.nombre; valor: modelData.brillo
                    onIconoPulsado: Pantalla.brilloExterno(modelData.bus, modelData.brillo > 0.5 ? 0.3 : 1); onMovido: (v) => Pantalla.brilloExterno(modelData.bus, v) }
            }
            // keyboard backlight: levels (as on macOS); click the icon = off/on
            FilaNivel { visible: Pantalla.tecladoMax > 0; Layout.fillWidth: true; icono: Pantalla.tecladoNivel > 0 ? "󰌌" : "󰥻"; activo: Pantalla.tecladoNivel > 0
                valor: Pantalla.tecladoMax ? Pantalla.tecladoNivel / Pantalla.tecladoMax : 0
                onIconoPulsado: Pantalla.alternarTeclado(); onMovido: (v) => Pantalla.luzTeclado(v * Pantalla.tecladoMax) }
        }
        Modulo {
            visible: panel.inicio; Layout.fillWidth: true
            titulo: Idioma.t("Sonido"); conMas: true; onMas: panel.vista = "sonido"
            Texto { visible: !Pipewire.defaultAudioSink; text: Idioma.t("No hay salida de sonido"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.leftMargin: 6 }
            FilaAudio { Layout.fillWidth: true; visible: !!nodo; nodo: Pipewire.defaultAudioSink }
            FilaAudio { Layout.fillWidth: true; visible: !!nodo; nodo: Pipewire.defaultAudioSource; micro: true }
        }

        // Battery (laptops) and disk: a figure and a thin bar; click = system monitor
        RowLayout {
            visible: panel.inicio && (Signos.hayBateria || Sistema.discoTotal > 0); Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Medida {
                visible: Signos.hayBateria
                readonly property var b: UPower.displayDevice
                icono: Signos.cargando ? "󰂄" : Signos.bateriaBaja ? "󰂃" : "󰁹"; mal: Signos.bateriaBaja
                titulo: Signos.bateriaPct + " %"; parte: Signos.bateriaPct / 100
                dato: { const s = !b ? 0 : Signos.cargando ? b.timeToFull : b.timeToEmpty
                        const t = s > 0 ? Idioma.duracion(Math.max(1, s / 60)) : ""
                        return Signos.cargando && !t ? Idioma.t("cargando") : t }
            }
            Medida {
                visible: Sistema.discoTotal > 0
                readonly property real libre: Sistema.discoLibre
                icono: "󰋊"; titulo: Idioma.t("Disco"); parte: Sistema.discoTotal > 0 ? Sistema.discoUsado / Sistema.discoTotal : 0
                mal: parte > 0.9
                dato: (libre >= 1e12 ? Idioma.decimal(libre / 1e12) + " TB" : Math.round(libre / 1e9) + " GB") + Idioma.t(" libres")
            }
        }

        // ── Wi-Fi, Bluetooth and sound lists ──
        VistaConexion { id: conexion; visible: !panel.inicio; Layout.fillWidth: true; onVolver: panel.vista = "inicio" }
    }

    // Card for a group of controls (the "modules" of the macOS Control Centre)
    component Modulo: Rectangle {
        id: mod
        property string titulo
        property bool conMas: false
        signal mas()
        default property alias filas: cuerpo.data
        radius: Math.round(18 * Estilo.radio / 18); color: Paleta.velo(0.07); border.width: 1; border.color: Paleta.velo(0.09)
        implicitHeight: cuerpo.implicitHeight + 24
        ColumnLayout {
            id: cuerpo; x: 10; y: 12; width: parent.width - 20; spacing: Math.round(8 * Estilo.aire)
            RowLayout { Layout.fillWidth: true; Layout.leftMargin: 6
                Texto { text: mod.titulo; font.weight: Font.DemiBold; font.pixelSize: Math.round(13 * Estilo.escala); Layout.fillWidth: true }
                Item { visible: mod.conMas; implicitWidth: 26; implicitHeight: 18
                    Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13 * Estilo.radioPeq / 12; color: zMas.containsMouse ? Paleta.velo(0.12) : "transparent" }
                    Icono { anchors.centerIn: parent; text: "󰅂"; tam: 14; color: Paleta.suave }
                    MouseArea { id: zMas; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mod.mas() } }
            }
        }
    }
    component Modo: Rectangle {
        id: md
        property alias icono: dentro.icono
        property alias titulo: dentro.titulo
        property alias estado: dentro.estado
        property alias activo: dentro.activo
        property alias conMas: dentro.conMas
        signal pulsado()
        signal mas()
        Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 58
        radius: Math.round(18 * Estilo.radio / 18); color: Paleta.velo(dentro.encima ? 0.11 : 0.07); border.width: 1; border.color: Paleta.velo(0.09)
        Behavior on color { ColorAnimation { duration: Estilo.rapido } }
        Mosaico { id: dentro; anchors.fill: parent; anchors.margins: 6; onPulsado: md.pulsado(); onMas: md.mas() }
    }
    component Medida: Item {
        id: me
        property string icono
        property string titulo
        property string dato
        property real parte: 0
        property bool mal: false
        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.leftMargin: 6; Layout.rightMargin: 6; implicitHeight: 28
        RowLayout { width: parent.width; spacing: 6
            Icono { text: me.icono; tam: 14; color: me.mal ? Paleta.error : Paleta.acento }
            Texto { text: me.titulo; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
            Texto { text: me.dato; font.pixelSize: Estilo.textoPeq; color: me.mal ? Paleta.error : Paleta.suave } }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 4; radius: 2; color: Paleta.velo(0.1)
            Rectangle { height: 4; radius: 2; width: Math.max(4, parent.width * Math.min(1, me.parte)); color: me.mal ? Paleta.error : Paleta.acento } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir("sistema") }
    }

    // Square buttons: catalogue (id → icon, name) and what each one does
    readonly property var catalogo: ({ luz: ["󰖔", Idioma.t("Luz nocturna")], cafeina: ["󰅶", Idioma.t("Cafeína")], juego: ["󰊗", Idioma.t("Modo juego")], ahorro: ["󰌪", Idioma.t("Ahorro")],
        captura: ["󰄀", Idioma.t("Captura")], fondos: ["󰸉", Idioma.t("Fondos")], grabar: ["󰑋", Idioma.t("Grabar")], tema: ["󰔎", Idioma.t("Claro/oscuro")], color: ["󰈊", Idioma.t("Cuentagotas")],
        portapapeles: ["󰅌", Idioma.t("Portapapeles")], widgets: ["󰕮", "Widgets"], look: ["󰏘", Idioma.t("Escritorios")], monitor: ["󰍛", Idioma.t("Monitor")], bloquear: ["󰌾", Idioma.t("Bloquear")], presentacion: ["󰐯", Idioma.t("Presentación")] })
    readonly property var botones: (Ajustes.a.rapidosBotones || []).filter(b => catalogo[b] !== undefined)
    function pulsar(b) {
        const sh = (c) => { Paneles.cerrar(); Quickshell.execDetached(["sh", "-c", "sleep 0.4; " + c]) }
        switch (b) {
        case "luz": Pantalla.alternarLuz(); break
        case "cafeina": Pantalla.cafeina = !Pantalla.cafeina; break
        case "juego": Irokai.ejecutar(["modo", "alternar-juego"]); break     // (the real mode decides, not the panel's copy)
        case "ahorro": Irokai.ejecutar(["modo", "alternar-ahorro"]); break
        case "captura": Captura.sinPanel(); break
        case "fondos": Paneles.abrir("fondos"); break
        case "grabar": Paneles.cerrar(); Irokai.ejecutar(["grabar"]); break
        case "tema": Irokai.ejecutar(["tema", "alternar"]); break
        case "color": Paneles.cerrar(); Irokai.ejecutar(["color"]); break
        case "portapapeles": Paneles.abrir("lanzador", ":"); break
        case "widgets": Paneles.cerrar(); Widgets_.editando = true; break
        case "look": Paneles.abrir("escritorios", ""); break
        case "monitor": Paneles.abrir("sistema"); break
        case "bloquear": Paneles.cerrar(); Sesion.bloquear(); break
        case "presentacion": Pantalla.presentar(!Pantalla.presentando); break
        }
    }
    component BotonRapido: Mosaico {
        required property string modelData
        forma: "cuadro"; icono: panel.catalogo[modelData][0]; titulo: panel.catalogo[modelData][1]
        activo: modelData === "luz" ? Pantalla.nocheAhora : modelData === "cafeina" ? Pantalla.cafeina
              : modelData === "juego" ? Irokai.modo === "juego" : modelData === "ahorro" ? Irokai.modo === "ahorro"
              : modelData === "presentacion" ? Pantalla.presentando : false
        onPulsado: panel.pulsar(modelData)
    }
}
