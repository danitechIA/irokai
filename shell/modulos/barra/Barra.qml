import QtQuick
import Quickshell
import Quickshell.Hyprland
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

// Barra: de menús a todo el ancho (estilo macOS, por defecto) o en islas flotantes.
// Se monta con piezas (Piezas.js) en tres zonas: izquierda, centro y derecha, en el orden de Ajustes.a.barraPiezas.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    // segunda barra: en el borde de enfrente y con sus propias piezas (barra2Piezas); lo demás (estilo, alto…) es común
    property bool segunda: false
    readonly property bool abajo: segunda ? aj.barraPosicion !== "abajo" : aj.barraPosicion === "abajo"
    readonly property string cara: Piezas.cara(aj)          // menus | islas | pildoras | fina
    readonly property bool mac: !Piezas.flota(cara)          // pegada al borde (menús o fina)
    readonly property bool plano: cara !== "islas"           // piezas sin fondo propio
    readonly property int alto: aj.barraAlto
    readonly property var monitor: Hyprland.monitorFor(modelData)
    anchors { top: !abajo; bottom: abajo; left: true; right: true }
    implicitHeight: mac ? alto : alto + 14
    color: "transparent"
    WlrLayershell.namespace: segunda ? "irokai-barra2" : "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    exclusiveZone: Quickshell.env("IROKAI_DEV") || aj.barraAutoOcultar ? 0 : (mac ? alto : alto + 12)
    // Ocultar la barra: se va por su borde y deja una franja de 3 px que la trae de vuelta al pasar el ratón
    // (la ventana no cambia de tamaño: solo se mueve el contenido y se limita dónde recibe clics)
    readonly property bool escondida: aj.barraAutoOcultar && !encima.hovered && !aguanta.running && Paneles.abierto === ""   // (con un panel abierto, a la vista)
    HoverHandler { id: encima; onHoveredChanged: if (!hovered) aguanta.restart() }
    Timer { id: aguanta; interval: 500 }
    readonly property real fuera: escondida ? (abajo ? implicitHeight : -implicitHeight) : 0
    property real desliz: fuera
    Behavior on desliz { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
    mask: Region { item: ventana.escondida ? franja : entera }
    Item { id: franja; width: parent.width; height: 3; y: ventana.abajo ? parent.height - 3 : 0 }
    Item { id: entera; anchors.fill: parent }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(Pipewire.nodes.values.filter(n => n.isStream)) }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var reproductor: Musica.actual

    // Zonas: las piezas del ajuste que existen en el catálogo (una pieza desconocida se ignora, no rompe la barra)
    function zona(z) { const d = (segunda ? aj.barra2Piezas : aj.barraPiezas) || Piezas.defecto; return (Array.isArray(d[z]) ? d[z] : []).filter(k => Piezas.catalogo[k] !== undefined) }
    readonly property bool usaCifras: ["izq", "centro", "der"].some(z => zona(z).some(k => k === "cpu" || k === "ram" || k === "temperatura" || k === "red"))
    onUsaCifrasChanged: Sistema.usuarios += usaCifras ? 1 : -1
    Component.onCompleted: { if (usaCifras) Sistema.usuarios++; Paneles.registrar("barra", ventana) }     // (registrar: pruebas de clics, PruebaUI.qml)
    Component.onDestruction: { if (usaCifras) Sistema.usuarios--; Paneles.quitarRegistro("barra", ventana) }

    // Fondo de la barra de menús: cristal a todo el ancho con una línea de luz en el borde
    // Fina: sin barra, solo un velo que se desvanece desde el borde para que se lean las letras sobre cualquier fondo
    Rectangle {
        visible: ventana.cara === "fina"; width: parent.width; height: parent.height + 18; y: (ventana.abajo ? -18 : 0) + ventana.desliz
        gradient: Gradient {
            GradientStop { position: 0; color: Paleta.alfa(Paleta.superficie, ventana.abajo ? 0 : 0.55 * ventana.aj.barraOpacidad) }
            GradientStop { position: 1; color: Paleta.alfa(Paleta.superficie, ventana.abajo ? 0.55 * ventana.aj.barraOpacidad : 0) }
        }
    }
    Rectangle {
        visible: ventana.cara === "menus"; width: parent.width; height: parent.height; y: ventana.desliz
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio && ventana.aj.cristal ? Math.min(0.5, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
        Rectangle { visible: ventana.aj.barraBorde; width: parent.width; height: 1; y: ventana.abajo ? 0 : parent.height - 1; color: Paleta.velo(0.08) }
    }

    Item {
        id: lienzo
        x: ventana.cara === "pildoras" ? 16 : ventana.mac ? 10 : 8; width: parent.width - 2 * x; height: ventana.mac ? ventana.alto - 8 : ventana.alto
        y: (ventana.mac ? 4 : ventana.abajo ? 6 : 7) + ventana.desliz
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Estilo.lento } }

        // Píldoras: una cápsula por zona (todas sus piezas dentro), como en los escritorios con «islas» agrupadas
        Capsula { fila: filaIzq }
        Capsula { fila: filaCentro }
        Capsula { fila: filaDer }
        Row { id: filaIzq; anchors.left: parent.left; height: parent.height; spacing: 8
            Repeater { model: ventana.zona("izq"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
        // el centro, centrado; si las zonas de los lados no le dejan sitio, se aparta para no montarse encima de ellas
        Row { id: filaCentro; height: parent.height; spacing: 8
            x: Math.max(filaIzq.width + 12, Math.min((lienzo.width - width) / 2, lienzo.width - filaDer.width - width - 12))
            Repeater { model: ventana.zona("centro"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
        Row { id: filaDer; anchors.right: parent.right; height: parent.height; spacing: 8
            Repeater { model: ventana.zona("der"); Loader { required property string modelData; anchors.verticalCenter: parent.verticalCenter; sourceComponent: ventana.pieza(modelData); visible: ventana.seVe(item) } } }
    }

    // una pieza que se esconde (app sin ventana, música parada, bandeja vacía…) lo dice con «mostrar»; el Loader se esconde
    // con ella y la fila no le guarda hueco (antes quedaba el doble de separación, p. ej. entre el sello y los escritorios)
    function seVe(item) { return item !== null && item.mostrar !== false }
    function pieza(k) {
        return ({ logo: cLogo, app: cApp, escritorios: cEscritorios, musica: cMusica, lanzador: cLanzador, bandeja: cBandeja, privacidad: cPrivacidad,
                  tiempo: cTiempo, cpu: cCpu, ram: cRam, temperatura: cTemp, luz: cLuz, captura: cCaptura, notificaciones: cNotif,
                  sistema: cSistema, reloj: cReloj, apagar: cApagar, separador: cSeparador, visualizador: cVisual, isla: cIslaMusica, teclado: cTeclado, microfono: cMicro, orden: cOrden, red: cRed })[k] || null
    }
    readonly property int tamTexto: aj.barraTexto
    readonly property int tamIcono: aj.barraTexto + 2

    // ── Las piezas ──
    Component { id: cLogo
        Isla {
            resaltado: !ventana.plano; relleno: 13; clicable: true
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "rueda" : "centro")
            Texto { visible: ventana.aj.barraLogo !== "icono"; text: ventana.aj.barraLogo === "texto" ? ventana.aj.barraLogoTexto : Sistema.kanji
                color: ventana.plano ? Paleta.texto : Paleta.sobreNeon; font.bold: true; font.pixelSize: ventana.tamTexto + 1; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: ventana.aj.barraLogo === "icono"; text: "󰣇"; tam: ventana.tamIcono + 1; color: ventana.plano ? Paleta.texto : Paleta.sobreNeon; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cApp
        Isla {
            id: islaApp
            readonly property var v: Hyprland.activeToplevel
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
                // macOS: el nombre de la app en negrita; o el título de la ventana
                text: !islaApp.aqui ? "" : ventana.aj.barraApp === "nombre" ? (islaApp.app ? islaApp.app.name : Estilo.mayus(islaApp.clase) || (islaApp.v.title || "")) : (islaApp.v.title || "")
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
    // Isla que crece (idea de la «isla» de «Burbujas»/iPhone; dibujo propio): cápsula con la carátula y el título; al pasar el
    // ratón se estira con muelle y enseña anterior/pausa/siguiente y una línea de progreso. Clic en el título: panel de música.
    Component { id: cIslaMusica
        Item {
            id: im
            readonly property bool mostrar: ventana.reproductor !== null
            readonly property var r: ventana.reproductor
            readonly property bool abierta: zonaIm.containsMouse
            readonly property int alto: Math.max(20, ventana.alto - 8)
            implicitHeight: alto
            implicitWidth: abierta ? Math.max(360, filaIm.implicitWidth + 24) : Math.min(240, filaIm.implicitWidth + 20)
            Behavior on implicitWidth { SpringAnimation { spring: 4; damping: 0.38; epsilon: 0.5 } }
            Rectangle { anchors.fill: parent; radius: height / 2; color: Paleta.alfa(Paleta.negro, 0.82); border.width: 1; border.color: Paleta.alfa(Paleta.acento, im.abierta ? 0.5 : 0.18)
                Behavior on border.color { ColorAnimation { duration: Estilo.normal } } }
            MouseArea { id: zonaIm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
            Row {
                id: filaIm; x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                ClippingRectangle { width: im.alto - 8; height: width; radius: width / 2; color: Paleta.alfa(Paleta.acento, 0.3); anchors.verticalCenter: parent.verticalCenter
                    Image { anchors.fill: parent; source: im.r && im.r.trackArtUrl ? im.r.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true
                        RotationAnimation on rotation { running: im.r && im.r.isPlaying && Rendimiento.efectos; from: 0; to: 360; duration: 12000; loops: Animation.Infinite } } }
                Texto { text: im.r ? (im.r.trackTitle || "") + (im.abierta && im.r.trackArtist ? " · " + im.r.trackArtist : "") : ""
                    color: "white"; font.pixelSize: ventana.tamTexto; elide: Text.ElideRight; width: Math.min(implicitWidth, im.abierta ? 210 : 170); anchors.verticalCenter: parent.verticalCenter
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.alternar("musica") } }
                Row { visible: im.abierta; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: [["󰒮", "prev"], [im.r && im.r.isPlaying ? "󰏤" : "󰐊", "play"], ["󰒭", "next"]]
                        Icono { required property var modelData; text: modelData[0]; tam: ventana.tamIcono; color: modelData[1] === "play" ? Paleta.acento : "white"
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                onClicked: { if (!im.r) return; if (parent.modelData[1] === "prev") im.r.previous(); else if (parent.modelData[1] === "next") im.r.next(); else im.r.togglePlaying() } } } } }
            }
            // progreso: una línea fina abajo (solo abierta, para no repintar la barra cada segundo cerrada)
            Rectangle { visible: im.abierta && im.r && im.r.length > 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; x: im.alto / 2; height: 2; radius: 1
                width: (parent.width - im.alto) * (im.r && im.r.length > 0 ? Math.min(1, im.r.position / im.r.length) : 0); color: Paleta.acento }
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
    // Privacidad: micrófono en uso (una app graba sonido) o pantalla compartida/grabada, como el punto naranja de macOS
    Component { id: cPrivacidad
        Isla {
            id: priv
            readonly property var entradas: Pipewire.nodes.values.filter(n => n.isStream && n.properties && n.properties["media.class"] === "Stream/Input/Audio"
                                                                         && (n.properties["application.name"] || "") !== "cava")
            readonly property var video: Pipewire.nodes.values.filter(n => n.isStream && n.properties && (n.properties["media.class"] || "").indexOf("Video") >= 0)
            property bool mostrar: entradas.length > 0 || video.length > 0
            relleno: 9; espacio: 6
            Rectangle { width: 7; height: 7; radius: 4; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: priv.entradas.length > 0; text: "󰍬"; tam: ventana.tamIcono - 1; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
            Icono { visible: priv.video.length > 0; text: "󰄀"; tam: ventana.tamIcono - 1; color: "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cTiempo
        Isla { property bool mostrar: Tiempo.hay; clicable: true; onPulsado: Paneles.alternar("hoy")
            Icono { text: Tiempo.hay ? Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia) : ""; tam: ventana.tamIcono; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: Tiempo.hay ? Tiempo.datos.actual.temp + "°" : ""; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter } }
    }
    component Capsula: Rectangle {
        property Item fila
        visible: ventana.cara === "pildoras" && fila.width > 0
        x: fila.x - 8; width: fila.width + 16; height: parent.height; radius: height / 2
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? Math.min(0.6, ventana.aj.barraOpacidad) : ventana.aj.barraOpacidad)
        border.width: 1; border.color: Paleta.velo(0.1)
    }
    component Cifra: Isla {
        id: cifra
        property string icono; property string texto; property bool alerta: false
        clicable: true; onPulsado: Paneles.alternar("sistema")
        Icono { text: cifra.icono; tam: ventana.tamIcono - 1; color: cifra.alerta ? Paleta.error : Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
        // ancho de «100%»: de 9 % a 10 % la barra ya no se mueve
        TextMetrics { id: anchoCifra; font.family: Estilo.fuenteMono; font.pixelSize: ventana.tamTexto; text: "100%" }
        Texto { text: cifra.texto; font.pixelSize: ventana.tamTexto; font.family: Estilo.fuenteMono; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, anchoCifra.advanceWidth); horizontalAlignment: Text.AlignRight }
    }
    Component { id: cCpu; Cifra { icono: "󰍛"; texto: Math.round(Sistema.cpu * 100) + "%"; alerta: Sistema.cpu > 0.9 } }
    Component { id: cRam; Cifra { icono: "󰘚"; texto: Math.round(Sistema.ram * 100) + "%"; alerta: Sistema.ram > 0.9 } }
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
                Icono { visible: Red.vpnActiva; text: "󰦝"; tam: ventana.tamIcono - 2; color: Paleta.acento }     // VPN conectada
                Icono { visible: Bluetooth.disponible; text: Bluetooth.conectado ? "󰂱" : (Bluetooth.encendido ? "󰂯" : "󰂲"); tam: ventana.tamIcono; color: Bluetooth.encendido ? Paleta.texto : Paleta.suave }
                Item {
                    implicitWidth: filaVol.implicitWidth; implicitHeight: filaVol.implicitHeight
                    Row {
                        id: filaVol; spacing: 4
                        Icono { text: !ventana.salida || ventana.salida.audio.muted ? "󰝟" : (ventana.salida.audio.volume > 0.6 ? "󰕾" : ventana.salida.audio.volume > 0.2 ? "󰖀" : "󰕿"); tam: ventana.tamIcono }
                        Texto { visible: ventana.aj.barraVolumenPct; text: ventana.salida ? Math.round(ventana.salida.audio.volume * 100) + "%" : ""; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
                    }
                    // clic: ajustes rápidos · central: silenciar · derecho: directo a Sonido (salida, apps)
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
                    // clic derecho: monitor del sistema (carga, tiempo que queda y salud); el izquierdo sigue abriendo ajustes rápidos
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: Paneles.abrir("sistema") }
                }
            }
        }
    }
    Component { id: cReloj
        Isla {
            clicable: true
            onPulsado: (b) => Paneles.alternar(b === Qt.RightButton ? "notificaciones" : "hoy")
            Texto { visible: ventana.aj.barraFecha !== ""; text: Estilo.mayus(Qt.locale("es_ES").toString(Reloj.fecha, ventana.aj.barraFecha || "d")); color: Paleta.suave; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
            // temporizador en marcha (lanzador: «temporizador 10 min»): la cuenta atrás junto a la hora
            Texto { visible: !!Temporizadores.proximo; text: Temporizadores.proximo ? "󰔛 " + Tempo.queda(Temporizadores.proximo.fin - Temporizadores.ahora) : ""
                color: Paleta.acento; font.pixelSize: ventana.tamTexto; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: Qt.formatDateTime(Reloj.fecha, ventana.aj.reloj24 ? (ventana.aj.barraSegundos ? "HH:mm:ss" : "HH:mm") : (ventana.aj.barraSegundos ? "h:mm:ss ap" : "h:mm ap"))
                font.weight: Font.DemiBold; color: Paleta.texto; font.pixelSize: ventana.tamTexto + 1; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component { id: cApagar
        Isla { relleno: 10; clicable: true; onPulsado: Paneles.alternar("sesion")
            Icono { text: "󰐥"; tam: ventana.tamIcono; color: Paleta.texto; anchors.verticalCenter: parent.verticalCenter } }
    }
    // Teclado: la distribución del teclado principal (evento «activelayout» de Hyprland); clic = la siguiente
    Component { id: cTeclado
        Isla {
            id: tec
            property string nombre: ""
            readonly property string corto: { const m = nombre.match(/\(([^)]+)\)/); const t = m ? m[1] : nombre
                return ({ Spanish: "ES", English: "EN", French: "FR", German: "DE", Italian: "IT", Portuguese: "PT", Japanese: "JA", Russian: "RU" })[t.split(" ")[0]] || t.slice(0, 2).toUpperCase() }
            clicable: true; relleno: 10; onPulsado: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
            Process { id: leer; running: true; command: ["hyprctl", "devices", "-j"]
                stdout: StdioCollector { onStreamFinished: { try { const k = JSON.parse(text).keyboards; const p = k.find(x => x.main) || k[0]; if (p) tec.nombre = p.active_keymap } catch (e) {} } } }
            Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "activelayout") tec.nombre = e.data.split(",").slice(1).join(",") } }
            Icono { text: "󰌌"; tam: ventana.tamIcono; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: tec.corto; font.pixelSize: ventana.tamTexto; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // Micrófono: silenciado o no, con la rueda cambia su volumen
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
    // Orden propia: la primera línea de lo que imprime (máx. 60 letras), cada «barraOrdenCada» s; clic = otra vez ahora
    Component { id: cOrden
        Isla {
            id: io
            property string salida: ""
            property bool mostrar: ventana.aj.barraOrden !== ""
            clicable: true; onPulsado: if (!po.running) po.running = true
            Process { id: po; running: ventana.aj.barraOrden !== ""
                // como mucho 15 s y 2 KB: si tu orden se cuelga, la pieza no se queda parada para siempre
                command: ["timeout", "15", "sh", "-c", "(" + ventana.aj.barraOrden + "\n) 2>/dev/null | head -c 2000"]
                stdout: StdioCollector { onStreamFinished: io.salida = text.split("\n")[0].trim().slice(0, 60) } }
            Timer { interval: Math.max(5, ventana.aj.barraOrdenCada) * 1000; repeat: true; running: ventana.aj.barraOrden !== ""
                onTriggered: if (!po.running) po.running = true }
            Texto { text: io.salida || "…"; font.pixelSize: ventana.tamTexto; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // Red: bajada y subida de ahora (servicios/Sistema.qml, /proc/net/dev); clic = Monitor
    Component { id: cRed
        Isla { clicable: true; onPulsado: Paneles.alternar("sistema")
            // ancho fijo (el del caso más largo, «999 KB/s»): si no, la barra entera bailaba cada segundo al cambiar las cifras
            TextMetrics { id: anchoRed; font.family: Estilo.fuente; font.pixelSize: ventana.tamTexto - 1; text: "󰇚 999 KB/s" }
            Texto { text: "󰇚 " + Sistema.bonito(Sistema.bajada); font.pixelSize: ventana.tamTexto - 1; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(implicitWidth, anchoRed.advanceWidth); horizontalAlignment: Text.AlignRight }
            Texto { text: "󰕒 " + Sistema.bonito(Sistema.subida); font.pixelSize: ventana.tamTexto - 1; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(implicitWidth, anchoRed.advanceWidth); horizontalAlignment: Text.AlignRight } }
    }
    // Visualizador: 16 barritas con la música que suena (servicio Visualizador: cava solo mientras alguien lo mira y suena algo)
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
