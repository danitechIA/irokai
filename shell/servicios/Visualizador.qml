pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"

// Barras de la música con cava (salida en texto, 30 fps). Solo funciona mientras alguien lo mira y suena algo:
// en reposo no gasta nada.
Singleton {
    id: raiz
    property int usuarios: 0
    property int barras: 48
    property var valores: []          // 0..1
    readonly property bool activo: usuarios > 0 && Musica.actual !== null && Musica.actual.isPlaying && !Rendimiento.pantallaCompleta
    property bool reiniciando: false
    readonly property string conf: Irokai.temporal + "-cava.conf"
    FileView { id: archivoConf; path: raiz.conf; blockWrites: true; printErrors: false }   // (solo se escribe: que aún no exista no es un error)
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
        // «reiniciando» lo para un instante para que relea las bandas. Antes se le daba un valor a mano a «running», que rompía este
        // enlace: tras cambiar de look con música, cava ya no se paraba nunca (8 % de CPU sin sonar nada, 06/12/2026)
        running: raiz.activo && !raiz.reiniciando
        command: ["cava", "-p", raiz.conf]
        onRunningChanged: if (!running) raiz.valores = []
        stdout: SplitParser { onRead: (l) => { const v = l.split(";"); v.pop(); raiz.valores = v.map(x => (parseInt(x) || 0) / 100) } }
    }
    // Cada widget pide sus bandas: se usa la más alta (cava da tantas como se le pidan); cambiarlas reinicia cava
    function pedir(n) { n = Math.max(8, Math.min(128, Math.round(n))); if (n > barras || usuarios <= 1) { barras = n; escribirConf(); if (cava.running) { reiniciando = true; Qt.callLater(() => reiniciando = false) } } }
    Component.onCompleted: escribirConf()
}
