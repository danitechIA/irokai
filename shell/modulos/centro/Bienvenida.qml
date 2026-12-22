import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S
import "../widgets/Catalogo.js" as Cat

// First steps (on first run and from Home → Welcome): 6 steps, every change shows immediately
Item {
    id: raiz
    property int paso: 0
    signal terminar()
    signal paletaElegida(string id)        // (also lets the mouse tests see the choice)
    onPaletaElegida: (id) => S.Centro.ponerPaleta(id)
    readonly property var titulos: [Idioma.t("Tus colores"), "Widgets", Idioma.t("Barra y dock"), Idioma.t("El tiempo"), Idioma.t("La pantalla"), Idioma.t("Lo esencial")]
    readonly property var textos: [Idioma.t("Los del fondo cambian con cada imagen; una paleta se queda siempre. Luego puedes crear la tuya en Colores."),
        Idioma.t("Un pack pone varios de una vez. Luego los mueves con Super+Shift+E."),
        Idioma.t("Dónde quieres la barra y cómo se comporta el dock."), Idioma.t("Para el panel Hoy y el widget del tiempo."),
        Idioma.t("Cuida tus ojos por la noche y ajusta el tamaño."), Idioma.t("Unas pocas teclas y ya lo controlas todo.")]
    readonly property int ultimo: titulos.length - 1
    function siguiente() { if (paso < ultimo) paso++; else terminar() }
    ColumnLayout {
        anchors.fill: parent; spacing: 18
        // Progress
        Row {
            spacing: 6
            Repeater { model: raiz.titulos.length
                Rectangle { required property int index; width: index === raiz.paso ? 34 : 10; height: 10; radius: Math.round(5 * Estilo.radioPeq / 12)
                    color: index <= raiz.paso ? Paleta.acento : Paleta.velo(0.15)
                    Behavior on width { SpringAnimation { spring: 3; damping: 0.35 } } } }
        }
        ColumnLayout {
            spacing: 4; Layout.fillWidth: true
            Texto { text: raiz.titulos[raiz.paso]; font.pixelSize: Math.round(30 * Estilo.escala); font.weight: Font.Bold }
            Texto { text: raiz.textos[raiz.paso]; color: Paleta.suave; font.pixelSize: Math.round(15 * Estilo.escala); wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Texto { visible: raiz.paso === 0; text: Idioma.t("Irokai 3 está en beta: puede contener errores. Si ves alguno, cuéntalo en el Discord o con «irokai soporte».")
                color: Paleta.terciario; font.pixelSize: Math.round(13 * Estilo.escala); wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
        // the step itself scrolls: on a small or very scaled screen it ran out of the panel and took the buttons below with it
        Flickable {
        id: cuerpo
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; contentHeight: pasos.implicitHeight; boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Connections { target: raiz; function onPasoChanged() { cuerpo.contentY = 0 } }
        ColumnLayout {
        id: pasos; width: cuerpo.width - 12; spacing: 18
        // ── 1. Colours: the gallery with each palette's colours, one tap ──
        Flow {
            visible: raiz.paso === 0; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Repeater { model: S.Centro.d.paletas || []
                Rectangle { required property var modelData
                    readonly property bool es: (S.Centro.d.paleta || "fondo") === modelData[0]
                    readonly property var m: (modelData[6] || "").split(",")
                    width: 150; height: 62; radius: 12; color: m[0] || Paleta.velo(0.06); border.width: es ? 2 : 1; border.color: es ? Paleta.acento : Paleta.velo(0.12)
                    Texto { x: 10; y: 8; text: modelData[1]; color: m[2] || Paleta.texto; font.weight: Font.DemiBold; width: parent.width - 20; elide: Text.ElideRight }
                    Row { x: 10; y: 36; spacing: 4
                        Repeater { model: [3, 4, 5, 6]
                            Rectangle { required property int modelData; width: 16; height: 16; radius: 8; color: parent.parent.m[modelData] || "transparent" } } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.paletaElegida(modelData[0]) } } }
        }
        // ── 2. Widgets: a pack, or none ──
        Flow {
            visible: raiz.paso === 1; Layout.fillWidth: true; spacing: Math.round(8 * Estilo.aire)
            Repeater { model: Cat.packs
                Boton { required property var modelData; icono: modelData[3]; texto: Idioma.t(modelData[1]) + " · " + Idioma.t(modelData[2])
                    onPulsado: S.Widgets_.ponerPack(modelData[4]) } }
        }
        // ── 3. Bar and dock ──
        ColumnLayout {
            visible: raiz.paso === 2; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: Idioma.t("Barra"); Opciones { opciones: [Idioma.t("Arriba"), Idioma.t("Abajo"), Idioma.t("Izquierda"), Idioma.t("Derecha")]; valores: ["arriba", "abajo", "izquierda", "derecha"]; actual: Ajustes.a.barraPosicion; onElegido: (v) => { Ajustes.a.barraPosicion = v; Ajustes.guardar() } } }
            Opcion { titulo: Idioma.t("Barra en islas"); Interruptor { marcado: Ajustes.a.barraFlotante; onCambiado: (v) => { Ajustes.a.barraFlotante = v; Ajustes.guardar() } } }
            Opcion { titulo: "Dock"; Interruptor { marcado: Ajustes.a.dockVisible; onCambiado: (v) => { Ajustes.a.dockVisible = v; Ajustes.guardar() } } }
            Opcion { titulo: Idioma.t("Esconder el dock si una ventana lo tapa"); Interruptor { marcado: Ajustes.a.dockAutoOcultar; onCambiado: (v) => { Ajustes.a.dockAutoOcultar = v; Ajustes.guardar() } } }
        }
        // ── 4. Weather ──
        ColumnLayout {
            visible: raiz.paso === 3; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: Idioma.t("Ciudad")
                Rectangle { implicitWidth: 260; implicitHeight: 38; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.velo(0.08)
                    TextInput { id: ciudad; anchors.fill: parent; anchors.margins: 10; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); text: Ajustes.a.ciudad
                        onAccepted: { Ajustes.a.ciudad = text.trim(); Ajustes.guardar() }
                        Texto { visible: !parent.text; text: Idioma.t("Automática (por tu zona horaria)"); color: Paleta.suave } } }
                Boton { texto: Idioma.t("Guardar"); activo: true; onPulsado: ciudad.accepted() } }
            Texto { text: S.Tiempo.hay ? Idioma.t("Ahora en ") + S.Tiempo.datos.ciudad + ": " + S.Tiempo.grados(S.Tiempo.datos.actual.temp) + " · " + S.Tiempo.texto(S.Tiempo.datos.actual.codigo) : (S.Tiempo.error || Idioma.t("Buscando…")); color: Paleta.suave }
        }
        // ── 5. Display ──
        ColumnLayout {
            visible: raiz.paso === 4; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: Idioma.t("Luz nocturna (del atardecer al amanecer)"); Interruptor { marcado: Ajustes.a.luzNocturna
                onCambiado: (v) => { Ajustes.a.luzNocturna = v; if (v) { Ajustes.a.luzNocturnaHorario = true; Ajustes.a.luzSol = true } Ajustes.guardar() } } }
            Opcion { titulo: Idioma.t("Tamaño en la pantalla del portátil")
                visible: Quickshell.screens.some(x => /^(eDP|LVDS|DSI)/.test(x.name))   // (laptop screens only)
                Opciones { opciones: ["Auto", "100 %", "125 %", "150 %"]; valores: ["auto", "1", "1.25", "1.5"]; actual: S.Centro.c.ESCALA_PORTATIL || "auto"; onElegido: (v) => S.Centro.ajuste("ESCALA_PORTATIL", v) } }
            // (the subtitle promises "adjust the size", and without a laptop screen there was nothing for it)
            Opcion { titulo: Idioma.t("Tamaño del texto")
                Opciones { opciones: [Idioma.t("Pequeño"), "Normal", Idioma.t("Grande"), Idioma.t("Muy grande")]; valores: [0.9, 1, 1.15, 1.3]
                    actual: [0.9, 1, 1.15, 1.3].reduce((m, x) => Math.abs(x - Ajustes.a.escalaTexto) < Math.abs(m - Ajustes.a.escalaTexto) ? x : m, 1)
                    onElegido: (v) => { Ajustes.a.escalaTexto = v; Ajustes.guardar() } } }
            Opcion { titulo: Idioma.t("Efectos (cristal, sombras)")
                Opciones { opciones: ["Auto", Idioma.t("Siempre"), Idioma.t("Nunca")]; valores: ["auto", "siempre", "nunca"]; actual: Ajustes.a.efectos; onElegido: (v) => { Ajustes.a.efectos = v; Ajustes.guardar() } } }
        }
        // ── 6. Shortcuts ──
        GridLayout {
            visible: raiz.paso === 5; Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(12 * Estilo.aire); rowSpacing: Math.round(10 * Estilo.aire)
            Repeater {
                model: [["Super + M", Idioma.t("Centro Irokai: todo en un sitio")], [Idioma.t("Super + Espacio"), Idioma.t("Buscar apps, archivos y cálculos")], ["Super + N", Idioma.t("Otro fondo (mantén para elegir)")],
                        ["Super + Tab", Idioma.t("Cambiar de app (suelta Super para ir)")], ["Super + Shift + E", Idioma.t("Mover y añadir widgets")],
                        ["Super + K", Idioma.t("Rueda de acciones rápidas")], ["Super + O", Idioma.t("Hoy: hora, tiempo y música")], ["Super + H", Idioma.t("Todos los atajos")]]
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; implicitHeight: 58; radius: Math.round(16 * Estilo.radio / 18); color: Paleta.velo(0.05)
                    RowLayout { anchors.fill: parent; anchors.margins: 12; spacing: Math.round(14 * Estilo.aire)
                        Rectangle { implicitWidth: tecla.implicitWidth + 18; implicitHeight: 30; radius: Math.round(9 * Estilo.radioPeq / 12); color: Paleta.velo(0.1)
                            Texto { id: tecla; anchors.centerIn: parent; text: modelData[0]; font.weight: Font.DemiBold } }
                        Texto { text: modelData[1]; color: Paleta.suave; Layout.fillWidth: true; elide: Text.ElideRight } }
                }
            }
        }
        // community: help and people's desktops (irokai comunidad opens the Discord invite)
        Opcion { visible: raiz.paso === 5; Layout.fillWidth: true; titulo: Idioma.t("¿Dudas o quieres enseñar tu escritorio? Únete a la comunidad")
            Boton { icono: "󰙯"; texto: Idioma.t("Unirme al Discord"); onPulsado: S.Centro.orden(["comunidad"]) } }
        }
        }
        RowLayout {
            Layout.fillWidth: true
            Boton { visible: raiz.paso > 0; icono: "󰁍"; texto: Idioma.t("Atrás"); onPulsado: raiz.paso-- }
            Item { Layout.fillWidth: true }
            Boton { texto: Idioma.t("Saltar"); visible: raiz.paso < raiz.ultimo; onPulsado: raiz.terminar() }
            Boton { texto: raiz.paso < raiz.ultimo ? Idioma.t("Siguiente") : Idioma.t("Empezar"); icono: raiz.paso < raiz.ultimo ? "󰁔" : "󰄬"; activo: true; onPulsado: raiz.siguiente() }
        }
    }
    component Opcion: Rectangle {
        property string titulo
        default property alias control: hueco.data
        Layout.fillWidth: true; implicitHeight: 60; radius: Math.round(16 * Estilo.radio / 18); color: Paleta.velo(0.05)
        RowLayout { anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12
            Texto { text: parent.parent.titulo; font.weight: Font.Medium; Layout.fillWidth: true }
            Row { id: hueco; spacing: Math.round(8 * Estilo.aire) } }
    }
}
