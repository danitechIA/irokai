import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Weather: card (now and the week), hours (the next hours in a strip) or minimal (icon and degrees, no box).
// Options: forecast days, wind and humidity, lows, sunrise and sunset.
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string v: datos.variante || "tarjeta"
    readonly property int dias: Cat.opcion(datos, "dias")
    readonly property int nHoras: Cat.opcion(datos, "horas")
    readonly property bool detalles: Cat.opcion(datos, "detalles")
    readonly property bool minimas: Cat.opcion(datos, "minimas")
    readonly property bool sol: Cat.opcion(datos, "sol")
    readonly property var t: Tiempo.datos
    readonly property bool hay: Tiempo.hay && t !== null
    readonly property var hoy: hay && t.dias && t.dias.length ? t.dias[0] : null
    implicitWidth: v === "minimal" ? minimo.implicitWidth : v === "horas" ? Math.max(300, 32 + nHoras * 52) : Math.max(260, 70 + dias * 54)
    implicitHeight: v === "minimal" ? minimo.implicitHeight : v === "horas" ? 196 : (dias > 0 ? 170 : 116) + (minimas && dias > 0 ? 14 : 0) + (sol ? 18 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.v !== "minimal" && raiz.datos.fondo !== false; sombra: false }

    component Cabecera: RowLayout {
        Texto { text: "Tiempo"; font.pixelSize: 10; color: raiz.ac }
        Texto { text: raiz.hay ? raiz.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : (Tiempo.error || "Sin datos"); font.pixelSize: 10; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight }
        Texto { visible: raiz.hay && !!raiz.hoy; text: raiz.hoy ? "↑" + raiz.hoy.max + "° ↓" + raiz.hoy.min + "°" : ""; font.pixelSize: 10; color: Paleta.suave }
    }
    component Ahora: RowLayout {
        spacing: 12
        Icono { text: raiz.hay ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 42; color: raiz.ac }
        Texto { text: raiz.hay ? raiz.t.actual.temp + "°" : "--"; font.pixelSize: 44; font.family: Estilo.fuenteTitulo }
        ColumnLayout { spacing: 0
            Texto { text: raiz.hay ? Tiempo.texto(raiz.t.actual.codigo) : ""; font.bold: true }
            Texto { visible: raiz.detalles; text: raiz.hay ? "VIENTO " + raiz.t.actual.viento + " · HUM " + raiz.t.actual.humedad + "%" : ""; color: Paleta.suave; font.pixelSize: 10 }
            Texto { visible: raiz.detalles && raiz.hay; text: raiz.hay ? "SENSACIÓN " + raiz.t.actual.sensacion + "°" : ""; color: Paleta.suave; font.pixelSize: 10 } }
    }
    component Sol: RowLayout {
        visible: raiz.sol && !!raiz.hoy; spacing: 14
        Texto { text: raiz.hoy ? "󰖜 " + raiz.hoy.sale : ""; font.pixelSize: 11; color: Paleta.suave }
        Texto { text: raiz.hoy ? "󰖛 " + raiz.hoy.pone : ""; font.pixelSize: 11; color: Paleta.suave }
    }

    // Card: now and the next days
    ColumnLayout {
        visible: raiz.v === "tarjeta"
        anchors.fill: parent; anchors.margins: 16; spacing: 6
        Cabecera { Layout.fillWidth: true }
        Ahora {}
        Sol {}
        RowLayout {
            Layout.fillWidth: true; spacing: 4; visible: raiz.dias > 0
            Repeater {
                model: raiz.hay && raiz.v === "tarjeta" ? raiz.t.dias.slice(1, 1 + raiz.dias) : []
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: 0
                    Texto { Layout.alignment: Qt.AlignHCenter; text: Qt.locale("es_ES").toString(new Date(modelData.fecha + "T12:00"), "ddd"); font.pixelSize: 10; color: Paleta.suave }
                    Icono { Layout.alignment: Qt.AlignHCenter; text: Tiempo.icono(modelData.codigo); tam: 15 }
                    Texto { Layout.alignment: Qt.AlignHCenter; text: modelData.max + "°"; font.pixelSize: 11; color: raiz.ac }
                    Texto { Layout.alignment: Qt.AlignHCenter; visible: raiz.minimas; text: modelData.min + "°"; font.pixelSize: 10; color: Paleta.suave }
                }
            }
        }
    }
    // Hours: now on top and a strip with the next hours (temperature and rain)
    ColumnLayout {
        visible: raiz.v === "horas"
        anchors.fill: parent; anchors.margins: 16; spacing: 8
        Cabecera { Layout.fillWidth: true }
        Ahora {}
        // hour strip: equal-width columns (with a RowLayout they bunched up on the left)
        Row {
            id: tira
            Layout.fillWidth: true; Layout.preferredHeight: 64
            Repeater {
                id: horas
                model: raiz.hay && raiz.v === "horas" && raiz.t.horas ? Tiempo.proximas(1 + raiz.nHoras).slice(1) : []
                Column {
                    required property var modelData
                    width: tira.width / Math.max(1, horas.count); spacing: 2
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hora.slice(0, 2) + "h"; font.pixelSize: 10; color: Paleta.suave }
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.icono(modelData.codigo, modelData.dia); tam: 16 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.temp + "°"; font.pixelSize: 12; color: raiz.ac }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: (modelData.lluvia || 0) + "%"; font.pixelSize: 9; color: Paleta.suave; opacity: modelData.lluvia > 0 ? 1 : 0.35 }
                }
            }
        }
    }
    // Minimal: just icon, degrees and condition, no box (to sit on the wallpaper)
    Row {
        id: minimo
        visible: raiz.v === "minimal"; spacing: 14
        Icono { anchors.verticalCenter: parent.verticalCenter; text: raiz.hay ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 56; color: raiz.ac }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            // no box means it sits on the wallpaper: always light with a shadow (palette colours were unreadable in light mode)
            Texto { text: raiz.hay ? raiz.t.actual.temp + "°" : "--"; font.pixelSize: 64; font.weight: Font.Light; font.family: Estilo.fuenteTitulo
                color: Fondo.tinta(0.95); style: Text.Raised; styleColor: Fondo.sombraTinta }
            Texto { text: raiz.hay ? Tiempo.texto(raiz.t.actual.codigo) + " · " + raiz.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : ""; font.pixelSize: 13
                color: Fondo.tinta(0.8); style: Text.Raised; styleColor: Fondo.sombraTinta }
        }
    }
}
