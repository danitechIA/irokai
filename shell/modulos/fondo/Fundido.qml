import QtQuick
import "../../nucleo"
import "../../servicios"

// Fundido entre dos imágenes de fondo (lo usa Escritorio.qml). Un Item normal: así se prueba sin pantalla
// (dev/ci/pruebas/test_fondo_fundido.py, con cambios muy seguidos).
Item {
    id: raiz
    property string ruta: ""
    onRutaChanged: cambiar()
    Component.onCompleted: cambiar()
    // Fundido entre dos capas. «arriba» es la que se ve entera: NUNCA se toca hasta que la nueva ha entrado del todo.
    // (Antes, con varios Super+N seguidos, la siguiente imagen se cargaba en la capa que estaba en pantalla —se quedaba
    // negra mientras cargaba— y al acabar la otra se vaciaba la más nueva: fondo negro o el de antes.)
    property var arriba: null
    property string pedida: ""

    function cambiar() {
        pedida = ruta ? String(Irokai.url(ruta)) : ""
        if (arriba && String(arriba.source) === pedida) {            // volvió a la que ya se ve: la otra se suelta
            const otra = arriba === a ? b : a; otra.entrar.stop(); otra.opacity = 0; otra.source = ""; otra.z = 0; return }
        const capa = arriba === a ? b : a                          // siempre la que NO se ve
        if (String(capa.source) === pedida && capa.status === Image.Ready) { capa.mostrar(); return }
        capa.entrar.stop(); capa.opacity = 0; capa.z = 0
        capa.source = pedida
    }
    function entro(capa) {
        if (String(capa.source) !== pedida) return                 // (una vieja que acabó tarde: no tapa la nueva)
        const otra = capa === a ? b : a
        capa.z = 1; arriba = capa
        otra.opacity = 0; otra.source = ""; otra.z = 0             // solo una imagen en memoria en reposo
    }

    component Capa: Image {
        id: capa
        property alias entrar: entrar
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; smooth: true
        sourceSize: Qt.size(raiz.width * 1.0, raiz.height * 1.0)
        opacity: 0
        // en el nivel «ligero» (modo ahorro o «irokai rendimiento ligero») el fondo cambia sin transición, como en 2.x
        readonly property string tr: Rendimiento.nivel === "ligero" ? "ninguna" : Fondo.transicion
        readonly property int dur: tr === "ninguna" ? 1 : Ajustes.a.fondoDuracion
        transform: Translate { id: desliz; x: 0 }
        function mostrar() { if (String(source) !== raiz.pedida) return; z = 2; entrar.restart() }
        onStatusChanged: if (status === Image.Ready && source != "") mostrar()
        ParallelAnimation {
            id: entrar
            NumberAnimation { target: capa; property: "opacity"; from: capa.tr === "deslizar" ? 1 : 0; to: 1; easing.type: Easing.InOutQuad; duration: capa.dur }
            NumberAnimation { target: capa; property: "scale"; from: capa.tr === "zoom" ? 1.15 : capa.tr === "fundido" ? 1.04 : 1; to: 1; easing.type: Easing.OutCubic
                duration: Math.round(capa.dur * 1.4) }
            NumberAnimation { target: desliz; property: "x"; from: capa.tr === "deslizar" ? raiz.width : 0; to: 0; easing.type: Easing.OutCubic; duration: capa.dur }
            onFinished: raiz.entro(capa)
        }
    }
    // Respaldo: sin ninguna imagen que se pueda ver (el fondo se borró, el archivo de estado está dañado, una ruta mala)
    // un degradado con tus colores en vez del escritorio negro (auditoría de robustez)
    Rectangle {
        anchors.fill: parent; z: -1
        visible: !raiz.arriba || raiz.arriba.status !== Image.Ready
        gradient: Gradient { orientation: Gradient.Vertical
            GradientStop { position: 0; color: Paleta.fondo } GradientStop { position: 1; color: Paleta.acentoCaja } }
    }
    Capa { id: a }
    Capa { id: b }
}
