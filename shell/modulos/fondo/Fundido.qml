import QtQuick
import "../../nucleo"
import "../../servicios"

// Crossfade between two wallpaper images (used by Escritorio.qml). A plain Item, so it can be tested headless
// (dev/ci/pruebas/test_fondo_fundido.py, with rapid changes).
Item {
    id: raiz
    property string ruta: ""
    onRutaChanged: cambiar()
    Component.onCompleted: cambiar()
    // Crossfade between two layers. "arriba" is the fully visible one and is NEVER touched until the new one is fully in.
    // (Otherwise, with several Super+N in a row, the next image loaded into the layer on screen, which went black
    // while loading, and when the other finished the newest got cleared: black wallpaper, or the old one.)
    property var arriba: null
    property string pedida: ""

    function cambiar() {
        pedida = ruta ? String(Irokai.url(ruta)) : ""
        if (arriba && String(arriba.source) === pedida) {            // back to the one already showing: release the other
            const otra = arriba === a ? b : a; otra.entrar.stop(); otra.opacity = 0; otra.source = ""; otra.z = 0; return }
        let capa = arriba === a ? b : a                            // always the one NOT showing
        // another one was already coming in and can be seen: it becomes the base right away and the new one enters over
        // it. (Before, the new one was loaded into that same layer: with Super+N 3-5 times quickly, the one coming in
        // vanished, the FIRST wallpaper reappeared and the animation went from it.)
        if (capa.entrar.running && capa.status === Image.Ready && capa.opacity > 0.05) {
            capa.terminar()
            const vieja = capa === a ? b : a
            capa.z = 1; arriba = capa
            vieja.entrar.stop(); vieja.opacity = 0; vieja.source = ""; vieja.z = 0
            capa = vieja
        }
        if (String(capa.source) === pedida && capa.status === Image.Ready) { capa.mostrar(); return }
        capa.entrar.stop(); capa.opacity = 0; capa.z = 0
        capa.source = pedida
    }
    function entro(capa) {
        if (String(capa.source) !== pedida) return                 // (a stale load that finished late: doesn't cover the new one)
        const otra = capa === a ? b : a
        capa.z = 1; arriba = capa
        otra.opacity = 0; otra.source = ""; otra.z = 0             // only one image in memory at rest
    }

    component Capa: Image {
        id: capa
        property alias entrar: entrar
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; smooth: true
        sourceSize: Qt.size(raiz.width * 1.0, raiz.height * 1.0)
        opacity: 0
        // at the "ligero" level (power saving or "irokai rendimiento ligero") the wallpaper changes without a transition
        readonly property string tr: Rendimiento.nivel === "ligero" ? "ninguna" : Fondo.transicion
        readonly property int dur: tr === "ninguna" ? 1 : Ajustes.a.fondoDuracion
        transform: Translate { id: desliz; x: 0 }
        function terminar() { entrar.stop(); opacity = 1; scale = 1; desliz.x = 0 }
        function mostrar() { if (String(source) !== raiz.pedida) return; z = 2; entrar.restart() }
        onStatusChanged: if (status === Image.Ready && source != "") mostrar()
        ParallelAnimation {
            id: entrar
            NumberAnimation { target: capa; property: "opacity"; from: capa.tr === "deslizar" ? 1 : 0; to: 1; easing.type: Easing.InOutQuad; duration: capa.dur }
            NumberAnimation { target: capa; property: "scale"; from: capa.tr === "zoom" ? 1.15 : capa.tr === "fundido" ? 1.04 : 1; to: 1; easing.type: Easing.OutCubic
                duration: Math.round(capa.dur * 1.4) }
            NumberAnimation { target: desliz; property: "x"; from: capa.tr === "deslizar" ? raiz.width : 0; to: 0; easing.type: Easing.OutCubic; duration: capa.dur }
            onFinished: raiz.entro(capa)
        }
    }
    // Fallback: with no viewable image at all (wallpaper deleted, damaged state file, bad path),
    // a gradient in your colours instead of a black desktop
    Rectangle {
        anchors.fill: parent; z: -1
        visible: !raiz.arriba || raiz.arriba.status !== Image.Ready
        gradient: Gradient { orientation: Gradient.Vertical
            GradientStop { position: 0; color: Paleta.fondo } GradientStop { position: 1; color: Paleta.acentoCaja } }
    }
    Capa { id: a }
    Capa { id: b }
}
