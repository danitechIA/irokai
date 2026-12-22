import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../compositor"
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Screen annotation (Super+Shift+A): draw over everything with the mouse (tools and keys in componentes/Dibujo.qml).
// Del clears, Ctrl+C copies a screenshot with the drawing, Ctrl+S saves it, Esc or the button exits.
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    readonly property bool abierto: Paneles.abierto === "anotar" && (!Escena.focusedMonitor || Escena.focusedMonitor.name === modelData.name)
    visible: abierto
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-anotar"
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property bool capturando: false
    property bool aArchivo: false       // saved in your screenshots folder, not only copied
    onAbiertoChanged: { capturando = false; if (abierto) { lienzo.vaciar(); raiz.forceActiveFocus() } }
    property string destino: ""
    function copiar(guardar) {
        if (capturando) return
        aArchivo = guardar === true; destino = Captura.carpeta + "/captura-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".png"
        lienzo.fijarTexto()
        capturando = true; copia.running = true
    }
    // (it closes when grim is done, not after a fixed time: on a slow computer the drawing vanished from the picture)
    Process { id: copia
        command: ["sh", "-c", "sleep 0.25; f=\"$2-anotada.png\"; [ -z \"$6\" ] || { mkdir -p \"${6%/*}\" && f=\"$6\"; }; if grim -o \"$1\" \"$f\" && wl-copy --type image/png < \"$f\"; then notify-send -a Irokai -h \"string:image-path:$f\" \"$3\" \"$4\"; else notify-send -a Irokai \"$5\"; fi",
            "sh", ventana.modelData.name, Irokai.temporal, ventana.aArchivo ? Idioma.t("Captura guardada") : Idioma.t("Captura copiada"), ventana.aArchivo ? ventana.destino.replace(Quickshell.env("HOME"), "~") : Idioma.t("Pégala donde quieras (Ctrl+V)"), Idioma.t("No se pudo capturar la pantalla"),
            ventana.aArchivo ? ventana.destino : ""]
        onExited: if (ventana.capturando) Paneles.cerrar() }

    Item {
        id: raiz
        anchors.fill: parent
        focus: true
        Keys.onPressed: (k) => {
            const ctrl = k.modifiers & Qt.ControlModifier
            if (k.key === Qt.Key_Escape) Paneles.cerrar()
            else if (lienzo.tecla(k)) {}
            else if (k.key === Qt.Key_Z && ctrl) lienzo.deshacer()
            else if (k.key === Qt.Key_C && ctrl) ventana.copiar()
            else if (k.key === Qt.Key_S && ctrl) ventana.copiar(true)
            else if (k.key === Qt.Key_Delete || k.key === Qt.Key_Backspace) lienzo.limpiar()
            else return
            k.accepted = true
        }
        // a nearly invisible veil: catches the mouse for drawing (and lets everything show through)
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.04); visible: !ventana.capturando }
        ZonaRueda {
            anchors.fill: parent; cursorShape: lienzo.herramienta === "texto" ? Qt.IBeamCursor : Qt.CrossCursor
            onPressed: (m) => lienzo.pulsar(m.x, m.y)
            onPositionChanged: (m) => { if (pressed) lienzo.mover(m.x, m.y, m.modifiers & Qt.ShiftModifier) }
            onReleased: lienzo.soltar()
            onPaso: (s) => lienzo.cambiarGrosor(s)
        }
        Dibujo { id: lienzo; anchors.fill: parent; onDevolverTeclado: raiz.forceActiveFocus() }
        HerramientasDibujo {
            visible: !ventana.capturando
            id: barra; dibujo: lienzo; pistaAbajo: true
            anchors.horizontalCenter: parent.horizontalCenter; y: 60
            Boton { icono: "󰆴"; implicitWidth: 36; onEncimaChanged: barra.senalar(encima, Idioma.t("Borrar todo") + " · Supr"); onPulsado: lienzo.limpiar() }
            Boton { icono: "󰉉"; implicitWidth: 36; onEncimaChanged: barra.senalar(encima, Idioma.t("Guardar") + " · Ctrl+S"); onPulsado: ventana.copiar(true) }
            Boton { icono: "󰆏"; texto: Idioma.t("Copiar"); activo: true; onEncimaChanged: barra.senalar(encima, Idioma.t("Copiar") + " · Ctrl+C"); onPulsado: ventana.copiar() }
            Boton { icono: "󰅖"; implicitWidth: 36; onEncimaChanged: barra.senalar(encima, Idioma.t("Salir") + " · Esc"); onPulsado: Paneles.cerrar() }
        }
    }
}
