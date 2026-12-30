import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../compositor"
import "../../nucleo"
import "../../servicios"
import "../../componentes"

// The colours change with the same animation as the wallpaper. When a wallpaper is about to change, a picture of the
// display is hung in front of everything; behind it the bar, the windows and the borders take the new colours at once, and
// the picture goes away with the wallpaper's own effect (same mask, origin, seed and progress, read from Fundido.qml), so
// each spot of the screen changes picture and colours together. Clicks and keys go through it.
// If the picture doesn't arrive (no capture on this compositor), Fondo.qml carries on by itself and the colours blend as before.
Scope {
    id: raiz
    required property var pantalla
    required property var fundido
    property bool activo: false
    property bool fija: true                // the whole picture is showing: the effect hasn't started yet
    property bool segunda: false            // which of the two copies is in front (another change half way takes a new one)
    property bool dos: false                // …and both are kept while the new one is on its way
    property bool usado: false              // the window is made the first time and then only hidden: destroying one that holds a capture crashes Quickshell 0.3
    property bool vista: false
    readonly property var capa: solo.running ? propia : fundido.entrando
    // light/dark theme: no wallpaper comes in, so the effect is played here
    QtObject { id: propia; property string ef; property int modo; property real prog; property real ang; property real semilla; property point origen; property real opacity: prog; property real corrido: 1 - prog }
    NumberAnimation { id: solo; target: propia; property: "prog"; from: 0; to: 1; duration: Ajustes.a.fondoDuracion; easing.type: Easing.InOutSine; onFinished: raiz.quitar() }
    readonly property var monitor: Escena.monitorFor(pantalla)
    readonly property bool completa: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.hasFullscreen : false

    Component.onCompleted: Fondo.telones++
    Component.onDestruction: Fondo.telones--
    Connections {
        target: Fondo
        function onSoloColores() {
            if (!raiz.activo) return
            propia.ef = raiz.fundido.elegir(Fondo.transicion); propia.modo = raiz.fundido.mascaras.indexOf(propia.ef) + 1
            propia.ang = Math.random() * Math.PI * 2; propia.semilla = Math.random() * 100; propia.prog = 0
            propia.origen = raiz.fundido.origen || Qt.point(0.2 + Math.random() * 0.6, 0.2 + Math.random() * 0.6)
            solo.restart(); raiz.fija = false
        }
        function onFotografiar() {
            if (raiz.completa) { Fondo.fotoHecha(); return }           // a game or a film: nothing in front of it
            tope.restart()
            oculta.stop(); raiz.usado = true; raiz.vista = true
            if (raiz.activo) { raiz.dos = true; raiz.segunda = !raiz.segunda } else { raiz.fija = true; raiz.activo = true }
        }
    }
    function llego() { solo.stop(); fija = true; dos = false; Fondo.fotoHecha() }
    function quitar() { tope.stop(); solo.stop(); activo = false; dos = false; oculta.restart() }
    Timer { id: oculta; interval: 120; onTriggered: raiz.vista = false }      // (the picture is let go first, with the window still painting)
    Connections {
        target: raiz.fundido
        function onEmpieza() { if (raiz.activo && Fondo.fase !== "foto") raiz.fija = false }
        // (entrando itself, not "capa": that binding may not have caught up yet, and the old picture came back whole for a second at the end)
        function onEntrandoChanged() { if (!raiz.fundido.entrando && !solo.running && !raiz.fija && Fondo.fase !== "foto") raiz.quitar() }
    }
    // never left hanging: a wallpaper that doesn't load, a capture that doesn't come…
    Timer { id: tope; interval: Math.round(Ajustes.a.fondoDuracion * 1.4) + 1500; onTriggered: raiz.quitar() }

    LazyLoader {
        active: raiz.usado
        PanelWindow {
            visible: raiz.vista
            screen: raiz.pantalla
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "irokai-transicion"

            component Copia: CopiaPantalla {
                id: copia
                required property bool toca
                anchors.fill: parent
                captureSource: raiz.activo && (toca || raiz.dos) ? raiz.pantalla : null
                // (the one before stays until the new one is here: it's what is on the screen)
                onHasContentChanged: if (hasContent && toca) raiz.llego()
            }
            Item {
                anchors.fill: parent
                visible: raiz.activo && (raiz.fija || raiz.capa !== null)      // the effect is over: never the whole picture again
                readonly property var c: raiz.fija ? null : raiz.capa
                // fundido and zoom have no mask: the picture just fades
                opacity: c && c.modo === 0 && c.ef !== "deslizar" ? 1 - c.opacity : 1
                layer.enabled: c !== null && (c.modo > 0 || c.ef === "deslizar")
                layer.effect: ShaderEffect {
                    property variant source
                    readonly property var c: raiz.capa
                    property real inverso: 1
                    property real progreso: c ? (c.modo > 0 ? c.prog : 1 - c.corrido) : 1
                    property real modo: c && c.modo > 0 ? c.modo : 17
                    property real angulo: c ? c.ang : 0
                    property real cx: c ? c.origen.x : 0.5
                    property real cy: c ? c.origen.y : 0.5
                    property real ancho: width
                    property real alto: height
                    property real semilla: c ? c.semilla : 0
                    fragmentShader: "../../shaders/transicion.frag.qsb"
                }
                Copia { toca: !raiz.segunda; z: toca ? 1 : 0 }
                Copia { toca: raiz.segunda; z: toca ? 1 : 0 }
            }
        }
    }
}
