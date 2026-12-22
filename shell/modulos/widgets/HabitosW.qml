import QtQuick
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat
import "Habitos.js" as H

// Habits: one line each with its last days as dots (click one to mark it, also a past one) and the days in a row.
// Saves itself (~/.config/irokai/habitos/<uid>.json, one per widget, like the to-do list).
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string hoy: H.clave(Reloj.fecha)          // (a string: it only changes at midnight)
    readonly property var dias: H.ultimos(hoy, Math.max(5, Math.min(14, Cat.opcion(datos, "dias"))))
    readonly property var letras: Idioma.ingles ? ["S", "M", "T", "W", "T", "F", "S"] : ["D", "L", "M", "X", "J", "V", "S"]
    readonly property int paso: 24
    readonly property int anchoDias: dias.length * paso
    property var habitos: []
    readonly property int hechos: habitos.filter(x => x.d.indexOf(hoy) >= 0).length
    implicitWidth: 172 + anchoDias; implicitHeight: 98 + Math.max(1, habitos.length) * 32
    ArchivoVigilado { id: fv; path: raiz.datos.uid ? Quickshell.env("HOME") + "/.config/irokai/habitos/" + raiz.datos.uid + ".json" : ""; onFileChanged: reload()
        onLoaded: { try { raiz.habitos = H.limpiar(JSON.parse(text())) }
            // broken: keep an intact copy before the next click overwrites it
            catch (e) { if (text().trim()) Quickshell.execDetached(["cp", "-f", fv.path, fv.path + ".roto"]) } } }
    function guardar(l) { habitos = l; if (fv.path) fv.setText(JSON.stringify(l)) }
    // removing one takes its whole history with it: for a few seconds it can come back
    property var quitado: null       // { x, i }
    Timer { id: olvidarQuitado; interval: 8000; onTriggered: raiz.quitado = null }
    function quitar(i) { quitado = { x: habitos[i], i: i }; olvidarQuitado.restart(); guardar(habitos.filter((x, j) => j !== i)) }
    function deshacer() { if (!quitado) return; const l = habitos.slice(); l.splice(quitado.i, 0, quitado.x); quitado = null; olvidarQuitado.stop(); guardar(l) }

    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Row {
        x: 16; y: 12; spacing: 8
        Texto { text: raiz.datos.titulo !== undefined ? raiz.datos.titulo : Idioma.t(Cat.opcion(raiz.datos, "titulo")); color: raiz.ac; font.weight: Font.DemiBold }
        Texto { visible: raiz.habitos.length > 0; anchors.verticalCenter: parent.verticalCenter; text: raiz.hechos + "/" + raiz.habitos.length + Idioma.t(" hoy"); color: Paleta.suave; font.pixelSize: 11 }
    }
    Row {
        visible: raiz.habitos.length > 0; x: raiz.width - raiz.anchoDias - 50; y: 14
        Repeater { model: raiz.dias.length
            Texto { required property int index; readonly property string dia: raiz.dias[index] || ""
                width: raiz.paso; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; font.weight: dia === raiz.hoy ? Font.Bold : Font.Normal
                text: dia ? raiz.letras[H.semana(dia)] : ""; color: dia === raiz.hoy ? raiz.ac : Paleta.suave } }
    }
    Column {
        x: 12; y: 38; width: parent.width - 24
        Repeater {
            model: raiz.habitos.length
            Item {
                id: fila
                required property int index
                readonly property var h: raiz.habitos[index] || ({ n: "", d: [] })
                readonly property int racha: H.racha(h.d, raiz.hoy)
                width: parent.width; height: 32
                HoverHandler { id: encima }
                Rectangle { anchors.fill: parent; radius: 8; color: encima.hovered ? Paleta.alfa(Paleta.texto, 0.06) : "transparent" }
                Texto { x: 6; anchors.verticalCenter: parent.verticalCenter; width: puntos.x - 12; elide: Text.ElideRight; text: fila.h.n }
                Row {
                    id: puntos; x: raiz.width - raiz.anchoDias - 62; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: raiz.dias.length
                        Item {
                            id: punto
                            required property int index
                            readonly property string dia: raiz.dias[index] || ""
                            readonly property bool hecho: fila.h.d.indexOf(dia) >= 0
                            width: raiz.paso; height: 32
                            Rectangle {
                                anchors.centerIn: parent; width: 16; height: 16; radius: 8; scale: zp.pressed ? 0.8 : punto.hecho || zp.containsMouse ? 1.1 : 1
                                color: punto.hecho ? raiz.ac : Paleta.alfa(Paleta.texto, 0.08)
                                border.width: punto.dia === raiz.hoy || zp.containsMouse ? 2 : 0; border.color: raiz.ac
                                Behavior on scale { NumberAnimation { duration: Estilo.rapido; easing.type: Easing.OutBack } }
                                Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                                Icono { anchors.centerIn: parent; visible: punto.hecho; text: "󰄬"; tam: 11; color: Estilo.sobreTono(raiz.nTono) }
                            }
                            MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.guardar(H.alternar(raiz.habitos, fila.index, punto.dia)) }
                        } }
                }
                // days in a row; with the pointer over the line, its place is for the ×
                Row { visible: !encima.hovered && fila.racha > 0; anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                    Icono { anchors.verticalCenter: parent.verticalCenter; text: "󰈸"; tam: 12; color: fila.racha > 2 ? raiz.ac : Paleta.suave }
                    Texto { anchors.verticalCenter: parent.verticalCenter; text: fila.racha; font.pixelSize: 12; color: fila.racha > 2 ? Paleta.texto : Paleta.suave } }
                Icono { visible: encima.hovered; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: "󰅖"; tam: 14; color: Paleta.suave
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.quitar(fila.index) } }
            }
        }
        Texto { visible: raiz.habitos.length === 0; x: 4; height: 32; verticalAlignment: Text.AlignVCenter; text: Idioma.t("Leer, andar, beber agua…"); color: Paleta.suave }
    }
    Rectangle {
        x: 12; width: parent.width - 24; height: 32; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; radius: 10
        color: Paleta.velo(0.07); border.width: 1; border.color: nuevo.activeFocus ? raiz.ac : Paleta.velo(0.08)
        TextInput { id: nuevo; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
            color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.texto; clip: true; maximumLength: 60
            onAccepted: { if (text.trim()) raiz.guardar(H.limpiar(raiz.habitos.concat([{ n: text.trim(), d: [] }]))); text = "" }
            Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus; text: Idioma.t("Nuevo hábito… (Enter)"); color: Paleta.suave } }
        Texto {
            visible: !!raiz.quitado; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: Idioma.t("Deshacer"); color: raiz.ac
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.deshacer() }
        }
    }
}
