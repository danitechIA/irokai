import QtQuick
import "../nucleo"

// FilaNivel for a PipeWire node (output, microphone or an app): click the icon to mute, move the bar to unmute.
FilaNivel {
    id: raiz
    property var nodo: null
    property bool micro: false
    readonly property var audio: nodo ? nodo.audio : null
    readonly property bool mudo: !audio || audio.muted
    icono: micro ? (mudo ? "󰍭" : "󰍬") : mudo ? "󰝟" : audio.volume > 0.5 ? "󰕾" : audio.volume > 0 ? "󰖀" : "󰕿"
    apagado: mudo
    valor: audio ? audio.volume : 0
    onIconoPulsado: if (audio) audio.muted = !audio.muted
    onMovido: (v) => { if (audio) { audio.muted = false; audio.volume = v } }
}
