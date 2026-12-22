pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// A notice with one button: notify-send stays until it's closed and says whether it was pressed (at most `espera` seconds).
//   Avisador.avisar(60, ["-i", "alarm-symbolic"], Idioma.t("Quitar"), title, text, () => …)      (no button text: a plain notice)
Singleton {
    id: raiz
    function avisar(espera, opciones, boton, titulo, cuerpo, alPulsar) {
        const c = ["timeout", String(espera), "notify-send", "-a", "Irokai"].concat(opciones, boton ? ["-A", "boton=" + boton] : [], ["--", titulo, cuerpo])
        if (!boton) { Quickshell.execDetached(c); return }
        avisoC.createObject(raiz, { alPulsar: alPulsar, command: c }).running = true
    }
    Component { id: avisoC; Process {
        id: uno
        property var alPulsar: null
        stdout: StdioCollector { onStreamFinished: { if (text.trim() && uno.alPulsar) uno.alPulsar() } }
        onExited: Qt.callLater(() => uno.destroy()) } }
}
