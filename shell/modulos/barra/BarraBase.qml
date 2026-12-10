import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"

// Common window for every bar shape (BarraPastillas, BarraGrupos, BarraMono…). Each shape file only describes how it
// looks; what all of them share lives here once:
//   · one bar per screen (modelData from the Variants in shell.qml), on the top layer, namespace "irokai-barra"
//     (Hyprland rules and the test tools look for that name);
//   · auto-hide (Ocultar.qml moves the window off the edge through its margins);
//   · the default audio output kept up to date (PwObjectTracker), for volume pieces and the mouse-wheel volume;
//   · registration in Paneles (so the test tools and panels can find the bar) and, if the shape shows CPU/RAM/disk,
//     in Sistema (which only polls while someone shows those numbers).
// A shape sets its own size, anchors and exclusive zone, and can add more on-completed work: QML runs the base's
// Component.onCompleted and the shape's own one.
PanelWindow {
    id: base
    required property var modelData
    screen: modelData
    readonly property var aj: Ajustes.a
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var salida: Pipewire.defaultAudioSink
    // false for shapes that never show system numbers (no CPU/RAM polling because of them)
    property bool usaSistema: true
    // Pipewire nodes whose live properties (volume, mute) the shape reads. Shapes with a microphone piece add the source.
    property var audioSeguido: [Pipewire.defaultAudioSink]
    // auto-hide helper, reachable from the shape as "ocultar"
    readonly property alias ocultar: oculto

    color: "transparent"
    WlrLayershell.namespace: "irokai-barra"
    WlrLayershell.layer: WlrLayer.Top
    margins { top: oculto.mArriba; bottom: oculto.mAbajo; left: oculto.mIzq; right: oculto.mDer }
    Ocultar { id: oculto; ventana: base }
    PwObjectTracker { objects: base.audioSeguido }
    Component.onCompleted: { if (usaSistema) Sistema.usuarios++; Paneles.registrar("barra", base) }
    Component.onDestruction: { if (usaSistema) Sistema.usuarios--; Paneles.quitarRegistro("barra", base) }

    // Mouse wheel over a volume piece: ±5 %, up to 150 % (same as the volume keys)
    function ruedaVolumen(e) {
        if (salida && salida.audio) salida.audio.volume = Math.max(0, Math.min(1.5, salida.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)))
    }
}
