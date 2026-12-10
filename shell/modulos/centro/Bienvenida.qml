import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios" as S

// First steps (on first run and from Home → Welcome): 5 steps, every change shows immediately
Item {
    id: raiz
    property int paso: 0
    signal verEsteticas
    signal terminar()
    readonly property var titulos: ["Elige tu look", "Barra y dock", "El tiempo", "La pantalla", "Lo esencial"]
    readonly property var textos: ["Cada fondo trae su estética. Empieza con una; puedes cambiarla cuando quieras.",
        "Dónde quieres la barra y cómo se comporta el dock.", "Para el panel Hoy y el widget del tiempo.",
        "Cuida tus ojos por la noche y ajusta el tamaño.", "Unas pocas teclas y ya lo controlas todo."]
    function siguiente() { if (paso < 4) paso++; else terminar() }
    ColumnLayout {
        anchors.fill: parent; spacing: 18
        // Progress
        Row {
            spacing: 6
            Repeater { model: 5
                Rectangle { required property int index; width: index === raiz.paso ? 34 : 10; height: 10; radius: Math.round(5 * Estilo.radioPeq / 12)
                    color: index <= raiz.paso ? Paleta.acento : Paleta.velo(0.15)
                    Behavior on width { SpringAnimation { spring: 3; damping: 0.35 } } } }
        }
        ColumnLayout {
            spacing: 4
            Texto { text: raiz.titulos[raiz.paso]; font.pixelSize: Math.round(30 * Estilo.escala); font.weight: Font.Bold }
            Texto { text: raiz.textos[raiz.paso]; color: Paleta.suave; font.pixelSize: Math.round(15 * Estilo.escala) }
            Texto { visible: raiz.paso === 0; text: "Irokai 3 está en beta: puede contener errores. Si ves alguno, cuéntalo en el Discord o con «irokai soporte»."
                color: Paleta.terciario; font.pixelSize: Math.round(13 * Estilo.escala); wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
        // ── 1. Look ──
        GridLayout {
            visible: raiz.paso === 0; Layout.fillWidth: true; columns: 3; columnSpacing: Math.round(12 * Estilo.aire); rowSpacing: Math.round(12 * Estilo.aire)
            Repeater {
                // a varied selection (not just the first 9 alphabetically), always including the one you're using
                model: {
                    const todas = S.Centro.d.estilos || [], ids = ["sakura", "tokyonight", "catppuccin", "samurai", "rosepine", "cachyos", "kanagawa", "lofi", "nord"]
                    let el = ids.map(i => todas.find(e => e.id === i)).filter(e => e)
                    const puesta = todas.find(e => e.id === S.Centro.d.estilo)
                    if (puesta && el.indexOf(puesta) < 0) el = [puesta].concat(el.slice(0, 8))
                    return el.length >= 6 ? el : todas.slice(0, 9)
                }
                Rectangle {
                    required property var modelData
                    readonly property bool activa: modelData.id === S.Centro.d.estilo
                    Layout.fillWidth: true; implicitHeight: 76; radius: Math.round(18 * Estilo.radio / 18)
                    color: activa ? Paleta.alfa(Paleta.acento, 0.22) : Paleta.velo(zona.containsMouse ? 0.09 : 0.05)
                    border.width: activa ? 2 : 1; border.color: activa ? Paleta.acento : Paleta.velo(0.07)
                    RowLayout { anchors.fill: parent; anchors.margins: 12; spacing: Math.round(12 * Estilo.aire)
                        Rectangle { implicitWidth: 48; implicitHeight: 48; radius: Math.round(14 * Estilo.radio / 18); color: "#" + (modelData.a || "888888")
                            Texto { anchors.centerIn: parent; text: modelData.k || "色"; font.pixelSize: Math.round(22 * Estilo.escala); font.bold: true; color: "white" } }
                        Texto { text: modelData.n; font.weight: Font.DemiBold; font.pixelSize: Math.round(15 * Estilo.escala); Layout.fillWidth: true } }
                    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Centro.orden(["estilo", modelData.id]) }
                }
            }
        }
        Texto {
            visible: raiz.paso === 0 && (S.Centro.d.estilos || []).length > 9
            text: ((S.Centro.d.estilos || []).length ? "Ver las " + S.Centro.d.estilos.length + " estéticas" : "Ver todas las estéticas") + "  →"   // (before loading it said "Ver las 0")
            color: Paleta.acento; font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.verEsteticas() }
        }
        // ── 2. Bar and dock ──
        ColumnLayout {
            visible: raiz.paso === 1; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: "Barra"; Opciones { opciones: ["Arriba", "Abajo"]; valores: ["arriba", "abajo"]; actual: Ajustes.a.barraPosicion; onElegido: (v) => { Ajustes.a.barraPosicion = v; Ajustes.guardar() } } }
            Opcion { titulo: "Barra en islas"; Interruptor { marcado: Ajustes.a.barraFlotante; onCambiado: (v) => { Ajustes.a.barraFlotante = v; Ajustes.guardar() } } }
            Opcion { titulo: "Dock"; Interruptor { marcado: Ajustes.a.dockVisible; onCambiado: (v) => { Ajustes.a.dockVisible = v; Ajustes.guardar() } } }
            Opcion { titulo: "Esconder el dock si una ventana lo tapa"; Interruptor { marcado: Ajustes.a.dockAutoOcultar; onCambiado: (v) => { Ajustes.a.dockAutoOcultar = v; Ajustes.guardar() } } }
        }
        // ── 3. Weather ──
        ColumnLayout {
            visible: raiz.paso === 2; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: "Ciudad"
                Rectangle { implicitWidth: 260; implicitHeight: 38; radius: Math.round(12 * Estilo.radioPeq / 12); color: Paleta.velo(0.08)
                    TextInput { id: ciudad; anchors.fill: parent; anchors.margins: 10; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Math.round(15 * Estilo.escala); text: Ajustes.a.ciudad
                        onAccepted: { Ajustes.a.ciudad = text.trim(); Ajustes.guardar() }
                        Texto { visible: !parent.text; text: "Automática (por tu zona horaria)"; color: Paleta.suave } } }
                Boton { texto: "Guardar"; activo: true; onPulsado: ciudad.accepted() } }
            Texto { text: S.Tiempo.hay ? "Ahora en " + S.Tiempo.datos.ciudad + ": " + S.Tiempo.datos.actual.temp + "° · " + S.Tiempo.texto(S.Tiempo.datos.actual.codigo) : (S.Tiempo.error || "Buscando…"); color: Paleta.suave }
        }
        // ── 4. Display ──
        ColumnLayout {
            visible: raiz.paso === 3; Layout.fillWidth: true; spacing: Math.round(10 * Estilo.aire)
            Opcion { titulo: "Luz nocturna (del atardecer al amanecer)"; Interruptor { marcado: Ajustes.a.luzNocturna
                onCambiado: (v) => { Ajustes.a.luzNocturna = v; if (v) { Ajustes.a.luzNocturnaHorario = true; Ajustes.a.luzSol = true } Ajustes.guardar() } } }
            Opcion { titulo: "Tamaño en la pantalla del portátil"
                visible: Quickshell.screens.some(x => /^(eDP|LVDS|DSI)/.test(x.name))   // (laptop screens only)
                Opciones { opciones: ["Auto", "100 %", "125 %", "150 %"]; valores: ["auto", "1", "1.25", "1.5"]; actual: S.Centro.c.ESCALA_PORTATIL || "auto"; onElegido: (v) => S.Centro.ajuste("ESCALA_PORTATIL", v) } }
            // (the subtitle promises "adjust the size", and without a laptop screen there was nothing for it)
            Opcion { titulo: "Tamaño del texto"
                Opciones { opciones: ["Pequeño", "Normal", "Grande", "Muy grande"]; valores: [0.9, 1, 1.15, 1.3]
                    actual: [0.9, 1, 1.15, 1.3].reduce((m, x) => Math.abs(x - Ajustes.a.escalaTexto) < Math.abs(m - Ajustes.a.escalaTexto) ? x : m, 1)
                    onElegido: (v) => { Ajustes.a.escalaTexto = v; Ajustes.guardar() } } }
            Opcion { titulo: "Efectos (cristal, sombras)"
                Opciones { opciones: ["Auto", "Siempre", "Nunca"]; valores: ["auto", "siempre", "nunca"]; actual: Ajustes.a.efectos; onElegido: (v) => { Ajustes.a.efectos = v; Ajustes.guardar() } } }
        }
        // ── 5. Shortcuts ──
        GridLayout {
            visible: raiz.paso === 4; Layout.fillWidth: true; columns: 2; columnSpacing: Math.round(12 * Estilo.aire); rowSpacing: Math.round(10 * Estilo.aire)
            Repeater {
                model: [["Super + M", "Centro Irokai: todo en un sitio"], ["Super + Espacio", "Buscar apps, archivos y cálculos"], ["Super + N", "Otro fondo (mantén para elegir)"],
                        ["Super + Tab", "Cambiar de app (suelta Super para ir)"], ["Super + Shift + E", "Mover y añadir widgets"],
                        ["Super + K", "Rueda de acciones rápidas"], ["Super + O", "Hoy: hora, tiempo y música"], ["Super + H", "Todos los atajos"]]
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
        Opcion { visible: raiz.paso === 4; Layout.fillWidth: true; titulo: "¿Dudas o quieres enseñar tu escritorio? Únete a la comunidad"
            Boton { icono: "󰙯"; texto: "Unirme al Discord"; onPulsado: S.Centro.orden(["comunidad"]) } }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            Boton { visible: raiz.paso > 0; icono: "󰁍"; texto: "Atrás"; onPulsado: raiz.paso-- }
            Item { Layout.fillWidth: true }
            Boton { texto: "Saltar"; visible: raiz.paso < 4; onPulsado: raiz.terminar() }
            Boton { texto: raiz.paso < 4 ? "Siguiente" : "Empezar"; icono: raiz.paso < 4 ? "󰁔" : "󰄬"; activo: true; onPulsado: raiz.siguiente() }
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
