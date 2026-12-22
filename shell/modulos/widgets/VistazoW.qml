import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// "At a glance": the date and, below, the one thing that matters now: a running timer, your next event today, what's playing or the weather
Item {
    id: raiz
    property var datos: ({})
    readonly property color ac: Estilo.tono(Cat.tono(datos))
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property bool caja: Cat.opcion(datos, "fondo") === true
    readonly property int alinea: ({ izquierda: Text.AlignLeft, derecha: Text.AlignRight })[Cat.opcion(datos, "alineacion")] || Text.AlignHCenter
    readonly property var temporizador: Temporizadores.proximo
    readonly property var evento: { const ahora = Reloj.fecha.getTime() / 1000; return Agenda.eventos.length ? Agenda.proximos(1).find(e => e.ts - ahora < 86400) || null : null }
    readonly property bool cancion: Cat.opcion(datos, "musica") && !!Musica.actual && Musica.actual.isPlaying && !!Musica.actual.trackTitle
    // [icon, text, panel a click opens]
    readonly property var ahora: temporizador ? ["󰔟", (temporizador.etiqueta || temporizador.nombre || Idioma.t("Temporizador")) + " · " + Reloj.horaDe(new Date(temporizador.fin)), "enfoque"]
        : evento ? ["󰃭", (evento.todoDia ? "" : Reloj.horaDe(new Date(evento.ts * 1000)) + " · ") + evento.titulo, "hoy"]
        : cancion ? ["󰎈", Musica.actual.trackTitle + (Musica.actual.trackArtist ? " · " + Musica.actual.trackArtist : ""), "musica"]
        : Tiempo.hay ? [Tiempo.icono(Tiempo.datos.actual.codigo, Tiempo.datos.actual.dia), Tiempo.grados(Tiempo.datos.actual.temp) + " · " + Tiempo.texto(Tiempo.datos.actual.codigo), "clima"]
        : ["󰥔", Reloj.corta(Reloj.fecha), "hoy"]
    implicitWidth: Math.max(fecha.implicitWidth, Math.min(fila.implicitWidth, tam * 14)) + (caja ? 48 : 0)
    implicitHeight: fecha.implicitHeight + 6 + fila.height + (caja ? 36 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.caja; sombra: false }
    readonly property color tinta: caja ? Paleta.texto : Fondo.tinta(0.95, datos)
    Texto {
        id: fecha
        x: raiz.caja ? 24 : 0; y: raiz.caja ? 18 : 0; width: raiz.width - 2 * x; horizontalAlignment: raiz.alinea
        text: Estilo.fechaLarga(Reloj.fecha); font.pixelSize: raiz.tam; font.weight: Font.Medium; font.family: Estilo.fuenteTitulo
        color: raiz.tinta; style: contorno && !raiz.caja ? Text.Outline : raiz.caja ? Text.Normal : Text.Raised; styleColor: contorno ? Qt.rgba(0, 0, 0, 0.9) : Fondo.sombraTinta(raiz.datos)
    }
    Row {
        id: fila
        readonly property real sobra: raiz.width - 2 * fecha.x - width
        x: fecha.x + (raiz.alinea === Text.AlignLeft ? 0 : raiz.alinea === Text.AlignRight ? sobra : sobra / 2)
        anchors.top: fecha.bottom; anchors.topMargin: 6; spacing: Math.round(raiz.tam * 0.3)
        Icono { anchors.verticalCenter: parent.verticalCenter; text: raiz.ahora[0]; tam: raiz.tam * 0.66; color: raiz.caja ? raiz.ac : raiz.tinta }
        Texto { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, raiz.tam * 13); elide: Text.ElideRight; text: raiz.ahora[1]; font.pixelSize: Math.max(13, raiz.tam * 0.56)
            color: raiz.tinta; style: contorno && !raiz.caja ? Text.Outline : raiz.caja ? Text.Normal : Text.Raised; styleColor: contorno ? Qt.rgba(0, 0, 0, 0.9) : Fondo.sombraTinta(raiz.datos) }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Paneles.abrir(raiz.ahora[2], "") }
}
