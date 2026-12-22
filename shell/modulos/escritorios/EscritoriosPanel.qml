import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../nucleo"
import "../../nucleo/Ejemplos.js" as Ejemplos
import "../../nucleo/Looks.js" as Looks
import "../../componentes"
import "../../servicios"

// Desktops (Super+Alt+E): flick through every example desktop and your own, drawn, and put one on. Same list as Centre →
// Profiles, but made for choosing with the keyboard: arrows, type to search, Tab for the next theme, Enter puts it on,
// Space tries it without closing (the desktop changes behind), Ctrl+Z goes back to how you were before trying.
Panel {
    id: panel
    conFoco: false
    nombre: "escritorios"
    desde: "abajo"; oscurecer: Math.min(0.25, Ajustes.a.panelOscurecer)       // light: the point is to see the desktop behind
    margen: 100; verDetras: true             // clear of the dock wherever the next desktop puts it
    alEscapar: () => { if (!busca) return false; busca = ""; return true }
    ancho: Math.min(screen.width - 80, 1280); alto: cuerpo.implicitHeight + 40
    property string busca: ""
    property string tema: ""                 // "" all · "mios" yours · a theme from Ejemplos.temas
    readonly property var temas: [["", Idioma.t("Todos")]].concat((Centro.d.perfiles || []).length ? [["mios", Idioma.t("Míos")]] : [])
        .concat(Ejemplos.temas.map(t => [t[0], frase(Idioma.t(t[1]))]))
    function frase(s) { return s.charAt(0) + s.slice(1).toLowerCase() }
    readonly property var todos: {
        const mios = (Centro.d.perfiles || []).map(n => ({ id: "mio:" + n, n: n, d: Idioma.t("Guardado por ti"), tema: "mios", foto: (Centro.d.vistas || {})[n] || "", mini: null }))
        return mios.concat(Ejemplos.lista.map(e => {
            const l = Looks.buscar(e[4]) || [0, 0, 0, ["#88aaff", "#ffffff", "#222233"], {}]
            return { id: e[0], n: Idioma.t(e[1]), d: Idioma.t(e[2]), tema: e[7], foto: "", mini: { aj: Object.assign({}, l[4], e[8] || {}), colores: l[3], widgets: e[6] } } }))
    }
    function llano(s) { return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    readonly property var vistos: {
        const q = llano(busca.trim())
        return todos.filter(e => q ? llano(e.n + " " + e.d).indexOf(q) >= 0 : !tema || e.tema === tema)
    }
    readonly property string puesto: Centro.d.perfilPuesto ? "mio:" + Centro.d.perfilPuesto : Perfiles.puesto
    readonly property var elegido: vistos[lista.currentIndex] || null
    // one of yours is put on by the command, which takes a moment; the examples are instant
    function poner(e) { if (!e) return; if (e.tema === "mios") Centro.orden(["perfil", "poner", e.n]); else Perfiles.poner(e.id) }
    function usar(e) { if (!e) return; Paneles.cerrar(); poner(e) }
    function volver() { Centro.orden(["historial", "volver", "ultimo"]) }
    function temaSiguiente(paso) { const i = temas.findIndex(t => t[0] === tema); busca = ""; tema = temas[(i + paso + temas.length) % temas.length][0] }
    function alPuesto() { lista.currentIndex = Math.max(0, vistos.findIndex(e => e.id === puesto)); centrar.restart() }
    Timer { id: centrar; interval: 40; onTriggered: lista.positionViewAtIndex(lista.currentIndex, ListView.Center) }    // (right after opening the list has no width yet)
    onBuscaChanged: lista.currentIndex = 0
    onAbriendo: { busca = ""; tema = ""; caja.forceActiveFocus(); if (!Centro.d.perfiles) Centro.cargar(); Qt.callLater(alPuesto) }
    // yours arrive a moment later and the list starts over; after trying one the data is read again, but it's the same
    // list: stay where you were
    property string ids: ""
    onVistosChanged: {
        const i = vistos.map(e => e.id).join(" "), igual = i === ids, k = lista.currentIndex; ids = i
        Qt.callLater(() => { if (!igual) { if (!busca) alPuesto() } else if (k >= 0) { lista.currentIndex = k; lista.positionViewAtIndex(k, ListView.Center) } })
    }
    caja.Keys.onPressed: (k) => {
        if (k.key === Qt.Key_Right || k.key === Qt.Key_Down) lista.incrementCurrentIndex()
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Up) lista.decrementCurrentIndex()
        else if (k.key === Qt.Key_Home) lista.currentIndex = 0
        else if (k.key === Qt.Key_End) lista.currentIndex = lista.count - 1
        else if (k.key === Qt.Key_Tab) temaSiguiente(1)
        else if (k.key === Qt.Key_Backtab) temaSiguiente(-1)
        else if (k.key === Qt.Key_Return || k.key === Qt.Key_Enter) usar(elegido)
        else if (k.key === Qt.Key_Space && !busca) poner(elegido)
        else if (k.key === Qt.Key_Z && (k.modifiers & Qt.ControlModifier)) volver()
        else if (k.key === Qt.Key_Backspace) busca = busca.slice(0, -1)
        else if (k.text && k.text >= " " && !(k.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) busca += k.text
        else return
        k.accepted = true
    }

    Tarjeta { anchors.fill: parent }
    Column {
        id: cuerpo
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 20 }
        spacing: Math.round(14 * Estilo.aire)
        // the chosen one's name, and the search text when there is any
        Item {
            x: 24; width: parent.width - 48; height: Math.max(titulo.height, der.height)
            Column {
                id: titulo; width: parent.width - der.width - 24; spacing: 2
                Texto { width: parent.width; elide: Text.ElideRight; text: panel.elegido ? panel.elegido.n : Idioma.t("Ninguno con ese nombre"); font.pixelSize: Math.round(24 * Estilo.escala); font.weight: Font.Bold }
                Texto { width: parent.width; elide: Text.ElideRight; text: panel.elegido ? panel.elegido.d : Idioma.t("Borra para ver todos"); color: Paleta.suave }
            }
            Row {
                id: der; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Math.round(8 * Estilo.aire)
                Rectangle { height: 34; width: Math.max(180, textoBusca.implicitWidth + 50); radius: Math.min(17, Estilo.radioPeq); color: Paleta.velo(0.06); border.width: 1; border.color: panel.busca ? Paleta.acento : Paleta.velo(0.08)
                    Icono { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "󰍉"; tam: 15; color: Paleta.suave }
                    Texto { id: textoBusca; x: 36; anchors.verticalCenter: parent.verticalCenter; text: panel.busca || Idioma.t("Escribe para buscar"); color: panel.busca ? Paleta.texto : Paleta.suave } }
                Boton { height: 34; icono: "󰕌"; texto: Idioma.t("Volver atrás"); onPulsado: panel.volver() }
            }
        }
        // the carousel
        ListView {
            id: lista
            width: parent.width; height: Math.round(tarjeta * 9 / 16) + 30
            readonly property int tarjeta: Math.round(Math.min(340, width / 3.4))
            orientation: ListView.Horizontal; spacing: Math.round(14 * Estilo.aire); clip: true; cacheBuffer: tarjeta
            model: panel.vistos
            highlightRangeMode: ListView.ApplyRange; preferredHighlightBegin: width / 2 - tarjeta / 2; preferredHighlightEnd: width / 2 + tarjeta / 2
            highlightMoveDuration: Estilo.normal; highlightMoveVelocity: -1
            leftMargin: 24; rightMargin: 24
            delegate: Item {
                id: uno
                required property var modelData
                required property int index
                readonly property bool activo: ListView.isCurrentItem
                width: lista.tarjeta; height: lista.height
                Item {
                    id: marco
                    width: parent.width; height: Math.round(width * 9 / 16); y: 6
                    scale: uno.activo ? 1.03 : zona.containsMouse ? 0.97 : 0.93; opacity: uno.activo || zona.containsMouse ? 1 : 0.72
                    Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaNormal } }
                    Behavior on opacity { NumberAnimation { duration: Estilo.normal } }
                    // drawn in the background, a few per frame, so the panel opens without a hitch; meanwhile, the look's own colour
                    Rectangle { anchors.fill: parent; radius: 8; visible: dibujo.opacity < 1; color: uno.modelData.mini ? Qt.alpha(Qt.darker(uno.modelData.mini.colores[0] || "#445", 1.6), 0.6) : Paleta.velo(0.08) }
                    Loader { id: dibujo; anchors.fill: parent; asynchronous: true; sourceComponent: uno.modelData.mini ? dibujada : foto
                        opacity: status === Loader.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Estilo.rapido } } }
                    Component { id: dibujada; MiniEscritorio { aj: uno.modelData.mini.aj; colores: uno.modelData.mini.colores; widgets: uno.modelData.mini.widgets } }
                    Component { id: foto; ClippingRectangle { radius: 8; color: Paleta.velo(0.08)
                        Icono { anchors.centerIn: parent; text: "󰍹"; tam: 34; color: Paleta.suave }
                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 480; source: uno.modelData.foto } } }
                    Rectangle { anchors.fill: parent; anchors.margins: -3; radius: 11; color: "transparent"; border.width: 2; border.color: uno.activo ? Paleta.acento : "transparent"
                        Behavior on border.color { ColorAnimation { duration: Estilo.rapido } } }
                    Rectangle { visible: uno.modelData.id === panel.puesto; anchors { top: parent.top; right: parent.right; margins: 7 }
                        width: marca.implicitWidth + 16; height: 20; radius: 10; color: Paleta.acento
                        Texto { id: marca; anchors.centerIn: parent; text: Idioma.t("Puesto"); font.pixelSize: Math.round(10 * Estilo.escala); font.weight: Font.DemiBold; color: Paleta.sobreAcento } }
                }
                Texto { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: uno.modelData.n; font.pixelSize: Estilo.textoPeq; color: uno.activo ? Paleta.texto : Paleta.suave }
                // first click chooses it, a click on the chosen one puts it on
                ZonaRueda { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: uno.activo ? panel.usar(uno.modelData) : lista.currentIndex = uno.index
                    onPaso: (d) => d > 0 ? lista.decrementCurrentIndex() : lista.incrementCurrentIndex() }
            }
        }
        // themes
        Flow {
            x: 24; width: parent.width - 48; spacing: 6
            Repeater {
                model: panel.temas
                Boton { required property var modelData
                    height: 32; texto: modelData[1]; activo: !panel.busca && panel.tema === modelData[0]
                    onPulsado: { panel.busca = ""; panel.tema = modelData[0]; panel.caja.forceActiveFocus() } }
            }
        }
        Texto { x: 24; width: parent.width - 48; elide: Text.ElideRight; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
            text: Idioma.t("← → elige · Enter lo pone · Espacio lo prueba sin cerrar · Ctrl+Z vuelve atrás · Tab cambia de tema") }
    }
}
