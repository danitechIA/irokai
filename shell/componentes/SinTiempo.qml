import QtQuick
import "../nucleo"
import "../servicios"

// What the weather shows while it has nothing to show: why, and the button that solves it (choose a city, or try again).
// It used to be a "--", or an empty card with no reason given.
Column {
    id: raiz
    property bool compacto: false
    property color tinta: Paleta.texto
    property color apagada: Paleta.suave
    spacing: Math.round((compacto ? 6 : 10) * Estilo.aire)
    Icono { anchors.horizontalCenter: parent.horizontalCenter; visible: !raiz.compacto; text: Tiempo.sinCiudad ? "󰍎" : Tiempo.error ? "󰖪" : "󰖐"; tam: Math.round(34 * Estilo.escala); color: raiz.apagada }
    Texto {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, raiz.parent ? raiz.parent.width - 24 : implicitWidth)
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: raiz.tinta
        text: Tiempo.error || Idioma.t("Mirando el tiempo…")
    }
    Boton {
        anchors.horizontalCenter: parent.horizontalCenter; visible: Tiempo.error !== ""
        icono: Tiempo.sinCiudad ? "󰍎" : "󰑐"; texto: Tiempo.sinCiudad ? Idioma.t("Elegir ciudad") : Idioma.t("Reintentar")
        onPulsado: Tiempo.arreglar()
    }
}
