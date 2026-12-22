import QtQuick
import "../../nucleo"
import "../../nucleo/Luna.js" as Luna
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Tonight's moon: its phase drawn with the real terminator, how much of it is lit and the days left until the next full or new one
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool grande: datos.variante === "grande"
    readonly property bool ciclo: datos.variante === "semana"
    readonly property var hoy: Reloj.fecha
    readonly property string dia: Qt.formatDate(hoy, "yyyy-MM-dd")      // (the sums change once a day, not every minute)
    readonly property real f: { const _ = dia; return Luna.fase(new Date()) }
    readonly property string queda: { const _ = dia; const p = Luna.proxima(new Date()); const que = p.llena ? "Luna llena" : "Luna nueva"
        return Idioma.t(que) + " · " + (p.dias === 1 ? Idioma.t("en 1 día") : Idioma.t("en " + p.dias + " días")) }
    // without its box it picks its own ink: the general darkening over light wallpapers swapped the lit part and the shadow,
    // and a waxing moon looked like a waning one
    readonly property bool suelta: datos.fondo === false && !datos.velado     // (with a veil under it, the palette's own colours do)
    readonly property bool conImagen: suelta
    function tinta(a, c) { return suelta ? Fondo.tinta(a, datos) : c }
    component Fase: LunaFase { borde: raiz.suelta && Fondo.claroEn(raiz.datos) ? Qt.rgba(0.1, 0.1, 0.14, 0.7) : "transparent"; claro: raiz.suelta ? "#f4f1ea" : Paleta.texto; oscuro: raiz.suelta ? Qt.rgba(0.1, 0.1, 0.14, 0.5) : Paleta.alfa(Paleta.texto, 0.14) }
    implicitWidth: grande ? 210 : ciclo ? 330 : 296
    implicitHeight: grande ? 236 : ciclo ? 124 : 112
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    component Datos: Column {
        id: dt
        property bool centrado: false
        spacing: 2
        Texto { width: parent.width; horizontalAlignment: dt.centrado ? Text.AlignHCenter : Text.AlignLeft; text: Idioma.t(Luna.nombre(raiz.f)); font.pixelSize: 18; font.weight: Font.DemiBold
            color: raiz.tinta(1, Paleta.texto); font.family: Estilo.fuenteTitulo; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12 }
        Texto { width: parent.width; horizontalAlignment: dt.centrado ? Text.AlignHCenter : Text.AlignLeft; text: Math.round(Luna.luz(raiz.f) * 100) + "% " + Idioma.t("iluminada"); color: raiz.tinta(0.85, raiz.ac); font.pixelSize: 12 }
        Texto { width: parent.width; horizontalAlignment: dt.centrado ? Text.AlignHCenter : Text.AlignLeft; visible: text !== ""; text: raiz.queda; color: raiz.tinta(0.8, Paleta.suave); font.pixelSize: 12; elide: Text.ElideRight }
    }
    Row {
        visible: !raiz.grande && !raiz.ciclo; x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 18
        Fase { width: 72; height: 72; f: raiz.f; anchors.verticalCenter: parent.verticalCenter }
        Datos { width: raiz.width - 36 - 90; anchors.verticalCenter: parent.verticalCenter }
    }
    Column {
        visible: raiz.grande; anchors.centerIn: parent; spacing: 14; width: parent.width - 28
        Fase { width: 124; height: 124; f: raiz.f; anchors.horizontalCenter: parent.horizontalCenter }
        Datos { width: parent.width; centrado: true }
    }
    // the next seven nights
    Column {
        visible: raiz.ciclo; x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; spacing: 12
        Row { width: parent.width; spacing: 8
            Texto { id: nom; text: Idioma.t(Luna.nombre(raiz.f)); color: raiz.tinta(1, Paleta.texto); font.weight: Font.DemiBold }
            Texto { width: parent.width - nom.width - 8; horizontalAlignment: Text.AlignRight; text: raiz.queda; color: raiz.tinta(0.8, Paleta.suave); font.pixelSize: 11; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter } }
        Row {
            width: parent.width
            Repeater {
                model: raiz.ciclo ? 7 : 0
                Column {
                    id: noche
                    required property int index
                    readonly property date d: { const _ = raiz.dia; const h = new Date(); return new Date(h.getFullYear(), h.getMonth(), h.getDate() + index, 12) }
                    width: parent.width / 7; spacing: 6
                    Fase { width: 28; height: 28; f: Luna.fase(noche.d); anchors.horizontalCenter: parent.horizontalCenter; opacity: noche.index ? 0.75 : 1 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.fecha(noche.d, "ddd").replace(".", ""); font.pixelSize: 10; color: noche.index ? raiz.tinta(0.8, Paleta.suave) : raiz.tinta(1, raiz.ac); font.bold: !noche.index }
                }
            }
        }
    }
}
