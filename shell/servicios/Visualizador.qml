pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Music bars via cava (text output, 30 fps). Only runs while someone is looking and something is playing:
// nothing is spent at rest.
Singleton {
    id: raiz
    property int usuarios: 0
    property int barras: 48
    property var valores: []          // 0..1
    property string _igual: ""        // last reading: in a silence the same zeros came 30 times a second and redid every bar
    readonly property bool activo: usuarios > 0 && Musica.actual !== null && Musica.actual.isPlaying && !Rendimiento.pantallaCompleta
    property bool reiniciando: false
    readonly property string conf: Irokai.temporal + "-cava.conf"
    FileView { id: archivoConf; path: raiz.conf; blockWrites: true; printErrors: false }   // (write-only: it not existing yet isn't an error)
    function escribirConf() {
        archivoConf.setText(`[general]
framerate = 30
bars = ${barras}
autosens = 1
[input]
method = pipewire
source = auto
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10
[smoothing]
noise_reduction = 70
`)
    }
    Process {
        id: cava
        // "reiniciando" stops it for a moment so it rereads the bands. Assigning "running" by hand broke this
        // binding: after switching looks with music playing, cava never stopped again (8 % CPU with nothing playing)
        running: raiz.activo && !raiz.reiniciando
        command: ["cava", "-p", raiz.conf]
        onRunningChanged: if (!running) { raiz.valores = []; raiz._igual = "" }
        stdout: SplitParser { onRead: (l) => { if (l === raiz._igual) return; raiz._igual = l; const v = l.split(";"); v.pop(); raiz.valores = v.map(x => (parseInt(x) || 0) / 100) } }
    }
    // Each widget asks for its bands: the highest wins (cava gives as many as requested); changing them restarts cava
    function pedir(n) { n = Math.max(8, Math.min(128, Math.round(n))); if (n > barras || usuarios <= 1) { barras = n; escribirConf(); if (cava.running) { reiniciando = true; Qt.callLater(() => reiniciando = false) } } }
    Component.onCompleted: escribirConf()
}
