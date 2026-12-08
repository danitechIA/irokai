import QtQuick
import QtQuick.Layouts
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Tiempo: tarjeta (ahora y la semana), horas (las próximas horas en una tira) o mínimo (icono y grados, sin caja).
// Opciones: días de previsión, viento y humedad, mínimas, salida y puesta de sol.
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

    // Tarjeta: ahora y los próximos días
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
    // Horas: ahora arriba y una tira con las próximas horas (temperatura y lluvia)
    ColumnLayout {
        visible: raiz.v === "horas"
        anchors.fill: parent; anchors.margins: 16; spacing: 8
        Cabecera { Layout.fillWidth: true }
        Ahora {}
        // tira de horas: columnas del mismo ancho (con RowLayout se quedaban apretadas a la izquierda)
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
    // Mínimo: solo icono, grados y estado, sin caja (para encima del fondo)
    Row {
        id: minimo
        visible: raiz.v === "minimal"; spacing: 14
        Icono { anchors.verticalCenter: parent.verticalCenter; text: raiz.hay ? Tiempo.icono(raiz.t.actual.codigo, raiz.t.actual.dia) : "󰖐"; tam: 56; color: raiz.ac }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            // sin caja va encima del fondo: siempre claro y con sombra (los colores de la paleta, en modo claro, no se leían)
            Texto { text: raiz.hay ? raiz.t.actual.temp + "°" : "--"; font.pixelSize: 64; font.weight: Font.Light; font.family: Estilo.fuenteTitulo
                color: Fondo.tinta(0.95); style: Text.Raised; styleColor: Fondo.sombraTinta }
            Texto { text: raiz.hay ? Tiempo.texto(raiz.t.actual.codigo) + " · " + raiz.t.ciudad + (Tiempo.antiguedad() ? " · " + Tiempo.antiguedad() : "") : ""; font.pixelSize: 13
                color: Fondo.tinta(0.8); style: Text.Raised; styleColor: Fondo.sombraTinta }
        }
    }
}
