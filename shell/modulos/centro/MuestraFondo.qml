import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../nucleo"
import "../../nucleo/Esquema.js" as Esq
import "../../componentes"
import "../../servicios" as S
import "../fondo"

// The wallpaper change, in small (Centre → Motion): plays the chosen effect, with your wallpapers, when you pick another one,
// change how long it takes or click it. It is the real one (fondo/Fundido.qml), so what you see is what the desktop does.
Item {
    id: raiz
    property color tinte: Paleta.acento
    implicitHeight: caja.height + 28
    // the one on screen first and, from there, others from your folder: their small copies, already made for the picker
    readonly property string puesta: /\.(jpe?g|png|webp|avif|bmp|gif)$/i.test(S.Fondo.actual) ? S.Fondo.actual : ""      // (a video has no picture)
    property var fotos: puesta ? [puesta] : []
    property int va: 0
    readonly property var esquema: Esq.lista().find(e => e.k === "fondoTransicion")
    function nombre(ef) { const o = esquema.ops.find(x => x[0] === ef); return o ? Idioma.t(o[1]) : "" }
    function buscar() {
        const t = S.Fondos.todos.filter(f => !f.v && f.o !== S.Fondo.actual)
        if (!t.length) return
        const l = puesta ? [puesta] : [], paso = Math.max(1, Math.floor(t.length / 5))
        for (let i = 0; i < t.length && l.length < 6; i += paso) l.push(t[i].m || t[i].g || t[i].o)
        fotos = l
    }
    function otra() { if (fotos.length > 1) va = (va + 1) % fotos.length }
    // it also plays once when it shows up: choosing an effect can rebuild the page (the "where from" row comes and goes)
    Component.onCompleted: { if (S.Fondos.todos.length) buscar(); else S.Fondos.cargar(); espera.restart() }
    Connections { target: S.Fondos; function onTodosChanged() { if (raiz.fotos.length < 2) { raiz.buscar(); espera.restart() } } }
    // (a slider being dragged sends dozens of changes: it plays once, when it stops)
    Connections { target: Ajustes.a; function onFondoTransicionChanged() { espera.restart() } function onFondoDuracionChanged() { espera.restart() } }
    Timer { id: espera; interval: 350; onTriggered: raiz.otra() }
    Rectangle { anchors.fill: parent; color: Paleta.velo(0.045); topLeftRadius: Math.round(16 * Estilo.radio / 18); topRightRadius: topLeftRadius
        bottomLeftRadius: Math.min(4, topLeftRadius); bottomRightRadius: bottomLeftRadius }
    ClippingRectangle {
        id: caja; x: 14; y: 14; width: Math.min(320, raiz.width * 0.5); height: Math.round(width * 9 / 16)
        radius: Math.round(12 * Estilo.radio / 18); color: Paleta.superficie
        Fundido { id: fondo; anchors.fill: parent; ruta: raiz.fotos[raiz.va] || "" }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.otra() }
    }
    ColumnLayout {
        anchors { left: caja.right; right: parent.right; verticalCenter: caja.verticalCenter; leftMargin: 18; rightMargin: 14 }
        spacing: Math.round(6 * Estilo.aire)
        Texto { text: Idioma.t("Así cambia tu fondo"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
        Texto { text: raiz.nombre(fondo.efecto || Ajustes.a.fondoTransicion); font.pixelSize: Math.round(22 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.texto; Layout.fillWidth: true; elide: Text.ElideRight }
        Boton { visible: raiz.fotos.length > 1; Layout.topMargin: 4; icono: "󰑐"; texto: Idioma.t("Verlo otra vez"); colorActivo: raiz.tinte; onPulsado: raiz.otra() }
    }
}
