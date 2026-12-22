import QtQuick
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat
import "../../nucleo/Estaciones.js" as Estaciones
import "../../servicios"

// Kanji of the day: a different one each day, with its reading and meaning
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 220; implicitHeight: Math.max(250, col.implicitHeight + 24)      // (large text cut the first and last lines)
    readonly property var lista: [
        ["色", "iro · shiki", "color"], ["界", "kai", "mundo, frontera"], ["日", "hi · nichi", "sol, día"], ["月", "tsuki · getsu", "luna, mes"],
        ["火", "hi · ka", "fuego"], ["水", "mizu · sui", "agua"], ["木", "ki · moku", "árbol"], ["金", "kane · kin", "oro, dinero"],
        ["土", "tsuchi · do", "tierra"], ["山", "yama · san", "montaña"], ["川", "kawa · sen", "río"], ["空", "sora · kū", "cielo, vacío"],
        ["雨", "ame · u", "lluvia"], ["雪", "yuki · setsu", "nieve"], ["風", "kaze · fū", "viento"], ["花", "hana · ka", "flor"],
        ["桜", "sakura", "cerezo"], ["夢", "yume · mu", "sueño"], ["心", "kokoro · shin", "corazón, mente"], ["愛", "ai", "amor"],
        ["光", "hikari · kō", "luz"], ["影", "kage · ei", "sombra"], ["夜", "yoru · ya", "noche"], ["朝", "asa · chō", "mañana"],
        ["星", "hoshi · sei", "estrella"], ["海", "umi · kai", "mar"], ["森", "mori · shin", "bosque"], ["石", "ishi · seki", "piedra"],
        ["道", "michi · dō", "camino"], ["力", "chikara · ryoku", "fuerza"], ["和", "wa", "armonía, paz"], ["静", "shizuka · sei", "calma"],
        ["友", "tomo · yū", "amigo"], ["人", "hito · jin", "persona"], ["生", "ikiru · sei", "vida, nacer"], ["時", "toki · ji", "tiempo, hora"],
        ["音", "oto · on", "sonido"], ["楽", "tanoshii · gaku", "alegría, música"], ["新", "atarashii · shin", "nuevo"], ["今", "ima · kon", "ahora"],
        ["学", "manabu · gaku", "aprender"], ["本", "hon", "libro, origen"], ["龍", "ryū", "dragón"], ["猫", "neko · byō", "gato"],
        ["犬", "inu · ken", "perro"], ["鳥", "tori · chō", "pájaro"], ["魚", "sakana · gyo", "pez"], ["春", "haru · shun", "primavera"],
        ["夏", "natsu · ka", "verano"], ["秋", "aki · shū", "otoño"], ["冬", "fuyu · tō", "invierno"], ["白", "shiro · haku", "blanco"],
        ["黒", "kuro · koku", "negro"], ["赤", "aka · seki", "rojo"], ["青", "ao · sei", "azul"], ["緑", "midori · ryoku", "verde"],
        ["刀", "katana · tō", "espada"], ["侍", "samurai · ji", "samurái, servir"], ["忍", "shinobu · nin", "aguantar, ocultarse"], ["禅", "zen", "zen, meditación"]]
    readonly property int dia: Math.floor((Reloj.fecha.getTime() - Reloj.fecha.getTimezoneOffset() * 60000) / 86400000)
    readonly property var k: Estaciones.delDia(lista, dia, Estaciones.de(Reloj.fecha, Tiempo.datos ? Tiempo.datos.lat : 0), Estaciones.porTitulo)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        id: col; anchors.centerIn: parent; spacing: 4
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.t("Kanji del día"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.k[0]; font.pixelSize: 110; color: raiz.ac; font.weight: Font.Bold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.k[1]; font.weight: Font.DemiBold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.t(raiz.k[2]); color: Paleta.suave }
    }
}
