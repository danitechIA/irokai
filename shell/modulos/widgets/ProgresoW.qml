import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// How much of the day, the week, the month and the year has gone by: four bars, or the whole year as one dot per day
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property bool puntos: datos.variante === "puntos"
    readonly property var f: Reloj.fecha
    readonly property int ano: f.getFullYear()
    readonly property int diasAno: ano % 4 === 0 && (ano % 100 !== 0 || ano % 400 === 0) ? 366 : 365
    readonly property int diaN: Math.round((Date.UTC(ano, f.getMonth(), f.getDate()) - Date.UTC(ano, 0, 1)) / 86400000)      // 0 = 1 January
    readonly property real delDia: (f.getHours() * 60 + f.getMinutes()) / 1440
    readonly property int diasMes: new Date(ano, f.getMonth() + 1, 0).getDate()
    // [name, 0..1]
    readonly property var partes: [["Día", delDia], ["Semana", ((f.getDay() + 6) % 7 + delDia) / 7], ["Mes", (f.getDate() - 1 + delDia) / diasMes], ["Año", (diaN + delDia) / diasAno]]
    readonly property real delAno: (diaN + delDia) / diasAno
    implicitWidth: puntos ? 352 : 270
    implicitHeight: puntos ? 190 : 148
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        visible: !raiz.puntos; x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; spacing: 14
        Repeater {
            model: raiz.puntos ? 0 : 4
            Item {
                id: fila
                required property int index
                readonly property real v: raiz.partes[index][1]
                width: parent.width; height: 16
                Texto { width: 62; text: Idioma.t(raiz.partes[fila.index][0]); color: Paleta.suave; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { x: 62; width: parent.width - 62 - 44; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: Paleta.alfa(raiz.ac, 0.18)
                    Rectangle { width: Math.max(8, parent.width * fila.v); height: 8; radius: 4; color: raiz.ac; opacity: 1 - fila.index * 0.12 } }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Math.floor(fila.v * 100) + "%"; font.weight: Font.DemiBold; font.pixelSize: 12 }
            }
        }
    }
    Column {
        visible: raiz.puntos; x: 18; y: 16; width: parent.width - 36; spacing: 12
        Item { width: parent.width; height: 24
            Texto { text: raiz.ano; font.pixelSize: 20; font.weight: Font.DemiBold; font.family: Estilo.fuenteTitulo; anchors.verticalCenter: parent.verticalCenter }
            Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: Paleta.suave
                readonly property int quedan: raiz.diasAno - raiz.diaN - 1
                text: Math.floor(raiz.delAno * 100) + "% · " + (quedan === 0 ? Idioma.t("último día") : quedan === 1 ? Idioma.t("queda 1 día") : Idioma.t("quedan " + quedan + " días")) }
        }
        // one canvas, redrawn once a day (366 items would be 366 nodes for nothing)
        Canvas {
            id: lienzo
            width: parent.width; height: 118
            readonly property int hoy: raiz.diaN
            readonly property color ac: raiz.ac
            readonly property color hueco: Paleta.velo(0.14)
            readonly property color marca: Paleta.texto
            onHoyChanged: requestPaint(); onAcChanged: requestPaint(); onHuecoChanged: requestPaint(); onMarcaChanged: requestPaint(); onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                const g = getContext("2d"), col = 31, fil = 12, dx = width / col, dy = height / fil, r = Math.min(dx, dy) * 0.32; g.reset()
                for (let m = 0, n = 0; m < fil; m++) for (let d = 0, t = new Date(raiz.ano, m + 1, 0).getDate(); d < t; d++, n++) {
                    g.fillStyle = n === hoy ? marca : n < hoy ? ac : hueco
                    g.beginPath(); g.arc(dx * (d + 0.5), dy * (m + 0.5), n === hoy ? r * 1.35 : r, 0, 2 * Math.PI); g.fill()
                }
            }
        }
    }
}
