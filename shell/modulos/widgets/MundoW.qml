import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// World clocks: several cities with their time, whether it's day or night and the hour difference from you.
// Cities: "Tokio, Nueva York, Londres" (well-known ones, with real daylight saving), "Mi oficina America/Chicago"
// (any system time zone) or a fixed UTC offset: "Base 5.5".
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property var pedidas: String(Cat.opcion(datos, "ciudades") || "").split(",").map(x => x.trim()).filter(x => x).map(x => Husos.leer(x)).filter(x => x).slice(0, 6)
    readonly property var zonas: pedidas.filter(x => x.zona).map(x => x.zona)
    onZonasChanged: Qt.callLater(() => Husos.pedir(raiz.zonas))
    readonly property var perdidas: pedidas.filter(x => x.zona && Husos.miradas.includes(x.zona) && Husos.desfases[x.zona] === undefined).map(x => x.n)
    readonly property var ciudades: pedidas.map(x => x.zona ? (Husos.desfases[x.zona] !== undefined ? { n: x.n, z: Husos.desfases[x.zona] } : null) : x).filter(x => x)
    readonly property int altoFila: Math.round(40 * Math.max(1, Estilo.escala))
    implicitWidth: 260; implicitHeight: 40 + Math.max(1, ciudades.length) * (altoFila + 2) + (perdidas.length && ciudades.length ? 20 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 12; text: Idioma.t("Relojes del mundo"); font.pixelSize: 10; color: raiz.ac }
    Column {
        x: 16; y: 32; width: parent.width - 32; spacing: 2
        Repeater {
            model: raiz.ciudades
            Item {
                id: c
                required property var modelData
                readonly property date d: Husos.hora(modelData.z)
                readonly property bool dia: d.getHours() >= 7 && d.getHours() < 20
                readonly property real dif: modelData.z - Husos.local
                width: parent.width; height: raiz.altoFila
                Icono { anchors.verticalCenter: parent.verticalCenter; text: c.dia ? "󰖙" : "󰖔"; tam: 18; color: c.dia ? raiz.ac : Paleta.suave }
                Column {
                    x: 30; anchors.verticalCenter: parent.verticalCenter
                    Texto { text: c.modelData.n; font.weight: Font.DemiBold }
                    Texto { text: c.dif === 0 ? Idioma.t("Tu hora") : (c.dif > 0 ? "+" : "") + c.dif + " h" + (c.d.getDate() !== Reloj.fecha.getDate() ? (c.dif > 0 ? Idioma.t(" · mañana") : Idioma.t(" · ayer")) : "")
                        font.pixelSize: 11; color: Paleta.suave }
                }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(c.d, Ajustes.a.reloj24 ? "HH:mm" : "h:mm AP"); font.pixelSize: 24; font.weight: Estilo.pesoTitulos; font.family: Estilo.fuenteTitulo }
            }
        }
        Texto { visible: raiz.perdidas.length > 0; width: parent.width; elide: Text.ElideRight; font.pixelSize: 11; color: Paleta.suave; text: Idioma.t("No encuentro: ") + raiz.perdidas.join(", ") }
        Texto { visible: raiz.ciudades.length === 0 && raiz.perdidas.length === 0; text: Idioma.t("Escribe ciudades en sus opciones: «Tokio, Nueva York, Londres»"); color: Paleta.suave; font.pixelSize: 11; width: parent.width; wrapMode: Text.Wrap }
    }
}
