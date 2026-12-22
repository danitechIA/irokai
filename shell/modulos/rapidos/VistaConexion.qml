import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Choosing a network, a Bluetooth device or a sound output. Lives inside the regular quick settings and, for every other
// shape (island, side, cards) and for the bars, in a panel of its own (Conexiones.qml): those had buttons for this that
// led nowhere, so with them there was no way to join another Wi-Fi.
ColumnLayout {
    id: raiz
    property string vista: ""           // wifi | bluetooth | sonido
    property string pideClave: ""       // the network whose password is being asked for
    property bool todas: false          // every Wi-Fi network, not just the first 8
    signal volver()
    spacing: 6
    onVistaChanged: preparar()
    function abrir(v) { if (vista === v) preparar(); else vista = v }
    function preparar() {
        pideClave = ""; campo.text = ""; todas = false
        if (vista === "wifi") { Red.fallo = ""; Red.refrescar(); Red.escanear() }
        if (vista === "sonido" && !eq.running) eq.running = true
        // stop looking for devices on leaving (scanning drains the battery and makes Bluetooth sound stutter)
        if (vista !== "bluetooth") dejarDeBuscar()
    }
    function dejarDeBuscar() { if (Bluetooth.adaptador && Bluetooth.adaptador.discovering) Bluetooth.adaptador.discovering = false }

    // EasyEffects presets ("irokai ecualizador"): read when the sound view opens; without EasyEffects, empty list
    property var perfilesEq: []
    property string perfilEq: ""        // the last one chosen from here
    Process { id: eq; command: [Irokai.bin, "ecualizador", "lista"]
        stdout: StdioCollector { onStreamFinished: raiz.perfilesEq = text.split("\n").filter(x => x) } }
    // the password didn't work: ask for it again instead of silently leaving the list as it was
    Connections { target: Red; function onFalloChanged() {
        const r = Red.redes.find(x => x.ssid === Red.fallo); if (r && r.segura && raiz.visible) raiz.pedir(r.ssid) } }
    function pedir(ssid) { pideClave = ssid; campo.text = ""; ver.vista = false; campo.forceActiveFocus() }
    function nombreNodo(n) { return n.description || n.nickname || n.name }

    component Apartado: Texto { color: Paleta.suave; font.pixelSize: Estilo.textoPeq; font.weight: Font.DemiBold; Layout.topMargin: 8; Layout.leftMargin: 2 }
    component Cabecera: RowLayout {
        property string titulo
        default property alias extra: hueco.data
        Layout.fillWidth: true; Layout.bottomMargin: 4; spacing: Math.round(10 * Estilo.aire)
        Boton { icono: "󰁍"; onPulsado: raiz.volver() }
        Texto { text: parent.titulo; font.pixelSize: Estilo.textoGrande; font.weight: Estilo.pesoTitulos; Layout.fillWidth: true }
        Row { id: hueco; spacing: Math.round(8 * Estilo.aire) }
    }

    // ── Sound: volume, output, microphone and each app ──
    PwObjectTracker { objects: raiz.vista !== "sonido" ? [] : [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(Sonido.salidas, Sonido.micros).filter(n => n) }
    ColumnLayout {
        visible: raiz.vista === "sonido"; Layout.fillWidth: true; spacing: 6
        Cabecera { titulo: Idioma.t("Sonido") }
        FilaAudio { Layout.fillWidth: true; visible: !!nodo; nodo: Pipewire.defaultAudioSink }
        FilaAudio { Layout.fillWidth: true; visible: !!nodo; nodo: Pipewire.defaultAudioSource; micro: true }
        Texto { visible: !Pipewire.defaultAudioSink; text: salidas.count > 0 ? Idioma.t("Elige por dónde suena") : Idioma.t("No hay salida de sonido"); color: Paleta.suave; Layout.leftMargin: 2 }
        Apartado { text: Idioma.t("Salida"); visible: salidas.count > 0 }
        Repeater {
            id: salidas
            // (ScriptModel everywhere here: a plain list rebuilt every row on each scan or new app, under the mouse or mid-drag)
            model: ScriptModel { values: Sonido.salidas }
            FilaLista { required property var modelData; Layout.fillWidth: true; icono: Sonido.iconoSalida(modelData)
                titulo: raiz.nombreNodo(modelData); activo: Pipewire.defaultAudioSink === modelData
                // (wpctl: setting only preferredDefaultAudioSink never reached PipeWire and the output didn't change)
                onPulsado: { Pipewire.preferredDefaultAudioSink = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]) } }
        }
        // microphones (pick which one to use)
        Apartado { text: Idioma.t("Entrada"); visible: micros.count > 0 }
        Repeater {
            id: micros
            model: ScriptModel { values: Sonido.micros }
            FilaLista { required property var modelData; Layout.fillWidth: true; icono: "󰍬"
                titulo: raiz.nombreNodo(modelData); activo: Pipewire.defaultAudioSource === modelData
                onPulsado: { Pipewire.preferredDefaultAudioSource = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]) } }
        }
        Apartado { text: "Apps" }
        Repeater {
            id: apps
            model: ScriptModel { values: Sonido.apps.slice(0, 8) }
            FilaAudio { required property var modelData; Layout.fillWidth: true; nodo: modelData; titulo: Sonido.nombre(modelData); imagen: Sonido.icono(modelData) }
        }
        Texto { visible: apps.count === 0; text: Idioma.t("Ninguna app está sonando"); color: Paleta.suave; Layout.leftMargin: 2 }
        Apartado { text: Idioma.t("Ecualizador (EasyEffects)"); visible: raiz.perfilesEq.length > 0 }
        Flow {
            Layout.fillWidth: true; spacing: 6; visible: raiz.perfilesEq.length > 0
            Repeater {
                model: raiz.perfilesEq
                Boton { required property string modelData; texto: modelData; implicitHeight: 30; activo: raiz.perfilEq === modelData
                    onPulsado: { raiz.perfilEq = modelData; Irokai.ejecutar(["ecualizador", modelData]) } }
            }
        }
    }

    // ── Wi-Fi ──
    ColumnLayout {
        visible: raiz.vista === "wifi"; Layout.fillWidth: true; spacing: 6
        Cabecera { titulo: "Wi-Fi"
            Boton { visible: Red.wifiEncendido && Red.hayTarjeta; icono: "󰑐"; onPulsado: Red.escanear() }
            Interruptor { anchors.verticalCenter: parent.verticalCenter; visible: Red.hayTarjeta; marcado: Red.wifiEncendido; onCambiado: (v) => { if (v !== Red.wifiEncendido) Red.alternarWifi() } } }
        FilaLista { visible: Red.tipo === "cable"; Layout.fillWidth: true; icono: "󰈀"; activo: true; titulo: Red.nombre || Idioma.t("Cable"); estado: Idioma.t("Conectado por cable") }
        // the password: which network it is for, a button to see it, and a way out (Esc or ✕)
        Rectangle {
            visible: raiz.pideClave !== ""; Layout.fillWidth: true; implicitHeight: colClave.implicitHeight + 24
            radius: Estilo.radioPeq; color: Paleta.velo(0.08); border.width: 1; border.color: Paleta.alfa(Red.fallo === raiz.pideClave ? Paleta.error : Paleta.acento, 0.5)
            ColumnLayout {
                id: colClave; x: 12; y: 12; width: parent.width - 24; spacing: Math.round(8 * Estilo.aire)
                Texto { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: Estilo.textoPeq
                    color: Red.fallo === raiz.pideClave ? Paleta.error : Paleta.texto
                    text: (Red.fallo === raiz.pideClave ? Idioma.t("No se pudo conectar. Revisa la clave de ") : Idioma.t("Clave de ")) + raiz.pideClave }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Rectangle { Layout.fillWidth: true; implicitHeight: 34; radius: Estilo.radioPeq; color: Paleta.capaAlta; clip: true
                        TextInput { id: campo; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                            color: Paleta.texto; selectionColor: Paleta.acento; font.family: Estilo.fuente; font.pixelSize: Math.round(14 * Estilo.escala)
                            echoMode: ver.vista ? TextInput.Normal : TextInput.Password
                            Keys.onEscapePressed: (e) => { raiz.pideClave = ""; e.accepted = true }
                            onAccepted: { if (text.length < 8) return; const s = raiz.pideClave, c = text; raiz.pideClave = ""; text = ""; Red.conectar(s, c) } } }   // (WPA keys have 8 characters or more)
                    Boton { id: ver; property bool vista: false; icono: vista ? "󰈉" : "󰈈"; onPulsado: vista = !vista }
                    Boton { icono: "󰄬"; activo: campo.text.length >= 8; onPulsado: campo.accepted() }
                    Boton { icono: "󰅖"; onPulsado: raiz.pideClave = "" }
                }
            }
        }
        Repeater {
            // only the names: a row that moves AND changes at once kept its old data (the network you had just joined said "Guardada")
            model: ScriptModel { values: Red.wifiEncendido ? Red.redes.slice(0, raiz.todas ? 24 : 8).map(r => r.ssid) : [] }
            FilaLista {
                required property string modelData
                readonly property var red: Red.redes.find(r => r.ssid === modelData) || ({ ssid: modelData, senal: 0, segura: true, activa: false })
                readonly property bool conocida: Red.conocidas.indexOf(red.ssid) >= 0
                Layout.fillWidth: true; activo: red.activa
                icono: ["󰤯","󰤟","󰤢","󰤥","󰤨"][Math.min(4, Math.floor(red.senal / 20))]
                titulo: red.ssid; marca: red.segura && !red.activa ? "󰌾" : ""
                estado: Red.conectando === red.ssid ? Idioma.t("Conectando…") : red.activa ? Idioma.t("Conectado") : conocida ? Idioma.t("Guardada") : ""
                accion: red.activa ? Idioma.t("Desconectar") : ""
                onAccionado: Red.desconectar()
                olvidable: conocida && !red.activa; onOlvidado: Red.olvidar(red.ssid)
                // a network you already joined once doesn't ask for its password again
                onPulsado: { if (red.activa || Red.conectando) return; if (red.segura && !conocida) raiz.pedir(red.ssid); else Red.conectar(red.ssid, "") }
            }
        }
        Boton { visible: Red.wifiEncendido && Red.redes.length > 8; Layout.alignment: Qt.AlignHCenter; implicitHeight: 30
            texto: raiz.todas ? Idioma.t("Ver menos") : Idioma.t("Ver más redes") + " (" + (Math.min(24, Red.redes.length) - 8) + ")"; onPulsado: raiz.todas = !raiz.todas }
        Texto { visible: Red.redes.length === 0 || !Red.wifiEncendido; color: Paleta.suave; Layout.margins: 6; Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: !Red.hayTarjeta ? Idioma.t("Este equipo no tiene Wi-Fi") : !Red.wifiEncendido ? Idioma.t("El Wi-Fi está apagado") : Red.escaneado ? Idioma.t("No se ve ninguna red Wi-Fi") : Idioma.t("Buscando redes…") }
        // VPN (WireGuard, OpenVPN… NetworkManager's): only if there's one
        Apartado { visible: Red.vpns.length > 0; text: "VPN" }
        Repeater {
            model: ScriptModel { values: Red.vpns.map(v => v.nombre) }
            FilaLista { required property string modelData;
                readonly property var vpn: Red.vpns.find(v => v.nombre === modelData) || ({ nombre: modelData, tipo: "", activa: false })
                Layout.fillWidth: true; activo: vpn.activa
                icono: vpn.activa ? "󰦝" : "󰦞"; titulo: vpn.nombre; 
                estado: Red.vpnEnCurso === vpn.nombre ? (vpn.activa ? Idioma.t("Desconectando…") : Idioma.t("Conectando…")) : vpn.tipo + (vpn.activa ? Idioma.t(" · conectada") : "")
                onPulsado: Red.alternarVpn(vpn) }
        }
    }

    // ── Bluetooth ──
    ColumnLayout {
        visible: raiz.vista === "bluetooth"; Layout.fillWidth: true; spacing: 6
        Cabecera { titulo: "Bluetooth"
            Boton { icono: Bluetooth.adaptador && Bluetooth.adaptador.discovering ? "󰓛" : "󰑐"
                visible: Bluetooth.encendido
                onPulsado: if (Bluetooth.adaptador) Bluetooth.adaptador.discovering = !Bluetooth.adaptador.discovering }
            Interruptor { anchors.verticalCenter: parent.verticalCenter; visible: Bluetooth.disponible; marcado: Bluetooth.encendido; onCambiado: (v) => { if (v !== Bluetooth.encendido) Bluetooth.alternar() } } }
        Repeater {
            id: aparatos
            // without the nameless ones (a scan listed dozens of "68-FC-46-40-BD-99"), except yours; 10 at most
            model: ScriptModel { values: Bluetooth.dispositivos.filter(d => d.name && (d.paired || d.connected || !/^([0-9a-f]{2}[-:]){5}[0-9a-f]{2}$/i.test(d.name)))
                       .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).slice(0, 10) }   // (without the name they swapped places by themselves)
            FilaLista { required property var modelData; Layout.fillWidth: true; activo: modelData.connected
                icono: Bluetooth.icono(modelData)
                titulo: modelData.name
                readonly property bool yendo: Bluetooth.enCurso === modelData
                estado: yendo ? (modelData.paired ? Idioma.t("Conectando…") : Idioma.t("Emparejando…"))
                    : !modelData.connected && Bluetooth.fallo === modelData.address ? (modelData.paired ? Idioma.t("No se pudo conectar. ¿Está encendido y cerca?") : Idioma.t("No se pudo: ponlo en modo emparejamiento"))
                    : (modelData.connected ? Idioma.t("Conectado") : modelData.paired ? Idioma.t("Emparejado") : Idioma.t("Nuevo · pulsa para emparejarlo")) + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + " %" : "")
                accion: modelData.connected ? Idioma.t("Desconectar") : ""
                onAccionado: modelData.disconnect()
                olvidable: modelData.paired && !modelData.connected; onOlvidado: Bluetooth.olvidar(modelData)
                onPulsado: Bluetooth.conectar(modelData) }
        }
        Texto { visible: aparatos.count === 0; color: Paleta.suave; Layout.margins: 6; Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: !Bluetooth.disponible ? Idioma.t("Este equipo no tiene Bluetooth") : !Bluetooth.encendido ? Idioma.t("El Bluetooth está apagado")
                : Bluetooth.adaptador.discovering ? Idioma.t("Buscando dispositivos…") : Idioma.t("Pulsa buscar para ver dispositivos") }
    }
}
