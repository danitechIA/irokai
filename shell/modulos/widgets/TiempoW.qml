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
    readonly property var hoy: Tiempo.hoy
    implicitWidth: v === "minimal" ? minimo.implicitWidth : v === "horas" ? Math.max(300, 32 + nHoras * 52) : Math.max(260, 70 + dias * 54)
    implicitHeight: v === "minimal" ? minimo.implicitHeight : v === "horas" ? 196 : (dias > 0 ? 170 : 116) + (minimas && dias > 0 ? 14 : 0) + (sol ? 18 : 0)
    Tarjeta { anchors.fill: parent; visible: raiz.v !== "minimal" && raiz.datos.fondo !== false; sombra: false }

    component Cabecera: RowLayout {
        Texto { text: Idioma.t("Tiempo"); font.pixelSize: 10; color: raiz.ac }
        Texto { text: raiz.hay ? raiz.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : (Tiempo.error || Idioma.t("Sin datos")); font.pixelSize: 10; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight }
        Texto { visible: raiz.hay && !!raiz.hoy; text: raiz.hoy ? "↑" + Tiempo.grados(raiz.hoy.max) + " ↓" + Tiempo.grados(raiz.hoy.min) : ""; font.pixelSize: 10; color: Paleta.suave }
    }
    component Ahora: RowLayout {
        spacing: 12
        Icono { text: raiz.hay ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 42; color: raiz.ac }
        Texto { text: raiz.hay ? Tiempo.grados(raiz.t.actual.temp) : ""; font.pixelSize: 44; font.family: Estilo.fuenteTitulo }
        ColumnLayout { spacing: 0
            Texto { text: raiz.hay ? Tiempo.texto(raiz.t.actual.codigo) : ""; font.bold: true }
            Texto { visible: raiz.detalles; text: raiz.hay ? Idioma.t("VIENTO ") + raiz.t.actual.viento + " · HUM " + raiz.t.actual.humedad + "%" : ""; color: Paleta.suave; font.pixelSize: 10 }
            Texto { visible: raiz.detalles && raiz.hay; text: raiz.hay ? Idioma.t("SENSACIÓN ") + Tiempo.grados(raiz.t.actual.sensacion) : ""; color: Paleta.suave; font.pixelSize: 10 } }
    }
    component Sol: RowLayout {
        visible: raiz.sol && !!raiz.hoy; spacing: 14
        Texto { text: raiz.hoy ? "󰖜 " + Reloj.deTexto(raiz.hoy.sale) : ""; font.pixelSize: 11; color: Paleta.suave }
        Texto { text: raiz.hoy ? "󰖛 " + Reloj.deTexto(raiz.hoy.pone) : ""; font.pixelSize: 11; color: Paleta.suave }
    }

    // nothing yet: why, and the button that solves it
    SinTiempo { anchors.centerIn: parent; visible: !raiz.hay && raiz.v !== "minimal"; compacto: raiz.height < 150 }
    // Card: now and the next days
    ColumnLayout {
        visible: raiz.v === "tarjeta" && raiz.hay
        anchors.fill: parent; anchors.margins: 16; spacing: 6
        Cabecera { Layout.fillWidth: true }
        Ahora {}
        Sol {}
        // (equal-width columns: with a RowLayout they bunched up on the left)
        Row {
            id: semana
            Layout.fillWidth: true; Layout.preferredHeight: raiz.minimas ? 62 : 48; visible: raiz.dias > 0
            Repeater {
                id: proximos
                model: raiz.hay && raiz.v === "tarjeta" ? Tiempo.dias.slice(1, 1 + raiz.dias) : []
                Column {
                    required property var modelData
                    width: semana.width / Math.max(1, proximos.count); spacing: 0
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Idioma.fecha(new Date(modelData.fecha + "T12:00"), "ddd"); font.pixelSize: 10; color: Paleta.suave }
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.icono(modelData.codigo); tam: 16 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.grados(modelData.max); font.pixelSize: 11; color: raiz.ac }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; visible: raiz.minimas; text: Tiempo.grados(modelData.min); font.pixelSize: 10; color: Paleta.suave }
                }
            }
        }
    }
    // Hours: now on top and a strip with the next hours (temperature and rain)
    ColumnLayout {
        visible: raiz.v === "horas" && raiz.hay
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
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Ajustes.a.reloj24 ? modelData.hora.slice(0, 2) + "h" : Reloj.deTexto(modelData.hora).replace(":00", ""); font.pixelSize: 10; color: Paleta.suave }
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.icono(modelData.codigo, modelData.dia); tam: 16 }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.grados(modelData.temp); font.pixelSize: 12; color: raiz.ac }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: (modelData.lluvia || 0) + "%"; font.pixelSize: 9; color: Paleta.suave; opacity: modelData.lluvia > 0 ? 1 : 0.35 }
                }
            }
        }
    }
    MouseArea { anchors.fill: minimo; enabled: minimo.visible && Tiempo.error !== "" && !raiz.hay; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: Tiempo.arreglar() }
    // Minimal: just icon, degrees and condition, no box (to sit on the wallpaper)
    Row {
        id: minimo
        visible: raiz.v === "minimal"; spacing: 14
        Icono { anchors.verticalCenter: parent.verticalCenter; text: raiz.hay ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 56; color: Fondo.legible(raiz.ac, raiz.datos) }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            // no box means it sits on the wallpaper: always light with a shadow (palette colours were unreadable in light mode)
            Texto { visible: raiz.hay; text: raiz.hay ? Tiempo.grados(raiz.t.actual.temp) : ""; font.pixelSize: 64; font.weight: Font.Light; font.family: Estilo.fuenteTitulo
                color: Fondo.tinta(0.95, raiz.datos); style: Text.Raised; styleColor: Fondo.sombraTinta(raiz.datos) }
            Texto { text: raiz.hay ? Tiempo.texto(raiz.t.actual.codigo) + " · " + raiz.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : (Tiempo.error || Idioma.t("Mirando el tiempo…")); font.pixelSize: 13
                color: Fondo.tinta(0.8, raiz.datos); style: Text.Raised; styleColor: Fondo.sombraTinta(raiz.datos) }
        }
    }
}
