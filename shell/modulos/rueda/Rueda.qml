import QtQuick
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Quick action wheel (Super+K): truly circular, fans out on open. Keys 1-8, arrows and Enter.
Panel {
    id: panel
    conFoco: false
    cristalSolo: false     // not a card: it covers the screen (Panel.qml, "Behind the panel")
    nombre: "rueda"
    desde: "centro"; oscurecer: 0.35
    ancho: 380; alto: 380
    property int sel: -1
    readonly property var acciones: [
        ["󰊗", Idioma.t("Juego"), () => Irokai.ejecutar(["modo", "alternar-juego"])],      // again = back to normal
        ["󰔎", Idioma.t("Claro/oscuro"), () => Irokai.ejecutar(["tema", "alternar"])],
        ["󰌪", Idioma.t("Ahorro"), () => Irokai.ejecutar(["modo", "alternar-ahorro"])],
        ["󰹑", Idioma.t("Captura"), () => Captura.sinPanel()],    // the Super+Shift+S editor (area, draw, copy or save)
        ["󰑋", Idioma.t("Grabar"), () => Irokai.ejecutar(["grabar"])],
        ["󰕧", Idioma.t("Animado"), () => Irokai.ejecutar(["animado", "siguiente"])],
        ["󰒝", Idioma.t("Aleatorio"), () => Irokai.ejecutar(["fondo", "aleatorio"])],
        ["󰍹", Idioma.t("Pantallas"), () => Paneles.abrir("centro", "pantallas")]
    ]
    onAbriendo: { sel = -1; caja.forceActiveFocus() }
    function hacer(i) { const a = acciones[i]; Paneles.cerrar(); a[2]() }
    caja.Keys.onPressed: (k) => {
        const n = parseInt(k.text)
        if (n >= 1 && n <= 8) hacer(n - 1)
        else if (k.key === Qt.Key_Right || k.key === Qt.Key_Down || k.key === Qt.Key_Tab) sel = (sel + 1) % 8
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Up) sel = sel < 0 ? 7 : (sel + 7) % 8
        else if ((k.key === Qt.Key_Return || k.key === Qt.Key_Space) && sel >= 0) hacer(sel)
        else return
        k.accepted = true
    }

    // Glass disc
    Rectangle { anchors.centerIn: parent; width: 344 * panel.progreso; height: width; radius: width / 2
        color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.74 : 0.96); border.width: 1; border.color: Paleta.velo(0.12) }
    // Centre: kanji or the name of the selection
    Rectangle {
        anchors.centerIn: parent; width: 112; height: 112; radius: Math.round(56 * Estilo.radio / 18); color: Paleta.velo(0.06)
        Texto { anchors.centerIn: parent; text: panel.sel >= 0 ? panel.acciones[panel.sel][1] : Sistema.kanji
            font.pixelSize: panel.sel >= 0 ? Estilo.texto : 30; font.bold: true; color: panel.sel >= 0 ? Paleta.texto : Paleta.neon
            width: 96; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap }
    }
    Repeater {
        model: panel.acciones
        Rectangle {
            id: boton
            required property var modelData
            required property int index
            readonly property real angulo: -Math.PI / 2 + index * Math.PI / 4
            // fan: each button comes out slightly after the previous one
            readonly property real t: Math.max(0, Math.min(1, panel.progreso * 1.6 - index * 0.07))
            readonly property real r: 120 * t
            readonly property bool elegido: panel.sel === index
            width: 62; height: 62; color: "transparent"
            x: panel.ancho / 2 + Math.cos(angulo) * r - width / 2
            y: panel.alto / 2 + Math.sin(angulo) * r - height / 2
            opacity: t
            scale: elegido ? 1.18 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
            Rectangle { anchors.fill: parent; radius: width / 2
                color: boton.elegido ? Estilo.tono(boton.index) : Paleta.velo(0.08)
                Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
            Icono { anchors.centerIn: parent; text: boton.modelData[0]; tam: 24; color: boton.elegido ? Estilo.sobreTono(boton.index) : Paleta.texto }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: -4; text: boton.index + 1
                font.pixelSize: Math.round(9 * Estilo.escala); color: Paleta.suave; visible: !boton.elegido }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPositionChanged: (m) => { if (panel.ratonSeMovio(boton, m)) panel.sel = boton.index }; onClicked: panel.hacer(boton.index) }
        }
    }
}
