import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../../servicios/Teclas.js" as Teclas

// Floating indicator when volume, microphone, brightness or keyboard backlight change (bottom, on the focused display)
// Faces (osdCara): "pildora" (icon and bar in a capsule), "columna" (30×150 vertical bars against the edge, one
// for volume and one for brightness, with the icon at the tip of the fill, like "Riel"; our own code),
// "etiqueta" (a 180 px capsule with the Material icon, the name and the number above a thin bar, like "Grupos") or
// "deslizador" (a 264×60 box in the background colour with the icon and a knob slider, no number, like "Pastillas")
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    // Where it appears (Centre → Notifications and volume)
    readonly property string pos: Ajustes.a.osdPosicion
    // (the column only has volume and brightness: the keyboard layout, the charger or the microphone come out in the pill; it used
    // to show the volume bar for them, which had not changed)
    readonly property bool columna: Ajustes.a.osdCara === "columna" && texto === "" && niveles.indexOf(icono) >= 0
    readonly property bool lado: pos === "izquierda" || pos === "derecha"
    // the column sits against the edge (or the frame, if there is one); the ears stick out above and below the card
    readonly property int pegue: Ajustes.a.marcoPantalla ? Ajustes.a.marcoGrosor : 0
    readonly property real r: Math.round(Estilo.radio * 1.45)
    readonly property int barras: Pantalla.hayBrillo ? 2 : 1
    readonly property bool etiqueta: Ajustes.a.osdCara === "etiqueta"
    readonly property bool deslizador: Ajustes.a.osdCara === "deslizador"
    // the incoming Nerd Font icon → its name and Material icon (for the "etiqueta" face)
    readonly property var nombres: ({ "󰃠": [Idioma.t("Brillo"), "light_mode"], "󰕾": [Idioma.t("Volumen"), "volume_up"], "󰖀": [Idioma.t("Volumen"), "volume_down"], "󰕿": [Idioma.t("Volumen"), "volume_mute"], "󰝟": [Idioma.t("Volumen"), "volume_off"],
        "󰍬": [Idioma.t("Micrófono"), "mic"], "󰍭": [Idioma.t("Micrófono"), "mic_off"], "󰌌": [Idioma.t("Teclado"), "keyboard"], "󰥻": [Idioma.t("Teclado"), "keyboard_off"],
        "󰁹": [Idioma.t("Batería"), "battery_full"], "󰂄": [Idioma.t("Batería"), "battery_charging_full"] })
    anchors { bottom: pos === "abajo"; top: pos === "arriba"; left: pos === "izquierda"; right: pos === "derecha" }
    // what is already on its edge: the column and the slider came out right on top of the dock, and on a side bar
    readonly property int ocupado: (Ajustes.a.dockVisible && Ajustes.a.dockPosicion === pos ? Ajustes.a.dockTam + Ajustes.a.dockMargen + 28 : 0)
        + (Ajustes.a.barraPosicion === pos && !Ajustes.a.barraAutoOcultar && !(etiqueta && pos === "arriba") ? Ajustes.a.barraAlto + (lado ? 20 : 10) : 0)      // (the side bar is 10 px thicker than its setting)
    margins { bottom: Math.max(ocupado, columna ? pegue : deslizador ? 24 : 120); top: Math.max(ocupado, columna ? pegue : etiqueta ? (Ajustes.a.barraPosicion === "arriba" ? Ajustes.a.barraAlto : 0) : 80)
        left: Math.max(ocupado, columna ? pegue : 30); right: Math.max(ocupado, columna ? pegue : 30) }
    implicitWidth: columna ? (lado ? 58 : barras * 150 + (barras - 1) * 12 + 28 + 2 * r) : etiqueta ? 180 + 20 : deslizador ? 264 + 20 : 300
    implicitHeight: columna ? (lado ? barras * 150 + (barras - 1) * 12 + 28 + 2 * r : 58) : etiqueta ? 50 + 20 : deslizador ? 60 + 20 : 56
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-osd"
    mask: Region {}
    visible: (mostrar || caja.opacity > 0) && Escena.focusedMonitor && Escena.focusedMonitor.name === modelData.name

    property bool mostrar: false
    // the four faces peek out from their edge (three of them only faded in)
    property real fuera: mostrar ? 0 : 1
    Behavior on fuera { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
    component Asoma: Translate {
        x: ventana.fuera * 22 * (Ajustes.a.osdPosicion === "derecha" ? 1 : Ajustes.a.osdPosicion === "izquierda" ? -1 : 0)
        y: ventana.fuera * 22 * (Ajustes.a.osdPosicion === "abajo" ? 1 : Ajustes.a.osdPosicion === "arriba" ? -1 : 0) }
    property string icono: "󰕾"
    property real valor: 0
    property bool listo: false
    property string texto: ""      // instead of the bar: a text (the keyboard layout)
    function icoVolumen(a) { return a.muted ? "󰝟" : a.volume > 0.5 ? "󰕾" : a.volume > 0 ? "󰖀" : "󰕿" }
    readonly property var niveles: ["󰃠", "󰕾", "󰖀", "󰕿", "󰝟"]     // brightness and volume
    function yaSeVe(i) { return Paneles.nivelesALaVista && (niveles.indexOf(i) >= 0 || Ajustes.a.rapidosCara === "panel" && (i === "󰌌" || i === "󰥻")) }   // (only that face has the keyboard's)
    function ver(i, v) { if (!listo || !Ajustes.a.osdActivo || yaSeVe(i)) return; icono = i; valor = v; texto = ""; mostrar = true; ocultar.restart() }
    function verTexto(i, t) { if (!listo || !Ajustes.a.osdActivo) return; icono = i; texto = t; mostrar = true; ocultar.restart() }
    // keyboard layout change (Super+Space, the bar piece…): "ES", "US"…
    Connections { target: Escena; function onRawEvent(e) {
        if (e.name !== "activelayout") return
        // "English (US)" → "Inglés (US)": language and variant (it used to say just "US")
        const n = Teclas.partes(e.data.split(",").slice(1).join(","))
        ventana.verTexto("󰌌", (({ Spanish: Idioma.t("Español"), English: Idioma.t("Inglés"), French: Idioma.t("Francés"), German: Idioma.t("Alemán"), Italian: Idioma.t("Italiano"), Portuguese: Idioma.t("Portugués"), Japanese: Idioma.t("Japonés") })[n.lengua] || n.lengua) + (n.variante ? " (" + n.variante + ")" : ""))
    } }
    Timer { id: ocultar; interval: Ajustes.a.osdDuracion; onTriggered: ventana.mostrar = false }
    // for tests (dev/): "qs ipc call osd probar" (in servicios/Pantalla.qml: there's one OSD per display, and an
    // IpcHandler here was picked up by just one copy, sometimes the unfocused display's, and nothing showed)
    Connections { target: Pantalla; function onOsdPrueba() { ventana.listo = true; ventana.ver("󰕾", 0.5) } }
    Timer { interval: 1500; running: true; onTriggered: ventana.listo = true }   // doesn't pop up at startup

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { const a = Pipewire.defaultAudioSink.audio; ventana.ver(ventana.icoVolumen(a), a.volume) }
        function onMutedChanged() { const a = Pipewire.defaultAudioSink.audio; ventana.ver(ventana.icoVolumen(a), a.muted ? 0 : a.volume) }
    }
    Connections {
        target: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
        function onMutedChanged() { const a = Pipewire.defaultAudioSource.audio; ventana.ver(a.muted ? "󰍭" : "󰍬", a.muted ? 0 : a.volume) }
    }
    // charger plugged / unplugged (laptops only): "Cargando · 54 %" or "Con batería · 54 %"
    Connections { target: UPower; function onOnBatteryChanged() {
        const d = UPower.displayDevice; if (!d || !d.isLaptopBattery || !d.isPresent) return
        ventana.verTexto(UPower.onBattery ? "󰁹" : "󰂄", (UPower.onBattery ? Idioma.t("Con batería · ") : Idioma.t("Cargando · ")) + Math.round(d.percentage * 100) + " %") } }
    Connections { target: Pantalla; function onBrilloChanged() { ventana.ver("󰃠", Pantalla.brillo) } }
    Connections { target: Pantalla; function onTecladoNivelChanged() { if (Pantalla.tecladoMax > 0) ventana.ver(Pantalla.tecladoNivel > 0 ? "󰌌" : "󰥻", Pantalla.tecladoNivel / Pantalla.tecladoMax) } }

    // ── column ("Riel"): one bar filled by value, the icon at the tip of the fill
    component Barra: Item {
        property real valor: 0
        property string icono: ""
        readonly property bool vertical: ventana.lado
        width: vertical ? 30 : 150; height: vertical ? 150 : 30
        Rectangle { anchors.fill: parent; radius: Math.round(15 * Estilo.radio / 18); color: Paleta.capaAlta }
        Rectangle {
            readonly property real v: Math.max(0, Math.min(1, parent.valor))
            radius: Math.round(15 * Estilo.radio / 18); color: parent.valor > 1.001 ? Paleta.error : Paleta.acento
            width: parent.vertical ? parent.width : Math.max(30, parent.width * v)
            height: parent.vertical ? Math.max(30, parent.height * v) : parent.height
            anchors.bottom: parent.bottom; anchors.left: parent.left
            Behavior on width { NumberAnimation { duration: Estilo.rapido } }
            Behavior on height { NumberAnimation { duration: Estilo.rapido } }
            IconoM { anchors.horizontalCenter: parent.vertical ? parent.horizontalCenter : undefined; anchors.right: parent.vertical ? undefined : parent.right
                anchors.rightMargin: 6; anchors.top: parent.vertical ? parent.top : undefined; anchors.topMargin: 6
                anchors.verticalCenter: parent.vertical ? undefined : parent.verticalCenter
                text: parent.parent.icono; tam: 18; relleno: true; color: Paleta.sobreAcento }
        }
    }
    readonly property var salida: Pipewire.defaultAudioSink
    Item {
        anchors.fill: parent; visible: ventana.columna
        opacity: ventana.mostrar ? 1 : 0; transform: Asoma {}
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        Tarjeta {
            x: ventana.lado ? 0 : ventana.r; y: ventana.lado ? ventana.r : 0
            width: ventana.lado ? parent.width : parent.width - 2 * ventana.r; height: ventana.lado ? parent.height - 2 * ventana.r : parent.height
            pegada: ventana.ocupado > 0 ? "" : ventana.pos; sombra: false
            Grid {
                anchors.centerIn: parent; spacing: 12; columns: ventana.lado ? 1 : 2     // (columns only: changing rows and columns at once went through 1×1 and warned "more visible items")
                Barra { valor: ventana.salida && !ventana.salida.audio.muted ? ventana.salida.audio.volume : 0
                    icono: Signos.volumen(ventana.salida) }
                Barra { visible: Pantalla.hayBrillo; valor: Pantalla.brillo; icono: "light_mode" }
            }
        }
    }

    // ── label ("Grupos"): capsule in the background colour with 10 px of air for the shadow
    Item {
        id: osdEt
        anchors.fill: parent; visible: ventana.etiqueta
        opacity: ventana.mostrar ? 1 : 0; transform: Asoma {}
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        readonly property var n: ventana.nombres[ventana.icono] || ["", "tune"]
        Rectangle {
            anchors.fill: parent; anchors.margins: 10; radius: height / 2; color: Paleta.fondo
            border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.3)
            IconoM { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 30; text: osdEt.n[1]; tam: 22; color: Paleta.texto }
            Column {
                x: 52; width: parent.width - 52 - 16; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                Item { width: parent.width; height: 16
                    Text { x: 3; text: ventana.texto !== "" ? ventana.texto : osdEt.n[0]; font.family: Estilo.fuente; font.pixelSize: Math.round(14 * Estilo.escala); color: Paleta.texto
                        width: parent.width - 30; elide: Text.ElideRight }
                    Text { anchors.right: parent.right; anchors.rightMargin: 3; visible: ventana.texto === ""; text: Math.round(ventana.valor * 100); font.family: Estilo.fuente; font.pixelSize: Math.round(14 * Estilo.escala); color: Paleta.texto } }
                Rectangle { visible: ventana.texto === ""; width: parent.width; height: 6; radius: 3; color: Paleta.secundarioCaja
                    Rectangle { width: Math.max(6, parent.width * Math.min(1, ventana.valor)); height: parent.height; radius: 3
                        color: ventana.valor > 1.001 ? Paleta.error : Paleta.acento
                        Behavior on width { NumberAnimation { duration: Estilo.rapido } } } }
            }
        }
    }

    // ── slider ("Pastillas"): background box, icon and a track with a knob; no number
    Item {
        id: osdDes
        anchors.fill: parent; visible: ventana.deslizador
        opacity: ventana.mostrar ? 1 : 0; transform: Asoma {}
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        readonly property var n: ventana.nombres[ventana.icono] || ["", "tune"]
        Rectangle {
            anchors.fill: parent; anchors.margins: 10; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.fondo
            border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.3)
            IconoM { id: icoDes; x: 18; anchors.verticalCenter: parent.verticalCenter; text: osdDes.n[1]; tam: 22; color: Paleta.texto }
            Text { visible: ventana.texto !== ""; anchors.left: icoDes.right; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right; anchors.rightMargin: 18; elide: Text.ElideRight
                text: ventana.texto; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); color: Paleta.texto }
            Item {
                id: pistaDes
                visible: ventana.texto === ""
                anchors { left: icoDes.right; leftMargin: 16; right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                height: 18
                readonly property real v: Math.max(0, Math.min(1, ventana.valor))
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Paleta.capaAlta }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * pistaDes.v; height: 6; radius: 3
                    color: ventana.valor > 1.001 ? Paleta.error : Paleta.acento
                    Behavior on width { NumberAnimation { duration: Estilo.rapido } } }
                Rectangle { x: parent.width * pistaDes.v - width / 2; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: Math.round(8 * Estilo.radioPeq / 12)
                    color: ventana.valor > 1.001 ? Paleta.error : Paleta.acento
                    Behavior on x { NumberAnimation { duration: Estilo.rapido } } }
            }
        }
    }

    Tarjeta {
        id: caja
        visible: !ventana.columna && !ventana.etiqueta && !ventana.deslizador
        anchors.fill: parent
        opacity: ventana.mostrar ? 1 : 0; transform: Asoma {}
        scale: ventana.mostrar ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
        Row {
            anchors.centerIn: parent; spacing: 14
            Icono { width: 22; horizontalAlignment: Text.AlignHCenter; text: ventana.icono; tam: 20; color: Paleta.neon; anchors.verticalCenter: parent.verticalCenter }
            Texto { visible: ventana.texto !== ""; text: ventana.texto; width: 180 + 14 + 34; elide: Text.ElideRight; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                visible: ventana.texto === ""
                width: 180; height: 8; radius: Math.round(4 * Estilo.radioPeq / 12); color: Paleta.capaAlta; anchors.verticalCenter: parent.verticalCenter
                Rectangle { width: parent.width * Math.min(1, ventana.valor); height: parent.height; radius: Math.round(4 * Estilo.radioPeq / 12)
                    color: ventana.valor > 1.001 ? Paleta.error : Paleta.neon      // above 100 % (sound may distort)
                    Behavior on width { NumberAnimation { duration: Estilo.rapido } } }
            }
            Texto { visible: ventana.texto === ""; text: Math.round(ventana.valor * 100); width: 34; horizontalAlignment: Text.AlignRight; color: ventana.valor > 1.001 ? Paleta.error : Paleta.texto; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
