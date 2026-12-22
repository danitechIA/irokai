import QtQuick
import Quickshell
import Quickshell.Wayland

// Copy of a display or window (Quickshell's ScreencopyView), created the first time it has something to copy.
// Merely existing it asks the compositor for zwp_linux_dmabuf_v1 version 4, and niri on a machine with no graphics acceleration only
// has version 3: the whole desktop closed on start. There (IROKAI_SIN_COPIA, set by bin/irokai) it is never created: panels
// go almost opaque, as when a capture doesn't arrive.
Loader {
    id: raiz
    property var captureSource: null
    property bool live: false
    property bool paintCursor: false
    property size constraintSize: Qt.size(0, 0)
    readonly property bool hasContent: item !== null && item.hasContent
    function captureFrame() { if (item) item.captureFrame() }
    readonly property bool puede: !Quickshell.env("IROKAI_SIN_COPIA")
    property bool usada: false
    onCaptureSourceChanged: if (captureSource) usada = true
    active: usada && puede
    sourceComponent: ScreencopyView { captureSource: raiz.captureSource; live: raiz.live; paintCursor: raiz.paintCursor; constraintSize: raiz.constraintSize }
}
