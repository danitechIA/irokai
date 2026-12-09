import QtQuick
import "../../nucleo"
import "../../componentes"
import "Catalogo.js" as Cat
import "../../servicios"

// Phrase of the day: Japanese proverbs (traditional, no author) with their translation
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 360; implicitHeight: col.implicitHeight + 36
    readonly property var lista: [
        ["七転び八起き", "Cae siete veces, levántate ocho."], ["猿も木から落ちる", "Hasta los monos se caen de los árboles."],
        ["石の上にも三年", "Tres años sobre una piedra (la constancia lo calienta todo)."], ["井の中の蛙大海を知らず", "La rana del pozo no conoce el océano."],
        ["花より団子", "Mejor dulces que flores (lo práctico antes que lo bonito)."], ["急がば回れ", "Si tienes prisa, da un rodeo."],
        ["塵も積もれば山となる", "Hasta el polvo, acumulado, se hace montaña."], ["一期一会", "Un encuentro, una oportunidad: cada momento es único."],
        ["十人十色", "Diez personas, diez colores."], ["雨降って地固まる", "Tras la lluvia, la tierra se endurece."],
        ["継続は力なり", "Continuar es poder."], ["知らぬが仏", "No saber es ser un buda (la ignorancia es tranquila)."],
        ["出る杭は打たれる", "El clavo que sobresale se lleva el martillazo."], ["案ずるより産むが易し", "Hacerlo es más fácil que preocuparse."],
        ["初心忘るべからず", "No olvides el espíritu del principiante."], ["笑う門には福来る", "La suerte llega a la casa donde se ríe."],
        ["千里の道も一歩から", "Un camino de mil leguas empieza con un paso."], ["百聞は一見に如かず", "Mejor verlo una vez que oírlo cien."],
        ["失敗は成功のもと", "El fracaso es la semilla del éxito."], ["時は金なり", "El tiempo es oro."]]
    readonly property int dia: Math.floor((Reloj.fecha.getTime() - Reloj.fecha.getTimezoneOffset() * 60000) / 86400000)
    readonly property var f: lista[dia % lista.length]
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        id: col; x: 18; y: 18; width: parent.width - 36; spacing: 6
        Texto { text: raiz.f[0]; font.pixelSize: 24; font.weight: Font.Bold; color: raiz.ac; width: parent.width; wrapMode: Text.Wrap }
        Texto { text: raiz.f[1]; width: parent.width; wrapMode: Text.Wrap; color: Paleta.texto }
    }
}
