import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "../widgets/Catalogo.js" as Cat
import "../lanzador/Tempo.js" as Tempo

// Lock screen layout, as on macOS: big date and time at the top, what's playing below, and at the bottom picture, name and password.
// Top and bottom are anchored to the edges, so on short screens they don't overlap.
Rectangle {
    id: raiz
    anchors.fill: parent
    // text on this screen is white: without an image, the background is dark even with a light palette
    color: Paleta.claro ? "#16181a" : Paleta.superficie
    property real apertura: 0
    property string pantalla: ""
    Component.onCompleted: { apertura = 0; animApertura.start(); campo.forceActiveFocus(); Teclado.pedir(true) }
    NumberAnimation { id: animApertura; target: raiz; property: "apertura"; from: 0; to: 1; duration: 900; easing.type: Easing.OutQuint }

    Image {
        id: imagen; anchors.fill: parent; source: Fondo.actual ? Irokai.url(Fondo.actual) : ""; fillMode: Image.PreserveAspectCrop
        asynchronous: true; sourceSize: Qt.size(parent.width / 2, parent.height / 2); visible: false; cache: false   // (not kept in memory after unlocking)
    }
    MultiEffect {
        anchors.fill: parent; source: imagen; blurEnabled: Ajustes.a.bloqueoDesenfoque > 0; blur: Ajustes.a.bloqueoDesenfoque; blurMax: 48; brightness: -(Ajustes.a.bloqueoOscurecer + (Paleta.claro ? 0.15 : 0));   // (light wallpapers: the white clock was still hard to read) saturation: 0.1
        scale: 1.08 - 0.08 * raiz.apertura
    }
    // Your desktop widgets here too (optional), in the same place and not interactive
    Item {
        anchors.fill: parent; enabled: false; opacity: raiz.apertura
        visible: Ajustes.a.bloqueoWidgets
        Repeater {
            model: Ajustes.a.bloqueoWidgets ? Widgets_.lista.filter(w => !w.pantalla || w.pantalla === raiz.pantalla) : []
            Item {
                id: w
                required property var modelData
                readonly property string borde: w.modelData.variante === "anillo" ? "libre" : (Cat.opcion(w.modelData, "borde") || "libre")
                readonly property bool enBorde: borde !== "libre"
                readonly property real grosor: carga.item ? carga.item.implicitHeight : 10
                readonly property real escala: enBorde ? 1 : (modelData.escala || 1)
                x: borde === "derecha" ? raiz.width - width : enBorde ? 0 : Math.max(12, Math.min(raiz.width - width - 12, modelData.x * raiz.width - width / 2))
                y: borde === "abajo" ? raiz.height - height : enBorde ? 0 : Math.max(12, Math.min(raiz.height - height - 12, modelData.y * raiz.height - height / 2))
                width: borde === "izquierda" || borde === "derecha" ? grosor : enBorde ? raiz.width : carga.item ? carga.item.implicitWidth * escala : 10
                height: borde === "izquierda" || borde === "derecha" ? raiz.height : enBorde ? grosor : carga.item ? carga.item.implicitHeight * escala : 10
                rotation: enBorde ? 0 : (modelData.rotacion || 0)
                opacity: modelData.opacidad !== undefined ? modelData.opacidad : 1
                Loader {
                    id: carga
                    width: w.enBorde ? w.width : item ? item.implicitWidth : 0; height: w.enBorde ? w.height : item ? item.implicitHeight : 0
                    scale: w.escala; transformOrigin: Item.TopLeft
                    // (not notes: they're private)
                    source: Cat.tipos[w.modelData.tipo] && ["notas", "tareas", "habitos"].indexOf(w.modelData.tipo) < 0 ? "../widgets/" + Cat.tipos[w.modelData.tipo].archivo : ""
                    onLoaded: if (item.datos !== undefined) item.datos = Qt.binding(() => w.modelData)
                }
            }
        }
    }
    // Styles (Centre → Display and lock → "Estilo del bloqueo"): centred (like macOS), magazine (huge clock bottom
    // left and password bottom right: the wallpaper leads) and side (everything in a glass column on the left)
    readonly property string cara: Ajustes.a.bloqueoCara
    readonly property real margenCara: Math.round(Math.max(48, raiz.width * 0.05))
    Rectangle {
        id: columnaLateral
        visible: raiz.cara === "lateral"; opacity: raiz.apertura
        x: 0; y: 0; height: parent.height; width: Math.max(440, parent.width * 0.3)
        color: Qt.rgba(0, 0, 0, 0.38)
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.14) }
    }
    ColumnLayout {
        id: arriba
        readonly property int alin: raiz.cara === "centrado" ? Qt.AlignHCenter : Qt.AlignLeft
        anchors.top: raiz.cara === "revista" ? undefined : parent.top; anchors.topMargin: Math.round(raiz.height * 0.07)
        anchors.bottom: raiz.cara === "revista" ? parent.bottom : undefined; anchors.bottomMargin: raiz.margenCara
        anchors.horizontalCenter: raiz.cara === "centrado" ? parent.horizontalCenter : undefined
        anchors.left: raiz.cara === "centrado" ? undefined : parent.left; anchors.leftMargin: raiz.margenCara
        spacing: 0; opacity: raiz.apertura
        readonly property bool estiloDia: Ajustes.a.bloqueoReloj === "dia"
        Texto { Layout.alignment: arriba.alin; visible: !arriba.estiloDia; text: Estilo.fechaLarga(Reloj.fecha); color: Qt.rgba(1, 1, 1, 0.9); font.pixelSize: Math.round(20 * Estilo.escala); font.weight: Font.DemiBold
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
        // "Day of the week": same design as the Day widget (large spaced letters, date and time), with your font if you set one
        Loader {
            Layout.alignment: arriba.alin; active: arriba.estiloDia; visible: active
            source: "../widgets/Dia.qml"
            onLoaded: { const w = (Ajustes.a.widgets || []).find(x => x.tipo === "dia") || {}
                item.datos = Object.assign({}, w, { colorTexto: w.colorTexto && w.colorTexto !== "auto" ? w.colorTexto : "blanco", colorTexto2: w.colorTexto2 && w.colorTexto2 !== "auto" ? w.colorTexto2 : "igual", velado: true, tipo: "dia", tamano: Math.round(Math.min(110, raiz.height * 0.09)), sombra: false }) }
        }
        Texto { Layout.alignment: arriba.alin; visible: Ajustes.a.bloqueoReloj === "kanji"; text: Sistema.kanji; color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: Math.round(30 * Estilo.escala); font.bold: true }
        Texto { Layout.alignment: arriba.alin; visible: Ajustes.a.bloqueoReloj !== "nada" && !arriba.estiloDia; text: Reloj.corta(Reloj.fecha); color: Qt.rgba(1, 1, 1, 0.92); style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3)
            font.pixelSize: Math.round(raiz.cara === "revista" ? Math.min(220, raiz.height * 0.24) : Math.min(128, raiz.height * 0.15)); font.weight: Ajustes.a.bloqueoReloj === "fino" ? Font.Thin : Font.Bold
            font.family: Ajustes.a.bloqueoReloj === "fino" ? Estilo.fuente : Estilo.fuenteTitulo === "Irokai Display" ? Estilo.fuente : Estilo.fuenteTitulo }
        // running timer (launcher: "temporizador 10 min"): the countdown shows on the lock screen too
        Texto { Layout.alignment: arriba.alin; visible: !!Temporizadores.proximo
            text: Temporizadores.proximo ? "󰔛 " + Tempo.queda(Temporizadores.proximo.fin - Temporizadores.ahora) + (Temporizadores.proximo.nombre ? " · " + Temporizadores.proximo.nombre : "") : ""
            color: Qt.rgba(1, 1, 1, 0.9); style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35); font.pixelSize: Math.round(20 * Estilo.escala); font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        // What's playing: a glass card under the clock
        Item {
            Layout.alignment: arriba.alin; Layout.topMargin: 14
            visible: Musica.actual !== null && Ajustes.a.bloqueoMusica
            implicitWidth: Math.min(420, filaMusica.implicitWidth + 28); implicitHeight: 52
            Rectangle { anchors.fill: parent; radius: Math.round(18 * Estilo.radio / 18); color: Qt.rgba(1, 1, 1, 0.12); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.15) }
            Row {
                id: filaMusica; anchors.centerIn: parent; spacing: Math.round(8 * Estilo.aire)
                Boton { sobreOscuro: true; icono: "󰒮"; onPulsado: Musica.actual.previous() }
                Texto { text: Musica.actual ? (Musica.actual.trackTitle + (Musica.actual.trackArtist ? " · " + Musica.actual.trackArtist : "")) : ""
                    width: Math.min(implicitWidth, 260); elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; color: "#f2f2f2" }
                Boton { sobreOscuro: true; icono: Musica.actual && Musica.actual.isPlaying ? "󰏤" : "󰐊"; onPulsado: Musica.actual.togglePlaying() }
                Boton { sobreOscuro: true; icono: "󰒭"; onPulsado: Musica.actual.next() }
            }
        }
    }
    ColumnLayout {
        anchors.bottom: parent.bottom; anchors.bottomMargin: raiz.cara === "revista" ? raiz.margenCara + 56 : Math.round(Math.max(40, raiz.height * 0.08))
        anchors.horizontalCenter: raiz.cara === "centrado" ? parent.horizontalCenter : raiz.cara === "lateral" ? columnaLateral.horizontalCenter : undefined
        anchors.right: raiz.cara === "revista" ? parent.right : undefined; anchors.rightMargin: raiz.margenCara
        spacing: 6; opacity: raiz.apertura
        // user: their picture (~/.face) or initial, and their name
        Rectangle {
            Layout.alignment: Qt.AlignHCenter; visible: Ajustes.a.bloqueoFoto; width: 64; height: 64; radius: Math.round(32 * Estilo.radio / 18); color: Paleta.acento; clip: true
            Texto { anchors.centerIn: parent; text: raiz.usuario.charAt(0).toUpperCase(); font.pixelSize: Math.round(28 * Estilo.escala); font.weight: Font.Bold; color: Paleta.sobreAcento; visible: fotoCara.status !== Image.Ready }
            Image { id: fotoCara; anchors.fill: parent; source: Irokai.cara ? Irokai.url(Irokai.cara) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(152, 152)
                visible: status === Image.Ready; layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara } }
            Rectangle { id: mascara; anchors.fill: parent; radius: Math.round(32 * Estilo.radio / 18); visible: false; layer.enabled: true }
        }
        Texto { Layout.alignment: Qt.AlignHCenter; visible: Ajustes.a.bloqueoFoto; text: Estilo.mayus(raiz.usuario); font.pixelSize: Math.round(17 * Estilo.escala); font.weight: Font.DemiBold; Layout.bottomMargin: 6; color: "#f2f2f2" }
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 260; implicitHeight: 40
            Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.14); border.width: 1; border.color: Sesion.error ? Paleta.error : Qt.rgba(1, 1, 1, 0.2) }
            transform: Translate { id: temblor; x: 0 }
            SequentialAnimation { id: sacudir
                NumberAnimation { target: temblor; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: temblor; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: temblor; property: "x"; to: -6; duration: 60 }
                NumberAnimation { target: temblor; property: "x"; to: 0; duration: 50 } }
            Connections { target: Sesion; function onErrorChanged() { if (Sesion.error) { sacudir.start(); campo.text = "" } } }
            Row {
                anchors.centerIn: parent; spacing: Math.round(10 * Estilo.aire); visible: campo.text.length > 0
                Repeater { model: Math.min(campo.text.length, 20)
                    Rectangle { width: 9; height: 9; radius: Math.round(5 * Estilo.radioPeq / 12); color: "#f2f2f2" } }
            }
            Texto { anchors.centerIn: parent; visible: campo.text.length === 0; color: Qt.rgba(1, 1, 1, 0.6)
                text: Sesion.comprobando ? Idioma.t("Comprobando…") : (Sesion.error.length > 26 ? Idioma.t("Contraseña") : Sesion.error || Idioma.t("Contraseña")) }
            TextInput {
                id: campo; anchors.fill: parent; opacity: 0; echoMode: TextInput.Password; focus: true
                enabled: !Sesion.comprobando
                onAccepted: if (text.length) Sesion.probar(text)
                Keys.onEscapePressed: text = ""
            }
            MouseArea { anchors.fill: parent; onClicked: campo.forceActiveFocus() }
        }
        // long messages (account locked after failed attempts: "wait N minutes") go below, they don't fit in the field
        Texto { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 360; visible: Sesion.error.length > 26 && !Sesion.comprobando
            text: Sesion.error; color: Paleta.error; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter }
        // after a wrong password: which layout you're typing with (the most common reason when the password is the right one)
        Texto { Layout.alignment: Qt.AlignHCenter; visible: Sesion.error !== "" && Signos.teclado !== ""; text: Idioma.t("Teclado: ") + Signos.teclado; color: Qt.rgba(1, 1, 1, 0.7); font.pixelSize: Estilo.textoPeq }
        Texto { Layout.alignment: Qt.AlignHCenter; visible: Teclado.bloqMayus; text: Idioma.t("󰘲 Bloq Mayús activado"); color: Paleta.secundario }
    }

    Component.onDestruction: Teclado.pedir(false)
    property string usuario: Quickshell.env("USER") || "usuario"
    Process { running: true; command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) raiz.usuario = text.trim() } }
    // top right: battery (if any) and how many notifications arrived while locked (just the count, never their content)
    readonly property real desde: Date.now()
    readonly property int avisosNuevos: Notificaciones.lista.filter(n => n.hora >= raiz.desde).length
    Row {
        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 26; spacing: 16; opacity: raiz.apertura
        Row { visible: raiz.avisosNuevos > 0; spacing: 6
            Icono { text: "󰂚"; tam: 16; color: Qt.rgba(1, 1, 1, 0.9); anchors.verticalCenter: parent.verticalCenter }
            Texto { text: raiz.avisosNuevos === 1 ? Idioma.t("1 aviso") : raiz.avisosNuevos + Idioma.t(" avisos"); color: Qt.rgba(1, 1, 1, 0.9); style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3) } }
        Row { id: fBat; visible: Signos.hayBateria; spacing: 6
            readonly property color tinta: Signos.bateriaBaja ? "#ffb4ab" : Qt.rgba(1, 1, 1, 0.9)      // (over the picture: a light red)
            IconoM { anchors.verticalCenter: parent.verticalCenter; tam: 18; color: fBat.tinta; text: Signos.bateria }
            Texto { text: Signos.bateriaPct + " %"; color: fBat.tinta; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3) } }
    }
    // suspend and power off without unlocking (as on macOS)
    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 30; spacing: Math.round(10 * Estilo.aire); opacity: raiz.apertura
        Boton { sobreOscuro: true; icono: "󰒲"; implicitWidth: 44; implicitHeight: 44; onPulsado: Sesion.energia("suspend") }
        Boton { sobreOscuro: true; icono: "󰐥"; implicitWidth: 44; implicitHeight: 44; onPulsado: Sesion.apagar() }
    }
}
