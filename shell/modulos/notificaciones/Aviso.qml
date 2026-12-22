import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../nucleo"
import "../../servicios/Hace.js" as Hace
import "../../servicios"
import "../../componentes" as C

// One notification: icon or image, app, title, text and actions. Swipe it sideways to dismiss.
Item {
    id: raiz
    property var n                    // live Notification (popup) or a history entry
    property bool viva: false
    property bool mostrarApp: true          // in the notification centre the group header already says it
    signal cerrar()
    readonly property alias corrido: fondo.x       // how far it has been swiped
    property bool eligiendo: false          // choosing when to be reminded (the clock)
    readonly property var ratos: [["15 min", 900000], ["1 h", 3600000], [Idioma.t("Mañana"), 0]]
    function luego(i) { Notificaciones.posponer(n, viva, ratos[i][1] || Notificaciones.hastaManana()) }
    // (n can be null for a moment while it leaves: no errors)
    readonly property bool escribiendo: resp.activeFocus && resp.text !== ""   // replying: the notification doesn't go away on its own
    readonly property string app: !n ? "" : viva ? n.appName : n.app
    readonly property string titulo: !n ? "" : viva ? n.summary : n.titulo
    readonly property string cuerpo: !n ? "" : viva ? n.body : n.cuerpo
    readonly property var temaIcono: /^image:\/\/icon\/([^?]+)$/       // (a theme icon, not a picture)
    readonly property string imagen: { const x = !n ? "" : (viva ? n.image : n.imagen) || ""; return /^(https?|ftp):/i.test(x) || temaIcono.test(x) ? "" : x }   // (nothing fetched from the internet when viewing it)
    readonly property string icono: !n ? "" : viva ? n.appIcon : n.icono
    // theme names also arrive as "image://icon/name": looked up like the rest, because a missing one was drawn as a magenta chequerboard
    // (bare path → file:// in Irokai.icono). With nothing to show, a bell
    readonly property string fuenteIcono: { const im = !n ? "" : (viva ? n.image : n.imagen) || "", m = temaIcono.exec(im) || temaIcono.exec(icono), i = m ? decodeURIComponent(m[1]) : icono
        return i.indexOf("://") > 0 && !/^(https?|ftp):/i.test(i) ? i : Irokai.icono(i, "dialog-information") }
    readonly property bool critica: !n ? false : viva ? n.urgency === NotificationUrgency.Critical : n.urgencia === 2
    // progress (0-100) that some apps send with a download or a copy; -1 = none
    readonly property real valor: { const v = viva && n && n.hints ? n.hints["value"] : undefined; return v === undefined || isNaN(Number(v)) ? -1 : Math.max(0, Math.min(100, Number(v))) }
    readonly property int veces: !n ? 1 : (viva ? Notificaciones.veces[n.id] : n.veces) || 1      // the same one, several times
    readonly property alias encima: raton.hovered       // also over its buttons (the MouseArea below loses the pointer there)
    HoverHandler { id: raton }
    property bool elegida: false            // chosen with the arrows in the notification centre
    function abrir() {
        const d = viva && n && n.actions.length ? n.actions.find(a => a.identifier === "default") : null
        if (d) { d.invoke(); return }
        if (n && Hypr.enfocarApp(app, viva ? n.desktopEntry : n.entrada)) Paneles.cerrar()
    }
    // "ahora", "5 min", "3 h"; from another day: "ayer 14:30" or "28 nov" (not "40 h")
    function haceCuanto(h) { const _ = Reloj.fecha; return Idioma.hace(Hace.hace(h)) }      // (reading the clock keeps it counting while the panel stays open)
    // "pill" face (Centre → Notifications → "Forma de los avisos"): popups show on one line (icon, title and text);
    // they expand to the full card on hover, while replying, or when critical
    readonly property bool pildora: viva && Ajustes.a.notifCara === "pildora" && !encima && !escribiendo && !critica
    // "console" face: square corners, monospace text and an accent stripe on the left (in the history too)
    readonly property bool consola: Ajustes.a.notifCara === "consola"
    implicitHeight: fondo.height
    implicitWidth: 380

    Item {
        id: fondo
        width: parent.width; height: raiz.pildora ? 44 : fila.implicitHeight + 24
        Behavior on height { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        clip: true
        C.Chaflan { anchors.fill: parent; corte: raiz.consola ? 2 : 14; visible: !raiz.pildora; relleno: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.78 : 0.97)
            borde: raiz.critica ? Paleta.error : raiz.elegida ? Paleta.acento : Paleta.velo(raiz.encima ? 0.18 : 0.1); brillo: true }
        Rectangle { anchors.fill: parent; visible: raiz.pildora; radius: height / 2; color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.8 : 0.97)
            border.width: 1; border.color: Paleta.velo(0.12)
            RowLayout { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 16; spacing: Math.round(10 * Estilo.aire)
                ClippingRectangle { implicitWidth: 30; implicitHeight: 30; radius: Math.round(15 * Estilo.radio / 18); color: Paleta.capa
                    Image { anchors.fill: parent; source: raiz.pildora ? raiz.imagen : ""; fillMode: Image.PreserveAspectCrop; visible: raiz.imagen !== ""; asynchronous: true; sourceSize: Qt.size(60, 60) }
                    IconImage { anchors.centerIn: parent; implicitSize: 20; visible: raiz.imagen === ""
                        source: raiz.fuenteIcono }
                    C.Icono { anchors.centerIn: parent; visible: raiz.imagen === "" && raiz.fuenteIcono === ""; text: "󰂚"; tam: 16; color: Paleta.acento } }
                C.Texto { text: raiz.titulo || raiz.app; font.bold: true; elide: Text.ElideRight; Layout.maximumWidth: parent.width * 0.45 }
                C.Texto { text: raiz.cuerpo.replace(/<[^>]*>/g, ""); color: Paleta.suave; elide: Text.ElideRight; Layout.fillWidth: true; maximumLineCount: 1 }
                C.Texto { visible: raiz.veces > 1; text: "×" + raiz.veces; color: Paleta.acento; font.bold: true }
                C.Texto { visible: raiz.valor >= 0; text: Math.round(raiz.valor) + " %"; color: Paleta.acento; font.bold: true }
            }
        }
        x: zona.drag.active ? x : 0
        opacity: 1 - Math.abs(x) / width
        Behavior on x { enabled: !zona.drag.active; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        MouseArea {
            id: zona; anchors.fill: parent; hoverEnabled: true
            drag.target: fondo; drag.axis: Drag.XAxis
            onReleased: if (Math.abs(fondo.x) > fondo.width * 0.35) raiz.cerrar(); else fondo.x = 0
            // its default action; without one, bring the app's window to the front (otherwise a kitty or system notification did nothing)
            onClicked: raiz.abrir()
        }
        Rectangle { visible: raiz.consola; width: 3; height: parent.height; color: raiz.critica ? Paleta.error : Paleta.acento }
        RowLayout {
            id: fila
            visible: !raiz.pildora
            x: 12; y: 12; width: parent.width - 24; spacing: Math.round(12 * Estilo.aire)
            Item {
                Layout.alignment: Qt.AlignTop; implicitWidth: 40; implicitHeight: 40
                ClippingRectangle { anchors.fill: parent; radius: Estilo.radioPeq; color: Paleta.capa
                    Image { anchors.fill: parent; source: raiz.imagen; fillMode: Image.PreserveAspectCrop; visible: raiz.imagen !== ""; asynchronous: true; sourceSize: Qt.size(80, 80) }
                    IconImage { anchors.centerIn: parent; implicitSize: 26; visible: raiz.imagen === ""
                        source: raiz.fuenteIcono }
                    C.Icono { anchors.centerIn: parent; visible: raiz.imagen === "" && raiz.fuenteIcono === ""; text: "󰂚"; tam: 20; color: Paleta.acento }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    C.Texto { text: raiz.consola ? "[" + raiz.app.toLowerCase() + "]" : raiz.app; visible: raiz.mostrarApp; font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; color: raiz.critica ? Paleta.error : Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
                    // without the app name (the group header says it), the title goes on this line: the time and × had one to themselves
                    C.Texto { text: raiz.titulo; visible: !raiz.mostrarApp; font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; font.bold: true; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                    C.Texto { visible: raiz.veces > 1; text: "×" + raiz.veces; color: Paleta.acento; font.bold: true; font.pixelSize: Estilo.textoPeq }
                    C.Texto { visible: !raiz.viva; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        text: raiz.n ? raiz.haceCuanto(raiz.n.hora) : "" }
                    C.Icono { text: "󰥔"; tam: 14; color: raiz.eligiendo ? Paleta.acento : Paleta.suave; opacity: raiz.encima || raiz.elegida || raiz.eligiendo || Paneles.conTeclado ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Estilo.rapido } }
                        MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: raiz.eligiendo = !raiz.eligiendo } }
                    C.Icono { text: "󰅖"; tam: 13; color: Paleta.suave
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.cerrar() } }
                }
                C.Texto { text: raiz.titulo; visible: text !== "" && raiz.mostrarApp; font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; font.bold: true; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                // no <img> (StyledText would fetch it when displayed: a tracking pixel would learn you'd seen it, and your IP) and only
                // web or mail links (a file:// or an odd scheme could open or run something)
                C.Texto { text: raiz.cuerpo.replace(/<img\b[^>]*>/gi, ""); font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; visible: text !== ""; textFormat: Text.StyledText; color: Paleta.suave; linkColor: Paleta.acento; Layout.fillWidth: true
                    wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                    onLinkActivated: (l) => { if (/^(https?:|mailto:)/i.test(l)) Qt.openUrlExternally(l) } }
                Rectangle {
                    visible: raiz.valor >= 0; Layout.fillWidth: true; Layout.topMargin: 6; implicitHeight: 5; radius: raiz.consola ? 0 : 3; color: Paleta.velo(0.1)
                    Rectangle { height: parent.height; radius: parent.radius; color: Paleta.acento; width: parent.width * Math.max(0, raiz.valor) / 100
                        Behavior on width { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } } }
                }
                // Reply from the notification (Telegram, Discord… if the app supports it)
                Rectangle {
                    visible: raiz.viva && !!raiz.n && raiz.n.hasInlineReply
                    Layout.fillWidth: true; implicitHeight: 30; radius: Math.round(10 * Estilo.radioPeq / 12)
                    color: Paleta.velo(0.07); border.width: 1; border.color: resp.activeFocus ? Paleta.acento : Paleta.velo(0.08)
                    TextInput { id: resp; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                        color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.textoPeq; clip: true
                        onAccepted: { if (text.trim() && raiz.n) { raiz.n.sendInlineReply(text.trim()); text = "" } }
                        C.Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus
                            text: raiz.n && raiz.n.inlineReplyPlaceholder ? raiz.n.inlineReplyPlaceholder : Idioma.t("Responder… (Enter)"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                }
                Flow {
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 6; visible: raiz.eligiendo
                    C.Texto { text: Idioma.t("Luego:"); color: Paleta.suave; font.pixelSize: Estilo.textoPeq; height: 28; verticalAlignment: Text.AlignVCenter }
                    Repeater {
                        model: raiz.eligiendo ? raiz.ratos : []
                        C.Boton { required property var modelData; required property int index; texto: modelData[0]; implicitHeight: 28; color: Paleta.capaAlta; onPulsado: raiz.luego(index) }
                    }
                }
                // action buttons, without the "default" one (that's clicking the notification); if it's the only one, the row takes no space
                Flow {
                    Layout.fillWidth: true; spacing: 6; visible: botonesAccion.count > 0
                    Repeater {
                        id: botonesAccion
                        model: raiz.viva && raiz.n ? raiz.n.actions.filter(a => a.identifier !== "default" && a.text !== "") : []
                        C.Boton { required property var modelData; texto: modelData.text; implicitHeight: 28; color: Paleta.capaAlta; onPulsado: modelData.invoke() }
                    }
                }
            }
        }
    }
}
