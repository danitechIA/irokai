import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Poema vertical (縦書き, de arriba abajo y de derecha a izquierda, como en un cartel japonés): un título grande, un verso
// más pequeño al lado y un sello rectangular con tres kanji. Uno distinto cada día, o el tuyo.
// Los poemas son de Irokai (originales). Formato propio: «título | verso» y, para el sello, hasta 4 caracteres.
Item {
    id: raiz
    property var datos: ({})
    readonly property int tam: Cat.opcion(datos, "tamano")
    function tinta(c, a) { return c === "acento" ? Paleta.alfa(Paleta.acento, a) : c === "secundario" ? Paleta.alfa(Paleta.secundario, a)
                              : c === "terciario" ? Paleta.alfa(Paleta.terciario, a) : c === "negro" ? Qt.rgba(0.07, 0.07, 0.08, a)
                              : c === "blanco" ? Qt.rgba(1, 1, 1, a) : Fondo.tinta(a) }
    readonly property color col: tinta(Cat.opcion(datos, "colorTexto"), 0.92)
    readonly property color colVerso: tinta(Cat.opcion(datos, "colorTexto"), 0.62)
    readonly property color colSello: tinta(Cat.opcion(datos, "colorSello"), 0.9)
    readonly property var lista: [
        ["夜の色", "星が落ちる、静かな街で", "展示中"], ["冬の音", "白い息と、遠い鐘の声", "冬季限定"], ["春の夢", "桜の下で、また会えたら", "特別編"],
        ["秋の道", "赤い葉と、ひとりの帰り道", "限定版"], ["雨の詩", "窓をたたく、やさしい雨の声", "第一章"], ["海の光", "波の向こうに、まだ明日がある", "展示中"],
        ["月の影", "眠らない街を、月が見ている", "夜限定"], ["夏の風", "青い空と、終わりのない午後", "夏季号"], ["色の界", "ひとつの画面に、ひとつの世界", "色界"],
        ["静かな火", "消えない光を、胸の奥に", "第二章"], ["星の駅", "最後の電車と、ふたりの約束", "特別編"], ["花の雪", "散る桜は、春の雪のよう", "春季号"]]
    readonly property int dia: Math.floor((Reloj.fecha.getTime() - Reloj.fecha.getTimezoneOffset() * 60000) / 86400000)
    // propio: «título | verso»; si no, el del día
    readonly property var poema: {
        const t = (Cat.opcion(datos, "texto") || "").trim()
        if (t) { const p = t.split("|"); return [p[0].trim(), (p[1] || "").trim(), (Cat.opcion(datos, "sello") || "").trim()] }
        const d = lista[dia % lista.length]
        return [d[0], d[1], (Cat.opcion(datos, "sello") || "").trim() || d[2]]
    }
    // en vertical, la coma y el punto japoneses tienen su propia forma (arriba a la derecha de la casilla)
    function vertical(s) { return Array.from(s.replace(/、/g, "︑").replace(/。/g, "︒").replace(/ /g, "")) }
    implicitWidth: fila.implicitWidth; implicitHeight: fila.implicitHeight

    Row {
        id: fila
        spacing: raiz.tam * 0.35; layoutDirection: Qt.RightToLeft   // se lee de derecha a izquierda
        // título (derecha), verso (al lado), sello (a la izquierda)
        Column {
            Repeater { model: raiz.vertical(raiz.poema[0])
                Texto { required property string modelData; text: modelData; font.pixelSize: raiz.tam; color: raiz.col
                    font.family: "Noto Serif CJK JP"; font.weight: Font.Medium; height: raiz.tam * 1.12; horizontalAlignment: Text.AlignHCenter
                    width: raiz.tam * 1.05; style: Text.Raised; styleColor: Fondo.sombraTinta } }
        }
        Column {
            visible: raiz.poema[1] !== ""
            y: raiz.tam * 0.15
            Repeater { model: raiz.vertical(raiz.poema[1])
                Texto { required property string modelData; text: modelData; font.pixelSize: Math.round(raiz.tam * 0.32); color: raiz.colVerso
                    font.family: "Noto Serif CJK JP"; height: raiz.tam * 0.4; width: raiz.tam * 0.36; horizontalAlignment: Text.AlignHCenter } }
        }
        Item {
            visible: Cat.opcion(raiz.datos, "verSello") && raiz.poema[2] !== ""
            width: sello.width; height: raiz.tam * 1.2
            Rectangle {
                id: sello
                width: raiz.tam * 0.42; height: letrasSello.height + raiz.tam * 0.2
                color: "transparent"; border.width: 1.5; border.color: raiz.colSello
                Column {
                    id: letrasSello; anchors.centerIn: parent
                    Repeater { model: raiz.vertical(raiz.poema[2]).slice(0, 4)
                        Texto { required property string modelData; text: modelData; font.pixelSize: Math.round(raiz.tam * 0.2); color: raiz.colSello
                            font.family: "Noto Serif CJK JP"; font.weight: Font.Bold; width: sello.width; horizontalAlignment: Text.AlignHCenter } }
                }
            }
        }
    }
}
