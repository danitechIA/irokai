import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Aviso flotante al cambiar volumen, micrófono, brillo o luz del teclado (abajo, en la pantalla enfocada)
// Caras (osdCara): «pildora» (icono y barra en una cápsula) o «columna» (barras verticales de 30×150 pegadas al borde, una
// para el volumen y otra para el brillo, con el icono en la punta del relleno, como el de «Riel»; código propio) o
// «etiqueta» (cápsula de 180 px con el icono Material, el nombre y la cifra encima de una barra fina, como la de «Grupos») o
// «deslizador» (caja de 264×60 del color del fondo con el icono y un deslizador de bola, sin cifra, como la de «Pastillas»)
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    // Dónde sale (Centro → Avisos y volumen)
    readonly property string pos: Ajustes.a.osdPosicion
    readonly property bool columna: Ajustes.a.osdCara === "columna"
    readonly property bool lado: pos === "izquierda" || pos === "derecha"
    // la columna va pegada al borde (al marco si lo hay); las orejas sobresalen arriba y abajo de la tarjeta
    readonly property int pegue: Ajustes.a.marcoPantalla ? Ajustes.a.marcoGrosor : 0
    readonly property real r: Math.round(Estilo.radio * 1.45)
    readonly property int barras: Pantalla.hayBrillo ? 2 : 1
    readonly property bool etiqueta: Ajustes.a.osdCara === "etiqueta"
    readonly property bool deslizador: Ajustes.a.osdCara === "deslizador"
    // el icono de Nerd Font que llega → su nombre y su icono Material (para la cara «etiqueta»)
    readonly property var nombres: ({ "󰃠": ["Brillo", "light_mode"], "󰕾": ["Volumen", "volume_up"], "󰝟": ["Volumen", "volume_off"],
        "󰍬": ["Micrófono", "mic"], "󰍭": ["Micrófono", "mic_off"], "󰌌": ["Teclado", "keyboard"], "󰥻": ["Teclado", "keyboard_off"],
        "󰁹": ["Batería", "battery_full"], "󰂄": ["Batería", "battery_charging_full"] })
    anchors { bottom: pos === "abajo"; top: pos === "arriba"; left: pos === "izquierda"; right: pos === "derecha" }
    margins { bottom: columna ? pegue : deslizador ? 24 : 120; top: columna ? pegue : etiqueta ? (Ajustes.a.barraPosicion === "arriba" ? Ajustes.a.barraAlto : 0) : 80; left: columna ? pegue : 30; right: columna ? pegue : 30 }
    implicitWidth: columna ? (lado ? 58 : barras * 150 + (barras - 1) * 12 + 28 + 2 * r) : etiqueta ? 180 + 20 : deslizador ? 264 + 20 : 300
    implicitHeight: columna ? (lado ? barras * 150 + (barras - 1) * 12 + 28 + 2 * r : 58) : etiqueta ? 50 + 20 : deslizador ? 60 + 20 : 56
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-osd"
    mask: Region {}
    visible: (mostrar || caja.opacity > 0) && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === modelData.name

    property bool mostrar: false
    property string icono: "󰕾"
    property real valor: 0
    property bool listo: false
    property string texto: ""      // en vez de la barra: un texto (la distribución del teclado)
    function ver(i, v) { if (!listo || !Ajustes.a.osdActivo) return; icono = i; valor = v; texto = ""; mostrar = true; ocultar.restart() }
    function verTexto(i, t) { if (!listo || !Ajustes.a.osdActivo) return; icono = i; texto = t; mostrar = true; ocultar.restart() }
    // cambio de distribución del teclado (Super+Espacio, la pieza de la barra…): «ES», «US»…
    Connections { target: Hyprland; function onRawEvent(e) {
        if (e.name !== "activelayout") return
        const n = e.data.split(",").slice(1).join(","); const m = n.match(/\(([^)]+)\)/); const t = m ? m[1] : n
        ventana.verTexto("󰌌", ({ Spanish: "Español", English: "Inglés", French: "Francés", German: "Alemán", Italian: "Italiano", Portuguese: "Portugués", Japanese: "Japonés" })[t.split(" ")[0]] || t)
    } }
    Timer { id: ocultar; interval: Ajustes.a.osdDuracion; onTriggered: ventana.mostrar = false }
    // para las pruebas (dev/): «qs ipc call osd probar» (en servicios/Pantalla.qml: hay un aviso por pantalla y un
    // IpcHandler aquí lo cogía una sola copia, a veces la de la pantalla sin foco, y no salía nada)
    Connections { target: Pantalla; function onOsdPrueba() { ventana.listo = true; ventana.ver("󰕾", 0.5) } }
    Timer { interval: 1500; running: true; onTriggered: ventana.listo = true }   // al arrancar no salta

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { const a = Pipewire.defaultAudioSink.audio; ventana.ver(a.muted ? "󰝟" : "󰕾", a.volume) }
        function onMutedChanged() { const a = Pipewire.defaultAudioSink.audio; ventana.ver(a.muted ? "󰝟" : "󰕾", a.muted ? 0 : a.volume) }
    }
    Connections {
        target: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
        function onMutedChanged() { const a = Pipewire.defaultAudioSource.audio; ventana.ver(a.muted ? "󰍭" : "󰍬", a.muted ? 0 : a.volume) }
    }
    // cargador enchufado / quitado (solo portátiles): «Cargando · 54 %» o «Con batería · 54 %»
    Connections { target: UPower; function onOnBatteryChanged() {
        const d = UPower.displayDevice; if (!d || !d.isLaptopBattery || !d.isPresent) return
        ventana.verTexto(UPower.onBattery ? "󰁹" : "󰂄", (UPower.onBattery ? "Con batería · " : "Cargando · ") + Math.round(d.percentage * 100) + " %") } }
    Connections { target: Pantalla; function onBrilloChanged() { ventana.ver("󰃠", Pantalla.brillo) } }
    Connections { target: Pantalla; function onTecladoNivelChanged() { if (Pantalla.tecladoMax > 0) ventana.ver(Pantalla.tecladoNivel > 0 ? "󰌌" : "󰥻", Pantalla.tecladoNivel / Pantalla.tecladoMax) } }

    // ── columna («Riel»): una barra rellena por valor, el icono en la punta del relleno
    component Barra: Item {
        property real valor: 0
        property string icono: ""
        readonly property bool vertical: ventana.lado
        width: vertical ? 30 : 150; height: vertical ? 150 : 30
        Rectangle { anchors.fill: parent; radius: 15; color: Paleta.capaAlta }
        Rectangle {
            readonly property real v: Math.max(0, Math.min(1, parent.valor))
            radius: 15; color: parent.valor > 1.001 ? Paleta.error : Paleta.acento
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
        opacity: ventana.mostrar ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        Tarjeta {
            x: ventana.lado ? 0 : ventana.r; y: ventana.lado ? ventana.r : 0
            width: ventana.lado ? parent.width : parent.width - 2 * ventana.r; height: ventana.lado ? parent.height - 2 * ventana.r : parent.height
            pegada: ventana.pos; sombra: false
            Grid {
                anchors.centerIn: parent; spacing: 12; columns: ventana.lado ? 1 : 2     // (solo columnas: cambiar filas y columnas a la vez pasaba por 1×1 y avisaba «more visible items»)
                Barra { valor: ventana.salida && !ventana.salida.audio.muted ? ventana.salida.audio.volume : 0
                    icono: !ventana.salida || ventana.salida.audio.muted ? "volume_off" : valor > 0.5 ? "volume_up" : "volume_down" }
                Barra { visible: Pantalla.hayBrillo; valor: Pantalla.brillo; icono: "light_mode" }
            }
        }
    }

    // ── etiqueta («Grupos»): cápsula del color del fondo con 10 px de aire para la sombra
    Item {
        id: osdEt
        anchors.fill: parent; visible: ventana.etiqueta
        opacity: ventana.mostrar ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        readonly property var n: ventana.nombres[ventana.icono] || ["", "tune"]
        Rectangle {
            anchors.fill: parent; anchors.margins: 10; radius: height / 2; color: Paleta.fondo
            border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.3)
            IconoM { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 30; text: osdEt.n[1]; tam: 22; color: Paleta.texto }
            Column {
                x: 52; width: parent.width - 52 - 16; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                Item { width: parent.width; height: 16
                    Text { x: 3; text: ventana.texto !== "" ? ventana.texto : osdEt.n[0]; font.family: Estilo.fuente; font.pixelSize: 14; color: Paleta.texto
                        width: parent.width - 30; elide: Text.ElideRight }
                    Text { anchors.right: parent.right; anchors.rightMargin: 3; visible: ventana.texto === ""; text: Math.round(ventana.valor * 100); font.family: Estilo.fuente; font.pixelSize: 14; color: Paleta.texto } }
                Rectangle { visible: ventana.texto === ""; width: parent.width; height: 6; radius: 3; color: Paleta.secundarioCaja
                    Rectangle { width: Math.max(6, parent.width * Math.min(1, ventana.valor)); height: parent.height; radius: 3
                        color: ventana.valor > 1.001 ? Paleta.error : Paleta.acento
                        Behavior on width { NumberAnimation { duration: Estilo.rapido } } } }
            }
        }
    }

    // ── deslizador («Pastillas»): caja del fondo, icono y una pista con bola; sin cifra
    Item {
        id: osdDes
        anchors.fill: parent; visible: ventana.deslizador
        opacity: ventana.mostrar ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        readonly property var n: ventana.nombres[ventana.icono] || ["", "tune"]
        Rectangle {
            anchors.fill: parent; anchors.margins: 10; radius: 12; color: Paleta.fondo
            border.width: 1; border.color: Paleta.alfa(Paleta.borde, 0.3)
            IconoM { id: icoDes; x: 18; anchors.verticalCenter: parent.verticalCenter; text: osdDes.n[1]; tam: 22; color: Paleta.texto }
            Text { visible: ventana.texto !== ""; anchors.left: icoDes.right; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                text: ventana.texto; font.family: Estilo.fuente; font.pixelSize: 15; color: Paleta.texto }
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
                Rectangle { x: parent.width * pistaDes.v - width / 2; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8
                    color: ventana.valor > 1.001 ? Paleta.error : Paleta.acento
                    Behavior on x { NumberAnimation { duration: Estilo.rapido } } }
            }
        }
    }

    Tarjeta {
        id: caja
        visible: !ventana.columna && !ventana.etiqueta && !ventana.deslizador
        anchors.fill: parent
        opacity: ventana.mostrar ? 1 : 0
        scale: ventana.mostrar ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
        Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
        Row {
            anchors.centerIn: parent; spacing: 14
            Icono { text: ventana.icono; tam: 20; color: Paleta.neon; anchors.verticalCenter: parent.verticalCenter }
            Texto { visible: ventana.texto !== ""; text: ventana.texto; width: 180 + 14 + 30; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                visible: ventana.texto === ""
                width: 180; height: 8; radius: 4; color: Paleta.capaAlta; anchors.verticalCenter: parent.verticalCenter
                Rectangle { width: parent.width * Math.min(1, ventana.valor); height: parent.height; radius: 4
                    color: ventana.valor > 1.001 ? Paleta.error : Paleta.neon      // por encima del 100 % (el sonido puede distorsionar)
                    Behavior on width { NumberAnimation { duration: Estilo.rapido } } }
            }
            Texto { visible: ventana.texto === ""; text: Math.round(ventana.valor * 100); width: 30; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
