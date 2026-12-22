import QtQuick
import Quickshell
import "../../compositor"
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Piezas.js" as Piezas
import "../lanzador/Tempo.js" as Tempo

// Bar: full-width menu bar (macOS style, the default) or floating islands.
// Built from pieces (Piezas.js) in three areas: left, centre and right, in the order of Ajustes.a.barraPiezas.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    contentItem.opacity: Mudanza.asomo
    readonly property var aj: Ajustes.a
    // second bar: on the opposite edge with its own pieces (barra2Piezas); everything else (style, height…) is shared
    property bool segunda: false
    readonly property bool abajo: segunda ? aj.barraPosicion !== "abajo" : aj.barraPosicion === "abajo"
    readonly property string cara: Piezas.cara(aj)          // menus | islas | pildoras | fina
    readonly property bool mac: !Piezas.flota(cara)          // attached to the edge (menus or thin)
    readonly property bool plano: cara !== "islas"           // pieces with no background of their own
    readonly property int alto: aj.barraAlto
    // detached bar (Centre → Bar → Shape): gap from the screen edge and from the sides, rounded, optional shadow.
    // The window grows by the gap (and the shadow) and the bar is drawn inside it, so nothing gets clipped.
    readonly property int margen: mac ? aj.barraMargen : 0
    readonly property int lados: mac ? aj.barraMargenLados : 0
    readonly property bool separada: margen > 0 || lados > 0
    readonly property int sombra: separada && aj.barraSombra ? 10 : 0
    readonly property var monitor: Escena.monitorFor(modelData)
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: mac ? alto + margen + sombra : alto + 14
    color: "transparent"
    PointHandler { onActiveChanged: if (active) Paneles.cerrarMenu() }     // a click on an empty part closes the right-click menu (Paneles.menu)
    WlrLayershell.namespace: segunda ? "irokai-barra2" : "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    // (let go of the space a moment after being born, see Ocultar.sinSitio)
    property bool listo: false
    Timer { running: true; interval: 400; onTriggered: ventana.listo = true }
    exclusiveZone: Quickshell.env("IROKAI_DEV") || (listo && aj.barraAutoOcultar) ? 0 : (mac ? alto + margen : alto + 12)
    // Auto-hide: the bar slides out through its edge and leaves a 3 px strip that brings it back on hover
    // (the window doesn't resize: only the content moves and the click area is limited)
    readonly property bool escondida: aj.barraAutoOcultar && !encima.hovered && !aguanta.running && Paneles.abierto === ""   // (with a panel open, stays visible)
    HoverHandler { id: encima; onHoveredChanged: if (!hovered) aguanta.restart() }
    Timer { id: aguanta; interval: 500 }
    readonly property real fuera: escondida ? (abajo ? implicitHeight : -implicitHeight) : 0
    property real desliz: fuera
    Behavior on desliz { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
    mask: Region { item: ventana.escondida ? franja : entera }
    Item { id: franja; width: parent.width; height: 3; y: ventana.abajo ? parent.height - 3 : 0 }
    Item { id: entera; x: ventana.lados; width: parent.width - 2 * ventana.lados; height: parent.height - ventana.sombra; y: ventana.abajo ? ventana.sombra : 0 }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual

    // Areas: only pieces from the setting that exist in the catalogue (an unknown piece is ignored instead of breaking the bar)
    function zona(z) { const d = (segunda ? aj.barra2Piezas : aj.barraPiezas) || Piezas.defecto; return (Array.isArray(d[z]) ? d[z] : []).filter(k => Piezas.catalogo[k] !== undefined) }
    readonly property bool usaCifras: ["izq", "centro", "der"].some(z => zona(z).some(k => k === "cpu" || k === "ram" || k === "temperatura" || k === "red" || k === "gpu"))
    onUsaCifrasChanged: Sistema.usuarios += usaCifras ? 1 : -1
    Component.onCompleted: { if (usaCifras) Sistema.usuarios++; Paneles.registrar("barra", ventana) }     // (registered for the click tests, PruebaUI.qml)
    Component.onDestruction: { if (usaCifras) Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    // Menu bar background: full-width glass with a light line along the edge
    // Thin: no bar, just a veil fading out from the edge so the text reads on any wallpaper
    Rectangle {
        id: velaFina; visible: ventana.cara === "fina"; width: parent.width; height: parent.height + 18; y: (ventana.abajo ? -18 : 0) + ventana.desliz
        // over a light wallpaper it takes more body (Fondo.velo): the white text was on a pale grey
        readonly property real veloFino: Math.min(1, Fondo.velo(0.85 * ventana.aj.barraOpacidad, ventana.aj.barraPosicion) * 1.15)
        gradient: Gradient {
            GradientStop { position: 0; color: Paleta.alfa(Paleta.superficie, ventana.abajo ? 0 : velaFina.veloFino) }
            GradientStop { position: 1; color: Paleta.alfa(Paleta.superficie, ventana.abajo ? velaFina.veloFino : 0) }
        }
    }
    Rectangle {
        // with the screen frame on, the frame paints this strip (one shape with the frame: Marco.qml, pintaBarra)
        id: fondoBarra
        visible: ventana.cara === "menus" && (ventana.separada || !(ventana.aj.marcoPantalla && !ventana.aj.barraAutoOcultar))
        x: ventana.lados; width: parent.width - 2 * ventana.lados; height: ventana.alto
        y: (ventana.abajo ? ventana.sombra : ventana.margen) + ventana.desliz
        radius: ventana.separada ? ventana.aj.barraRadio : 0
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion))
        border.width: ventana.separada && ventana.aj.barraBorde ? 1 : 0; border.color: Paleta.velo(0.1)
        Rectangle { visible: ventana.aj.barraBorde && !ventana.separada; width: parent.width; height: 1; y: ventana.abajo ? 0 : parent.height - 1; color: Paleta.velo(0.08) }
    }
    // shadow: three soft layers under the detached bar (cheap: no blur pass)
    Repeater {
        model: ventana.sombra > 0 && ventana.cara === "menus" ? 3 : 0
        Rectangle {
            required property int index
            z: -1; x: fondoBarra.x - index * 2; width: fondoBarra.width + index * 4; height: fondoBarra.height + index * 2
            y: fondoBarra.y + (ventana.abajo ? -3 - index : 3)
            radius: fondoBarra.radius + index * 2; color: Qt.rgba(0, 0, 0, 0.12 - index * 0.03)
        }
    }

    Item {
        id: lienzo
        x: ventana.lados + (ventana.cara === "pildoras" ? 16 : ventana.mac ? 10 + (ventana.separada ? 4 : 0) : 8); width: parent.width - 2 * x; height: ventana.mac ? ventana.alto - 8 : ventana.alto
        y: (ventana.mac ? 4 + (ventana.abajo ? ventana.sombra : ventana.margen) : ventana.abajo ? 6 : 7) + ventana.desliz
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Estilo.lento } }

        // Pills: one capsule per area (all its pieces inside), like desktops with grouped "islands"
        Capsula { fila: filaIzq }
        Capsula { fila: filaCentro }
        Capsula { fila: filaDer }
        Row { id: filaIzq; anchors.left: parent.left; height: parent.height; spacing: ventana.aj.barraEspacio
            Repeater { model: ventana.zona("izq"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
        // the centre, centred; if the side areas leave no room, it moves aside instead of overlapping them
        Row { id: filaCentro; height: parent.height; spacing: ventana.aj.barraEspacio
            x: Math.max(filaIzq.width + 12, Math.min((lienzo.width - width) / 2, lienzo.width - filaDer.width - width - 12))
            Repeater { model: ventana.zona("centro"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
        Row { id: filaDer; anchors.right: parent.right; height: parent.height; spacing: ventana.aj.barraEspacio
            Repeater { model: ventana.zona("der"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
    }

    // a piece that hides (app with no window, music stopped, empty tray…) says so with "mostrar"; the Loader hides
    // with it and the row keeps no gap for it (otherwise the spacing doubled, e.g. between the seal and the workspaces)
    function seVe(item) { return item !== null && item.mostrar !== false }
    function pieza(k) {
        return ({ logo: cLogo, app: cApp, escritorios: cEscritorios, musica: cMusica, lanzador: cLanzador, bandeja: cBandeja, privacidad: cPrivacidad,
                  tiempo: cTiempo, cpu: cCpu, ram: cRam, temperatura: cTemp, luz: cLuz, captura: cCaptura, notificaciones: cNotif,
                  sistema: cSistema, reloj: cReloj, apagar: cApagar, separador: cSeparador, visualizador: cVisual, isla: cIslaMusica, teclado: cTeclado, microfono: cMicro, orden: cOrden, red: cRed,
                  gpu: cGpu, disco: cDisco, bateria: cBateria, grabar: cGrabar, anotar: cAnotar })[k] || null
    }
    readonly property int tamTexto: aj.barraTexto
    readonly property int tamIcono: aj.barraTexto + 2

    // ── Pieces ──
    Component { id: cLogo
        Isla {
            resaltado: !ventana.plano; relleno: 13; clicable: true
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "rueda" : "centro")
            Texto { visible: ventana.aj.barraLogo !== "icono"; text: ventana.aj.barraLogo === "texto" ? ventana.aj.barraLogoTexto : Sistema.kanji
                color: ventana.plano ? Paleta.texto : Paleta.sobreNeon; font.bold: true; font.pixelSize: ventana.tamTexto + 1; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: ventana.aj.barraLogo === "icono"; text: Signos.distro; tam: ventana.tamIcono + 1; color: ventana.plano ? Paleta.texto : Paleta.sobreNeon; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cApp
        Isla {
            id: islaApp
            readonly property var v: Escena.activeToplevel
            readonly property bool aqui: ventana.monitor && v && v.monitor === ventana.monitor
            readonly property string clase: !v ? "" : (v.wayland && v.wayland.appId) || (v.lastIpcObject ? (v.lastIpcObject.class || "") : "")
            readonly property var app: clase ? DesktopEntries.heuristicLookup(clase) : null
            property bool mostrar: ventana.aj.barraApp !== "nada" && aqui
            relleno: 10
            IconImage {
                implicitSize: ventana.tamIcono + 3; anchors.verticalCenter: parent.verticalCenter
                visible: (ventana.aj.barraApp === "icono" || (!ventana.plano && ventana.aj.barraApp === "titulo")) && source != ""
                source: Irokai.icono(islaApp.app ? islaApp.app.icon : islaApp.clase, "")
            }
            Texto {
                visible: ventana.aj.barraApp !== "icono"
                // macOS: the app name in bold; or the window title
                text: !islaApp.aqui || !islaApp.v ? "" : ventana.aj.barraApp === "nombre" ? (islaApp.app ? islaApp.app.name : islaApp.clase ? Apps.nombre(islaApp.clase) : (islaApp.v.title || "")) : (islaApp.v.title || "")
                font.bold: ventana.aj.barraApp === "nombre"; font.pixelSize: ventana.tamTexto
                elide: Text.ElideRight; width: Math.min(implicitWidth, ventana.width * 0.2); color: ventana.plano ? Paleta.texto : Paleta.suave
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    Component { id: cEscritorios
        Isla { property bool mostrar: ventana.aj.barraEscritorios !== "nada"; Escritorios { monitor: ventana.monitor; anchors.verticalCenter: parent.verticalCenter } }
    }
    Component { id: cMusica
        Isla {
            property bool mostrar: ventana.reproductor !== null
            Icono { text: ventana.reproductor && ventana.reproductor.isPlaying ? "󰏤" : "󰐊"; tam: ventana.tamIcono - 1; color: Paleta.neon; anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: ventana.reproductor.togglePlaying() } }
            Texto {
                text: ventana.reproductor ? ((ventana.reproductor.trackTitle || "") + (ventana.reproductor.trackArtist ? " · " + ventana.reproductor.trackArtist : "")) : ""
                font.pixelSize: ventana.tamTexto; elide: Text.ElideRight; width: Math.min(implicitWidth, ventana.width * 0.16); anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("musica") }
            }
        }
    }
    // Growing island (idea from the "island" in "Burbujas"/iPhone; our own drawing): a capsule with artwork and title; on
    // hover it stretches with a spring and shows previous/pause/next and a progress line. Click the title: music panel.
    Component { id: cIslaMusica
        Item {
            id: im
            readonly property bool mostrar: ventana.reproductor !== null
            readonly property var r: ventana.reproductor
            readonly property bool abierta: zonaIm.containsMouse
            readonly property int alto: Math.max(20, ventana.alto - 8)
            implicitHeight: alto
            implicitWidth: filaIm.implicitWidth + (abierta ? 22 : 20)      // (it hugs what it says: a fixed 360 left a hole on the right with the title still cut)
            Behavior on implicitWidth { SpringAnimation { spring: 4; damping: 0.38; epsilon: 0.5 } }
            Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.alfa(Paleta.negro, 0.82); border.width: 1; border.color: Paleta.alfa(Paleta.acento, im.abierta ? 0.5 : 0.18)
                Behavior on border.color { ColorAnimation { duration: Estilo.normal } } }
            // progress: a soft fill behind the text (only when open, so the bar doesn't repaint every second while closed)
            ClippingRectangle { anchors.fill: parent; anchors.margins: 1; radius: height / 2; color: "transparent"; visible: im.abierta && !!im.r && im.r.length > 0
                Rectangle { height: parent.height; color: Paleta.alfa(Paleta.acento, 0.28)
                    width: parent.width * (im.r && im.r.length > 0 ? Math.min(1, im.r.position / im.r.length) : 0) } }
            MouseArea { id: zonaIm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
            Row {
                id: filaIm; x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                ClippingRectangle { width: im.alto - 8; height: width; radius: width / 2; color: Paleta.alfa(Paleta.acento, 0.3); anchors.verticalCenter: parent.verticalCenter
                    Image { id: caratula; anchors.fill: parent; source: im.r && im.r.trackArtUrl ? im.r.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true
                        IconoM { anchors.centerIn: parent; text: "music_note"; tam: parent.width * 0.6; color: "white"; visible: parent.status !== Image.Ready }
                        GiroLento { de: caratula; running: !!im.r && im.r.isPlaying && Rendimiento.efectos && caratula.status === Image.Ready } } }
                Texto { text: im.r ? (im.r.trackTitle || "") + (im.abierta && im.r.trackArtist ? " · " + im.r.trackArtist : "") : ""
                    color: "white"; font.pixelSize: ventana.tamTexto; elide: Text.ElideRight; width: Math.min(implicitWidth, im.abierta ? 320 : 170); anchors.verticalCenter: parent.verticalCenter
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("musica") } }
                Row { visible: im.abierta; spacing: 9; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: [["󰒮", "prev"], ["󰐊", "play"], ["󰒭", "next"]]
                        Icono { required property var modelData; text: modelData[1] === "play" && im.r && im.r.isPlaying ? "󰏤" : modelData[0]; tam: ventana.tamIcono; color: modelData[1] === "play" ? Paleta.acento : "white"
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                onClicked: { if (!im.r) return; if (parent.modelData[1] === "prev") im.r.previous(); else if (parent.modelData[1] === "next") im.r.next(); else im.r.togglePlaying() } } } } }
            }
            Timer { running: im.abierta && im.r && im.r.isPlaying; interval: 1000; repeat: true; onTriggered: im.r.positionChanged() }
        }
    }
    Component { id: cLanzador
        Isla { relleno: 10; clicable: true; onPulsado: Paneles.alternar("lanzador")
            Icono { text: "󰀻"; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter } }
    }
    Component { id: cBandeja
        Isla {
            property bool mostrar: SystemTray.items.values.length > 0; relleno: 10; espacio: 8
            Repeater {
                model: SystemTray.items
                IconImage {
                    id: icoB
                    required property var modelData
                    source: modelData.icon; implicitSize: ventana.tamIcono + 1; anchors.verticalCenter: parent.verticalCenter
                    QsMenuAnchor { id: menuBandeja; menu: icoB.modelData.menu; anchor.item: icoB; anchor.edges: ventana.abajo ? Edges.Top : Edges.Bottom }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            if (m.button === Qt.RightButton || modelData.onlyMenu) { if (modelData.hasMenu) menuBandeja.open() }
                            else if (m.button === Qt.MiddleButton) modelData.secondaryActivate()
                            else modelData.activate()
                        } }
                }
            }
        }
    }
    // Privacy: microphone in use (an app is recording) or screen shared/recorded, like the orange dot on macOS
    Component { id: cPrivacidad
        Isla {
            id: priv
            property bool mostrar: Sonido.enUso
            relleno: 9; espacio: 6
            Rectangle { width: 7; height: 7; radius: 4; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: Sonido.escuchan.length > 0; text: "󰍬"; tam: ventana.tamIcono - 1; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: Sonido.video.length > 0; text: "󰄀"; tam: ventana.tamIcono - 1; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cTiempo
        Isla { property bool mostrar: Tiempo.hay; clicable: true; onPulsado: Paneles.alternar("hoy")
            Icono { text: Tiempo.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: Tiempo.hay ? Tiempo.grados(Tiempo.datos.actual.temp) : ""; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter } }
    }
    component Capsula: Rectangle {
        property Item fila
        visible: ventana.cara === "pildoras" && fila.width > 0
        x: fila.x - 8; width: fila.width + 16; height: parent.height; radius: height / 2
        color: Paleta.alfa(Paleta.fondo, Fondo.velo(Rendimiento.vidrio ? Math.min(0.6, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad, ventana.aj.barraPosicion))
        border.width: 1; border.color: Paleta.velo(0.1)
    }
    component Cifra: Isla {
        id: cifra
        property string icono; property string texto; property bool alerta: false
        clicable: true; onPulsado: Paneles.alternar("sistema")
        Icono { text: cifra.icono; tam: ventana.tamIcono - 1; color: cifra.alerta ? Paleta.error : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
        // width of "100%": going from 9 % to 10 % no longer shifts the bar
        TextMetrics { id: anchoCifra; font.family: Estilo.fuenteMono; font.pixelSize: ventana.tamTexto; text: "100%" }
        Texto { text: cifra.texto; font.pixelSize: ventana.tamTexto; font.family: Estilo.fuenteMono; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, anchoCifra.advanceWidth); horizontalAlignment: Text.AlignRight }
    }
    Component { id: cCpu; Cifra { icono: "󰍛"; texto: Math.round(Sistema.cpu * 100) + "%"; alerta: Sistema.cpu > 0.9 } }
    Component { id: cRam; Cifra { icono: "󰘚"; texto: Math.round(Sistema.ram * 100) + "%"; alerta: Sistema.ram > 0.9 } }
    // GPU: -1 while there's no reading (no intel_gpu_top / gpu_busy_percent): the piece hides
    Component { id: cGpu; Cifra { property bool mostrar: Sistema.gpu >= 0; icono: "󰢮"; texto: Math.round(Math.max(0, Sistema.gpu) * 100) + "%"; alerta: false } }
    Component { id: cDisco; Cifra { icono: "󰋊"; texto: Sistema.discoTotal > 0 ? Math.round(Sistema.discoUsado / Sistema.discoTotal * 100) + "%" : "…"
        alerta: Sistema.discoTotal > 0 && Sistema.discoUsado / Sistema.discoTotal > 0.92
        Component.onCompleted: Sistema.usuariosDisco++; Component.onDestruction: Sistema.usuariosDisco-- } }
    Component { id: cBateria
        Isla { id: bat; readonly property var d: UPower.displayDevice; property bool mostrar: d !== null && d.isLaptopBattery
            readonly property int pct: d ? Math.round(d.percentage * 100) : 0; readonly property bool baja: pct <= 15 && UPower.onBattery
            relleno: 8; clicable: true; onPulsado: Paneles.alternar("rapidos")
            Rectangle { anchors.verticalCenter: parent.verticalCenter; implicitWidth: numBat.implicitWidth + 14; implicitHeight: ventana.tamTexto + 6; radius: height / 2
                color: bat.baja ? Paleta.error : !UPower.onBattery ? Paleta.acento : Paleta.velo(0.14)
                Texto { id: numBat; anchors.centerIn: parent; text: (UPower.onBattery ? "" : "󱐋") + bat.pct; font.pixelSize: ventana.tamTexto - 1; font.bold: true
                    color: bat.baja || !UPower.onBattery ? Paleta.sobreNeon : Paleta.texto } } } }
    // Record: a red dot and the elapsed time while recording ("irokai grabar" tells the shell over IPC)
    Component { id: cGrabar
        Isla { id: gr; relleno: 10; clicable: true; onPulsado: (b) => Quickshell.execDetached(["irokai", "grabar", b === Qt.RightButton ? "zona" : "pantalla"])
            Rectangle { id: punto; anchors.verticalCenter: parent.verticalCenter; width: ventana.tamTexto - 2; height: width; radius: width / 2
                color: Grabacion.activa ? Paleta.error : "transparent"; border.width: Grabacion.activa ? 0 : 2; border.color: Paleta.suave
                // blinks with a short fade: a continuous one redrew the bar on every frame, right while recording
                property bool tenue: false
                opacity: tenue && Grabacion.activa ? 0.35 : 1
                Behavior on opacity { NumberAnimation { duration: 160 } }
                Timer { interval: 700; repeat: true; running: Grabacion.activa; onTriggered: punto.tenue = !punto.tenue } }
            Texto { visible: Grabacion.activa; text: Grabacion.tiempo; font.family: Estilo.fuenteMono; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter } } }
    Component { id: cAnotar
        Isla { relleno: 10; clicable: true; onPulsado: Paneles.alternar("anotar")
            Icono { text: "󰏫"; tam: ventana.tamIcono; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } } }
    Component { id: cTemp; Cifra { icono: "󰔏"; texto: Math.round(Sistema.temperatura) + "°"; alerta: Sistema.temperatura > 85 } }
    Component { id: cLuz
        Isla { relleno: 10; clicable: true; onPulsado: Pantalla.alternarLuz()
            Icono { text: Pantalla.nocheAhora ? "󰖔" : "󰖙"; tam: ventana.tamIcono; color: Pantalla.nocheAhora ? Paleta.terciario : Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
    }
    Component { id: cCaptura
        Isla { relleno: 10; clicable: true
            onPulsado: Captura.editar()
            Icono { text: "󰹑"; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter } }
    }
    Component { id: cNotif
        Isla { relleno: 10; clicable: true; onPulsado: Paneles.alternar("notificaciones")
            Icono { text: Notificaciones.silencio ? "󰂛" : Notificaciones.lista.length ? "󰂞" : "󰂚"; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter }
            Texto { visible: Notificaciones.lista.length > 0; text: Notificaciones.lista.length; font.pixelSize: ventana.tamTexto - 1; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter } }
    }
    Component { id: cSistema
        Isla {
            clicable: true
            onPulsado: Paneles.alternar("rapidos")
            Row {
                spacing: 12; anchors.verticalCenter: parent.verticalCenter
                Icono { visible: Sistema.actualizaciones > 0; text: "󰚰"; tam: ventana.tamIcono; color: Paleta.secundario }
                Icono { visible: Notificaciones.silencio; text: "󰂛"; tam: ventana.tamIcono; color: Paleta.suave }
                Icono { text: Red.icono; tam: ventana.tamIcono }
                Icono { visible: Red.vpnActiva; text: "󰦝"; tam: ventana.tamIcono - 2; color: Paleta.acento }     // VPN connected
                Icono { visible: Bluetooth.disponible; text: Bluetooth.conectado ? "󰂱" : (Bluetooth.encendido ? "󰂯" : "󰂲"); tam: ventana.tamIcono; color: Bluetooth.encendido ? Paleta.texto : Paleta.suave }
                Item {
                    implicitWidth: filaVol.implicitWidth; implicitHeight: filaVol.implicitHeight
                    Row {
                        id: filaVol; spacing: 4
                        Icono { text: !ventana.salida || ventana.salida.audio.muted ? "󰝟" : (ventana.salida.audio.volume > 0.6 ? "󰕾" : ventana.salida.audio.volume > 0.2 ? "󰖀" : "󰕿"); tam: ventana.tamIcono }
                        Texto { visible: ventana.aj.barraVolumenPct; text: ventana.salida ? Math.round(ventana.salida.audio.volume * 100) + "%" : ""; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
                    }
                    // click: quick settings · middle: mute · right: straight to Sound (outputs, apps)
                    ZonaRueda { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onClicked: (m) => { if (m.button === Qt.MiddleButton && ventana.salida) ventana.salida.audio.muted = !ventana.salida.audio.muted
                                            else if (m.button === Qt.RightButton) Paneles.abrir("rapidos", "sonido"); else Paneles.alternar("rapidos") }
                        onPaso: (s) => { if (ventana.salida) ventana.salida.audio.volume = Math.max(0, Math.min(1.5, ventana.salida.audio.volume + s * 0.05)) } }
                }
                Item {
                    visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                    implicitWidth: filaBat.implicitWidth; implicitHeight: filaBat.implicitHeight
                    Row {
                        id: filaBat; spacing: 4
                        readonly property int pct: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) : 0
                        Icono { tam: ventana.tamIcono; text: UPower.onBattery ? ["󰂎","󰁺","󰁻","󰁼","󰁽","󰁾","󰁿","󰂀","󰂁","󰂂","󰁹"][Math.round(parent.pct / 10)] : "󰂄"; color: parent.pct <= 15 && UPower.onBattery ? Paleta.error : Paleta.texto }
                        Texto { visible: ventana.aj.barraBateriaPct; text: parent.pct + "%"; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
                    }
                    // right click: system monitor (load, time left and health); left click still opens quick settings
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: Paneles.abrir("sistema") }
                }
            }
        }
    }
    Component { id: cReloj
        Isla {
            clicable: true
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "hoy")
            Texto { visible: ventana.aj.barraFecha !== ""; text: Estilo.mayus(Idioma.fecha(Reloj.fecha, ventana.aj.barraFecha || "d")); color: ventana.cara === "fina" ? Paleta.texto : Paleta.suave; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
            // recording, when the "Grabar" piece isn't in the bar
            Texto { visible: Grabacion.activa && JSON.stringify(ventana.aj.barraPiezas || "").indexOf('"grabar"') < 0; text: "󰑊  " + Grabacion.tiempo
                color: Paleta.error; font.pixelSize: ventana.tamTexto; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
            // running timer (launcher: "temporizador 10 min"): the countdown next to the clock
            Texto { visible: !!Temporizadores.proximo; text: Temporizadores.proximo ? "󰔛  " + Tempo.queda(Temporizadores.proximo.fin - Temporizadores.ahora) : ""
                color: Paleta.acento; font.pixelSize: ventana.tamTexto; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
            // focus round running: the same, in the break's colour while you rest (click: its panel)
            Texto { readonly property var e: Pomodoros.enMarcha; visible: !!e; text: e ? (e.descanso ? "󰅶  " : "󰓾  ") + Tempo.queda(e.quedan * 1000) : ""
                color: e && e.descanso ? Paleta.terciario : Paleta.acento; font.pixelSize: ventana.tamTexto; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("enfoque") } }
            Texto { text: Qt.formatDateTime(Reloj.fecha, ventana.aj.reloj24 ? (ventana.aj.barraSegundos ? "HH:mm:ss" : "HH:mm") : (ventana.aj.barraSegundos ? "h:mm:ss ap" : "h:mm ap"))
                font.weight: Font.DemiBold; color: Paleta.texto; font.pixelSize: ventana.tamTexto + 1; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cApagar
        Isla { relleno: 10; clicable: true; onPulsado: Paneles.alternar("sesion")
            Icono { text: "󰐥"; tam: ventana.tamIcono; color: Paleta.texto; anchors.verticalCenter: parent.verticalCenter } }
    }
    // Keyboard: the main keyboard's layout (Hyprland's "activelayout" event); click = next one
    Component { id: cTeclado
        Isla {
            property bool mostrar: Signos.tecladoCorto !== ""
            clicable: true; relleno: 10; onPulsado: Hypr.siguienteTeclado()
            Icono { text: "󰌌"; tam: ventana.tamIcono; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: Signos.tecladoCorto; font.pixelSize: ventana.tamTexto; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // Microphone: muted or not; the wheel changes its volume
    Component { id: cMicro
        Isla {
            id: mic
            readonly property var fuente: Pipewire.defaultAudioSource
            property bool mostrar: fuente !== null
            clicable: true; relleno: 10; onPulsado: if (fuente) fuente.audio.muted = !fuente.audio.muted
            Icono { text: mic.fuente && mic.fuente.audio && mic.fuente.audio.muted ? "󰍭" : "󰍬"; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter
                color: mic.fuente && mic.fuente.audio && mic.fuente.audio.muted ? Paleta.error : Paleta.texto
                ZonaRueda { anchors.fill: parent; anchors.margins: -8; acceptedButtons: Qt.NoButton
                    onPaso: (s) => { const f = Pipewire.defaultAudioSource; if (f) f.audio.volume = Math.max(0, Math.min(1.5, f.audio.volume + s * 0.05)) } } }
        }
    }
    // Custom command: the first line of its output (60 characters max), every "barraOrdenCada" s; click = run now
    Component { id: cOrden
        Isla {
            id: io
            property string salida: ""
            property bool mostrar: ventana.aj.barraOrden !== ""
            clicable: true; onPulsado: if (!po.running) po.running = true
            Process { id: po; running: ventana.aj.barraOrden !== ""
                // 15 s and 2 KB at most: if your command hangs, the piece doesn't stay stuck forever
                command: ["timeout", "15", "sh", "-c", "(" + ventana.aj.barraOrden + "\n) 2>/dev/null | head -c 2000"]
                stdout: StdioCollector { onStreamFinished: io.salida = text.split("\n")[0].trim().slice(0, 60) } }
            Timer { interval: Math.max(5, ventana.aj.barraOrdenCada) * 1000; repeat: true; running: ventana.aj.barraOrden !== ""
                onTriggered: if (!po.running) po.running = true }
            Texto { text: io.salida || "…"; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // Network: current down and up (servicios/Sistema.qml, /proc/net/dev); click = Monitor
    Component { id: cRed
        Isla { clicable: true; onPulsado: Paneles.alternar("sistema")
            // fixed width (the longest case, "999 KB/s"): otherwise the whole bar jittered every second as the numbers changed
            TextMetrics { id: anchoRed; font.family: Estilo.fuente; font.pixelSize: ventana.tamTexto - 1; text: "󰇚 999 KB/s" }
            Texto { text: "󰇚 " + Sistema.bonito(Sistema.bajada); font.pixelSize: ventana.tamTexto - 1; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(implicitWidth, anchoRed.advanceWidth); horizontalAlignment: Text.AlignRight }
            Texto { text: "󰕒 " + Sistema.bonito(Sistema.subida); font.pixelSize: ventana.tamTexto - 1; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(implicitWidth, anchoRed.advanceWidth); horizontalAlignment: Text.AlignRight } }
    }
    // Visualiser: 16 small bars following the music (Visualizador service: cava only runs while visible and playing)
    Component { id: cVisual
        Isla {
            id: vis
            property bool mostrar: ventana.reproductor !== null && ventana.reproductor.isPlaying
            readonly property bool pide: mostrar && ventana.visible
            property bool pedido: false
            function pedir(si) { if (si !== pedido) { Visualizador.usuarios += si ? 1 : -1; pedido = si } }
            onPideChanged: pedir(pide)
            Component.onCompleted: pedir(pide)
            Component.onDestruction: pedir(false)
            relleno: 10; clicable: true; onPulsado: Paneles.alternar("hoy")
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 2; height: ventana.tamIcono + 2
                Repeater {
                    model: 16
                    Rectangle {
                        required property int index
                        readonly property var v: Visualizador.valores
                        readonly property real n: v.length ? v[Math.floor(index * v.length / 16)] : 0
                        anchors.bottom: parent.bottom; width: 2; radius: 1
                        height: Math.max(2, n * parent.height); color: Paleta.alfa(Paleta.acento, 0.5 + n * 0.5)
                    }
                }
            }
        }
    }
    Component { id: cSeparador
        Item { implicitWidth: 9; implicitHeight: 16; Rectangle { anchors.centerIn: parent; width: 1; height: 16; color: Paleta.velo(0.18) } }
    }
}
