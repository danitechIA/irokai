import QtQuick
import Quickshell
import "../nucleo"
import "../servicios"

// Glass panel: translucent with blur behind, light edge, wide soft shadow, 26 px corners
Item {
    id: raiz
    objectName: "tarjeta"            // (Panel.qml looks for it to attach it to the bar or frame)
    property string pegada: ""
    property bool sombra: true
    // no blur behind (effects off, or a compositor without it and no capture of our own) means almost opaque.
    // Widgets (no shadow) sit on the wallpaper and are never blurred: they keep their glass
    readonly property bool enCristal: Rendimiento.vidrio || (Rendimiento.vidrioPanel && (!sombra || !!(QsWindow.window && QsWindow.window.conCristal)))
    property real opacidad: enCristal ? (sombra ? Estilo.opacidadPanel : Fondo.velo(Estilo.opacidadPanel)) : Math.max(0.96, Estilo.opacidadPanel)
    property color neon: Paleta.acento
    property bool degradado: true
    property real radius: Math.round(Estilo.radio * 1.45)
    property bool estrellas: true
    // "Outward corners" (panelOrejas): attached to the frame or the bar, no border or shadow, and with the two curved
    // corners that join it to the edge (like the drawers in "Riel")
    readonly property bool orejas: pegada !== "" && Ajustes.a.panelOrejas
    Chaflan {
        anchors.fill: parent; corte: raiz.radius / 1.35; pegada: raiz.pegada
        relleno: Paleta.alfa(Paleta.fondo, raiz.opacidad)
        // "Panel border" (panelBorde): the glass light edge or a 2 px primary-colour line (like "Texto")
        borde: Ajustes.a.panelBorde === "acento" ? Paleta.acento : Paleta.brilloBorde
        grosor: raiz.orejas ? 0 : Ajustes.a.panelBorde === "acento" ? 2 : 1
        brillo: raiz.sombra && Estilo.sombras && !raiz.orejas
    }
    Orejas { lado: raiz.orejas ? raiz.pegada : ""; r: raiz.radius; color: Paleta.alfa(Paleta.fondo, raiz.opacidad) }
    // glass highlight at the top
    Rectangle {
        anchors.fill: parent; radius: raiz.radius; color: "transparent"
        topLeftRadius: raiz.pegada === "arriba" || raiz.pegada === "izquierda" ? 0 : radius
        topRightRadius: raiz.pegada === "arriba" || raiz.pegada === "derecha" ? 0 : radius
        bottomLeftRadius: raiz.pegada === "abajo" || raiz.pegada === "izquierda" ? 0 : radius
        bottomRightRadius: raiz.pegada === "abajo" || raiz.pegada === "derecha" ? 0 : radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.06) }
            GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0) } }
    }
    // still little stars (Centre → Design → "Stars on panels")
    Estrellas { anchors.fill: parent; visible: raiz.estrellas && Ajustes.a.panelEstrellas; semilla: Math.round(raiz.width + raiz.height) }
}
