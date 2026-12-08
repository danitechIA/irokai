import QtQuick
import "../nucleo"

// Panel de cristal: translúcido con desenfoque detrás, borde de luz, sombra amplia y suave, esquinas de 26 px
Item {
    id: raiz
    objectName: "tarjeta"            // (Panel.qml la busca para pegarla a la barra o al marco)
    property string pegada: ""
    property bool sombra: true
    property real opacidad: Rendimiento.vidrio ? Estilo.opacidadPanel : Math.max(0.96, Estilo.opacidadPanel)     // sin efectos (juego, batería) no hay desenfoque: casi opaco
    property color neon: Paleta.acento
    property bool textura: false
    property bool degradado: true
    property real radius: Math.round(Estilo.radio * 1.45)
    property bool estrellas: true
    // «Esquinas hacia fuera» (panelOrejas): pegada al marco o a la barra, sin borde ni sombra y con las dos esquinas
    // curvas que la unen al borde (como los cajones de «Riel»)
    readonly property bool orejas: pegada !== "" && Ajustes.a.panelOrejas
    Chaflan {
        anchors.fill: parent; corte: raiz.radius / 1.35; pegada: raiz.pegada
        relleno: Paleta.alfa(Paleta.fondo, raiz.opacidad)
        // «Borde de los paneles» (panelBorde): la línea de luz del cristal o una de 2 px del primario (como «Texto»)
        borde: Ajustes.a.panelBorde === "acento" ? Paleta.acento : Paleta.brilloBorde
        grosor: raiz.orejas ? 0 : Ajustes.a.panelBorde === "acento" ? 2 : 1
        brillo: raiz.sombra && Estilo.sombras && !raiz.orejas
    }
    Orejas { lado: raiz.orejas ? raiz.pegada : ""; r: raiz.radius; color: Paleta.alfa(Paleta.fondo, raiz.opacidad) }
    // brillo de cristal arriba
    Rectangle {
        anchors.fill: parent; radius: raiz.radius; color: "transparent"
        topLeftRadius: raiz.pegada === "arriba" || raiz.pegada === "izquierda" ? 0 : radius
        topRightRadius: raiz.pegada === "arriba" || raiz.pegada === "derecha" ? 0 : radius
        bottomLeftRadius: raiz.pegada === "abajo" || raiz.pegada === "izquierda" ? 0 : radius
        bottomRightRadius: raiz.pegada === "abajo" || raiz.pegada === "derecha" ? 0 : radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.06) }
            GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0) } }
    }
    // estrellitas quietas (Centro → Diseño → «Estrellas en los paneles»)
    Estrellas { anchors.fill: parent; visible: raiz.estrellas && Ajustes.a.panelEstrellas; semilla: Math.round(raiz.width + raiz.height) }
}
