import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Letra de la canción sobre el fondo: unas pocas líneas alrededor de la que suena, la actual en el color del acento.
// Usa el servicio Letras (LRCLIB); solo lo pide mientras el widget se ve (como las barras con el visualizador).
Item {
    id: raiz
    property var datos: ({})
    readonly property int n: Cat.opcion(datos, "lineas")
    readonly property int tam: Cat.opcion(datos, "tamano")
    readonly property string alin: Cat.opcion(datos, "alineacion")
    readonly property bool cursiva: Cat.opcion(datos, "cursiva")
    readonly property int ancho: Cat.opcion(datos, "ancho")
    function tinta(c, a) { return c === "acento" ? Paleta.alfa(Paleta.acento, a) : c === "secundario" ? Paleta.alfa(Paleta.secundario, a)
                              : c === "terciario" ? Paleta.alfa(Paleta.terciario, a) : c === "negro" ? Qt.rgba(0.07, 0.07, 0.08, a)
                              : c === "blanco" ? Qt.rgba(1, 1, 1, a) : Fondo.tinta(a) }
    readonly property string cTexto: Cat.opcion(datos, "colorTexto")
    readonly property string cActual: Cat.opcion(datos, "colorActual")
    readonly property bool hayLetra: Letras.lineas.length > 0
    visible: !Cat.opcion(datos, "soloConMusica") || (Musica.actual !== null && hayLetra)
    implicitWidth: ancho; implicitHeight: col.implicitHeight

    // pide la letra solo a la vista (ventanas encima o widgets ocultos = no se consulta la posición del reproductor)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    property bool pide: false
    function pedirla(si) { if (si !== pide) { Letras.usuarios += si ? 1 : -1; pide = si } }
    onALaVistaChanged: pedirla(aLaVista)
    Component.onCompleted: pedirla(aLaVista)
    Component.onDestruction: pedirla(false)

    // las líneas que se ven: la actual en el centro (o arriba, si es el principio de la canción)
    readonly property var ventanaLineas: {
        const L = Letras.lineas, a = Math.max(0, Letras.actual), mitad = Math.floor(n / 2)
        const desde = Math.max(0, Math.min(a - mitad, L.length - n))
        const out = []
        for (let i = desde; i < Math.min(L.length, desde + n); i++) out.push({ i: i, texto: L[i].texto })
        return out
    }
    readonly property int hAlin: alin === "izquierda" ? Text.AlignLeft : alin === "derecha" ? Text.AlignRight : Text.AlignHCenter

    Column {
        id: col
        width: raiz.ancho; spacing: raiz.tam * 0.35
        Repeater {
            model: raiz.hayLetra ? raiz.ventanaLineas : []
            Texto {
                required property var modelData
                readonly property bool esta: modelData.i === Letras.actual
                readonly property int dist: Math.abs(modelData.i - Letras.actual)
                width: col.width; wrapMode: Text.Wrap; horizontalAlignment: raiz.hAlin
                text: modelData.texto
                font.pixelSize: esta ? Math.round(raiz.tam * 1.12) : raiz.tam
                font.italic: raiz.cursiva; font.weight: esta ? Font.DemiBold : Font.Normal
                color: esta ? raiz.tinta(raiz.cActual, 0.98) : raiz.tinta(raiz.cTexto, Math.max(0.35, 0.85 - dist * 0.15))
                style: Text.Raised; styleColor: Fondo.sombraTinta
            }
        }
        // sin letra: una línea discreta (solo si no se oculta sin música)
        Texto {
            visible: !raiz.hayLetra; width: col.width; horizontalAlignment: raiz.hAlin
            font.pixelSize: raiz.tam * 0.8; font.italic: raiz.cursiva; color: raiz.tinta(raiz.cTexto, 0.55)
            text: !Musica.actual ? "♪  pon música para ver la letra" : Letras.estado === "buscando" ? "♪  buscando la letra…" : "♪  sin letra para esta canción"
        }
    }
}
