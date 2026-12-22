//@ pragma UseQApplication
// 色界 Irokai login screen (greetd). Started by greetd with Hyprland as the compositor
// (share/inicio-sesion/). Colours and wallpaper: whatever the user left in /var/lib/irokai-greeter (or the defaults).
// IROKAI_GREETER_DEMO=1: no greetd (to try it in a window); the password "demo" logs in.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "nucleo"
import "nucleo/Energia.js" as Energia
import "componentes"

ShellRoot {
    id: raiz
    readonly property bool demo: Quickshell.env("IROKAI_GREETER_DEMO") === "1"
    readonly property string datos: Quickshell.env("IROKAI_GREETER_DATOS") || "/var/lib/irokai-greeter"
    property var usuarios: []          // [{login, nombre}]
    property int elegido: 0
    property var sesiones: []          // [{nombre, orden}]
    property int sesion: 0
    property string error: ""
    property bool entrando: false
    property string pendiente: ""

    // Regular users (UID ≥ 1000) and installed sessions (Hyprland first)
    Process {
        running: true
        command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 && $7 !~ /nologin|false/ {split($5,n,\",\"); print $1\"|\"n[1]}'"]
        stdout: StdioCollector { onStreamFinished: {
            raiz.usuarios = text.trim().split("\n").filter(l => l).map(l => { const c = l.split("|"); return { login: c[0], nombre: c[1] || c[0] } })
            const ultimo = ultimoF.text().trim(); const i = raiz.usuarios.findIndex(u => u.login === ultimo); if (i >= 0) raiz.elegido = i
        } }
    }
    Process {
        running: true
        command: ["sh", "-c", "for f in /usr/share/wayland-sessions/*.desktop; do n=$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-); e=$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2-); echo \"$n|$e\"; done"]
        stdout: StdioCollector { onStreamFinished: {
            let s = text.trim().split("\n").filter(l => l).map(l => { const c = l.split("|"); return { nombre: c[0], orden: c[1] } })
            s.sort((a, b) => (b.nombre.indexOf("uwsm") >= 0) - (a.nombre.indexOf("uwsm") >= 0) || (b.nombre.indexOf("Hyprland") >= 0) - (a.nombre.indexOf("Hyprland") >= 0))
            raiz.sesiones = s
        } }
    }
    FileView { id: ultimoF; path: raiz.datos + "/ultimo-usuario"; printErrors: false; blockLoading: true }

    function entrar(clave) {
        if (entrando || !usuarios.length) return
        error = ""; entrando = true; pendiente = clave
        if (demo) { Qt.callLater(() => { if (clave === "demo") { error = ""; } else { error = Idioma.t("Contraseña incorrecta"); entrando = false } }); return }
        Greetd.createSession(usuarios[elegido].login)
    }
    Connections {
        target: Greetd
        function onAuthMessage(mensaje, esError, respuestaPedida, eco) {
            if (respuestaPedida) Greetd.respond(raiz.pendiente)
            else if (esError) raiz.error = mensaje
        }
        function onAuthFailure(mensaje) { raiz.error = Idioma.t("Contraseña incorrecta"); raiz.entrando = false; raiz.pendiente = "" }
        function onError(e) { raiz.error = Idioma.t("No se pudo iniciar: ") + e; raiz.entrando = false }
        function onReadyToLaunch() {
            const s = raiz.sesiones[raiz.sesion]
            Greetd.launch((s ? s.orden : "uwsm start hyprland.desktop").split(" ").filter(x => x), [], true)
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: v
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: Paleta.superficie
            readonly property bool principal: modelData === Quickshell.screens[0]

            Image { id: fondo; anchors.fill: parent; visible: false; fillMode: Image.PreserveAspectCrop; asynchronous: true
                source: "file://" + raiz.datos + "/fondo"; sourceSize: Qt.size(v.width / 2, v.height / 2) }
            MultiEffect { anchors.fill: parent; source: fondo; blurEnabled: true; blur: 1; blurMax: 56; brightness: -0.2; saturation: 0.15 }

            ColumnLayout {
                visible: v.principal
                // centred in the space above the bottom-right buttons (on short screens the password field sat on them)
                anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -Math.min(50, Math.max(0, implicitHeight + 120 - parent.height) / 2 + 20); spacing: 8
                Texto { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDateTime(reloj.date, "HH:mm"); font.family: Estilo.fuenteTitulo; font.pixelSize: Math.round(Math.min(110, v.height * 0.12)); font.weight: Font.Light
                    color: Qt.rgba(1, 1, 1, 0.95) }
                Texto { Layout.alignment: Qt.AlignHCenter; text: Estilo.fechaLarga(reloj.date); color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 18; Layout.bottomMargin: 30 }
                // users
                Row {
                    Layout.alignment: Qt.AlignHCenter; spacing: 18
                    Repeater {
                        model: raiz.usuarios
                        Column {
                            required property var modelData
                            required property int index
                            spacing: 6; opacity: index === raiz.elegido ? 1 : 0.55
                            Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
                            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: index === raiz.elegido ? 84 : 60; height: width; radius: width / 2; color: Paleta.acento
                                Behavior on width { SpringAnimation { spring: 3; damping: 0.35 } }
                                Texto { anchors.centerIn: parent; text: modelData.nombre.charAt(0).toUpperCase(); font.pixelSize: parent.width * 0.42; font.weight: Font.Bold; color: Paleta.sobreAcento }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { raiz.elegido = index; campo.forceActiveFocus() } } }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.nombre; font.weight: Font.DemiBold; font.pixelSize: 16 }
                        }
                    }
                }
                Item {
                    Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 14; implicitWidth: 360; implicitHeight: 50
                    Rectangle { anchors.fill: parent; radius: 25; color: Qt.rgba(1, 1, 1, 0.14); border.width: 1; border.color: raiz.error ? Paleta.error : Qt.rgba(1, 1, 1, 0.2) }
                    Row { anchors.centerIn: parent; spacing: 10; visible: campo.text.length > 0
                        Repeater { model: Math.min(campo.text.length, 20); Rectangle { width: 9; height: 9; radius: 5; color: Paleta.texto } } }
                    Texto { anchors.centerIn: parent; visible: campo.text.length === 0; color: Qt.rgba(1, 1, 1, 0.7)
                        text: raiz.entrando && !raiz.error ? Idioma.t("Entrando…") : (raiz.error || Idioma.t("Contraseña")) }
                    TextInput { id: campo; anchors.fill: parent; opacity: 0; echoMode: TextInput.Password; focus: v.principal
                        Component.onCompleted: if (v.principal) forceActiveFocus()
                        onAccepted: { if (text.length) { raiz.entrar(text); text = "" } } }
                    MouseArea { anchors.fill: parent; onClicked: campo.forceActiveFocus() }
                }
                // session (if there's more than one)
                Row {
                    Layout.alignment: Qt.AlignHCenter; spacing: 6; visible: raiz.sesiones.length > 1
                    Repeater { model: raiz.sesiones
                        Boton { required property var modelData; required property int index; texto: modelData.nombre; activo: index === raiz.sesion; implicitHeight: 30
                            onPulsado: raiz.sesion = index } }
                }
            }
            Row {
                visible: v.principal
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 30; spacing: 10
                Texto { text: "色界 Irokai"; color: Qt.rgba(1, 1, 1, 0.5); anchors.verticalCenter: parent.verticalCenter; rightPadding: 10 }
                Boton { icono: "󰒲"; implicitWidth: 44; implicitHeight: 44; onPulsado: Quickshell.execDetached(Energia.orden("suspend")) }
                Boton { icono: "󰜉"; implicitWidth: 44; implicitHeight: 44; onPulsado: Quickshell.execDetached(Energia.orden("reboot")) }
                Boton { icono: "󰐥"; implicitWidth: 44; implicitHeight: 44; onPulsado: Quickshell.execDetached(Energia.orden("poweroff")) }
            }
        }
    }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
}
