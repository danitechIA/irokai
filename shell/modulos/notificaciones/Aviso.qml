import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../nucleo"
import "../../servicios/Hace.js" as Hace
import "../../servicios"
import "../../componentes" as C

// Una notificación: icono o imagen, app, título, texto y acciones. Arrastrar a un lado la descarta.
Item {
    id: raiz
    property var n                    // Notification viva (emergente) o entrada del historial
    property bool viva: false
    property bool mostrarApp: true          // en el centro de avisos ya lo dice la cabecera del grupo
    signal cerrar()
    // (n puede quedarse en null un instante mientras se va: sin errores)
    readonly property bool escribiendo: resp.activeFocus && resp.text !== ""   // respondiendo: el aviso no se va solo
    readonly property string app: !n ? "" : viva ? n.appName : n.app
    readonly property string titulo: !n ? "" : viva ? n.summary : n.titulo
    readonly property string cuerpo: !n ? "" : viva ? n.body : n.cuerpo
    readonly property string imagen: { const x = !n ? "" : (viva ? n.image : n.imagen) || ""; return /^(https?|ftp):/i.test(x) ? "" : x }   // (nada de internet al verla)
    readonly property string icono: !n ? "" : viva ? n.appIcon : n.icono
    readonly property bool critica: !n ? false : viva ? n.urgency === NotificationUrgency.Critical : n.urgencia === 2
    // «ahora», «5 min», «3 h»; de otro día: «ayer 14:30» o «28 nov» (antes «40 h»)
    function haceCuanto(h) { return Hace.hace(h) }
    // Cara «píldora» (Centro → Avisos → «Forma de los avisos»): los emergentes salen en una línea (icono, título y texto);
    // al pasar el ratón, respondiendo o si son críticos se abren en la tarjeta entera
    readonly property bool pildora: viva && Ajustes.a.notifCara === "pildora" && !zona.containsMouse && !escribiendo && !critica
    // Cara «consola»: esquinas rectas, letra monoespaciada y una raya del acento a la izquierda (también en el historial)
    readonly property bool consola: Ajustes.a.notifCara === "consola"
    implicitHeight: fondo.height
    implicitWidth: 380

    Item {
        id: fondo
        width: parent.width; height: raiz.pildora ? 44 : fila.implicitHeight + 24
        Behavior on height { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        clip: true
        C.Chaflan { anchors.fill: parent; corte: raiz.consola ? 2 : 14; visible: !raiz.pildora; relleno: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.78 : 0.97)
            borde: raiz.critica ? Paleta.error : Paleta.velo(zona.containsMouse ? 0.18 : 0.1); brillo: true }
        Rectangle { anchors.fill: parent; visible: raiz.pildora; radius: height / 2; color: Paleta.alfa(Paleta.fondo, Rendimiento.vidrio ? 0.8 : 0.97)
            border.width: 1; border.color: Paleta.velo(0.12)
            RowLayout { anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 16; spacing: Math.round(10 * Estilo.aire)
                ClippingRectangle { implicitWidth: 30; implicitHeight: 30; radius: 15; color: Paleta.capa
                    Image { anchors.fill: parent; source: raiz.pildora ? raiz.imagen : ""; fillMode: Image.PreserveAspectCrop; visible: raiz.imagen !== ""; asynchronous: true; sourceSize: Qt.size(60, 60) }
                    IconImage { anchors.centerIn: parent; implicitSize: 20; visible: raiz.imagen === ""
                        source: raiz.icono ? (raiz.icono.indexOf("://") > 0 && !/^(https?|ftp):/i.test(raiz.icono) ? raiz.icono : Irokai.icono(raiz.icono, "dialog-information")) : Irokai.icono("dialog-information") } }
                C.Texto { text: raiz.titulo || raiz.app; font.bold: true; elide: Text.ElideRight; Layout.maximumWidth: parent.width * 0.45 }
                C.Texto { text: raiz.cuerpo.replace(/<[^>]*>/g, ""); color: Paleta.suave; elide: Text.ElideRight; Layout.fillWidth: true; maximumLineCount: 1 }
            }
        }
        x: zona.drag.active ? x : 0
        opacity: 1 - Math.abs(x) / width
        Behavior on x { enabled: !zona.drag.active; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        MouseArea {
            id: zona; anchors.fill: parent; hoverEnabled: true
            drag.target: fondo; drag.axis: Drag.XAxis
            onReleased: if (Math.abs(fondo.x) > fondo.width * 0.35) raiz.cerrar(); else fondo.x = 0
            // su acción principal; sin ella, la ventana de la app al frente (antes, un aviso de kitty o del sistema no hacía nada)
            onClicked: {
                const d = raiz.viva && raiz.n && raiz.n.actions.length ? raiz.n.actions.find(a => a.identifier === "default") : null
                if (d) { d.invoke(); return }
                if (raiz.n && Hypr.enfocarApp(raiz.app, raiz.viva ? raiz.n.desktopEntry : raiz.n.entrada)) Paneles.cerrar()
            }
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
                        source: raiz.icono ? (raiz.icono.indexOf("://") > 0 && !/^(https?|ftp):/i.test(raiz.icono) ? raiz.icono : Irokai.icono(raiz.icono, "dialog-information")) : Irokai.icono("dialog-information") }   // (ruta suelta → file:// en Irokai.icono)
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    C.Texto { text: raiz.consola ? "[" + raiz.app.toLowerCase() + "]" : raiz.app; visible: raiz.mostrarApp; font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; color: raiz.critica ? Paleta.error : Paleta.suave; font.pixelSize: Estilo.textoPeq; Layout.fillWidth: true; elide: Text.ElideRight }
                    Item { Layout.fillWidth: true; visible: !raiz.mostrarApp }      // sin el nombre de la app, la hora y la × van a la derecha
                    C.Texto { visible: !raiz.viva; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
                        text: raiz.n ? raiz.haceCuanto(raiz.n.hora) : "" }
                    C.Icono { text: "󰅖"; tam: 13; color: Paleta.suave
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: raiz.cerrar() } }
                }
                C.Texto { text: raiz.titulo; visible: text !== ""; font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; font.bold: true; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                // sin <img> (StyledText las bajaría de internet al verla: un «píxel espía» sabría que la has visto y tu IP) y solo
                // enlaces web o de correo (un file:// o un esquema raro podía abrir o ejecutar algo)
                C.Texto { text: raiz.cuerpo.replace(/<img\b[^>]*>/gi, ""); font.family: raiz.consola ? Estilo.fuenteMono : Estilo.fuente; visible: text !== ""; textFormat: Text.StyledText; color: Paleta.suave; linkColor: Paleta.acento; Layout.fillWidth: true
                    wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                    onLinkActivated: (l) => { if (/^(https?:|mailto:)/i.test(l)) Qt.openUrlExternally(l) } }
                // Responder desde el aviso (Telegram, Discord… si la app lo permite)
                Rectangle {
                    visible: raiz.viva && !!raiz.n && raiz.n.hasInlineReply
                    Layout.fillWidth: true; implicitHeight: 30; radius: 10
                    color: Paleta.velo(0.07); border.width: 1; border.color: resp.activeFocus ? Paleta.acento : Paleta.velo(0.08)
                    TextInput { id: resp; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                        color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.textoPeq; clip: true
                        onAccepted: { if (text.trim() && raiz.n) { raiz.n.sendInlineReply(text.trim()); text = "" } }
                        C.Texto { anchors.verticalCenter: parent.verticalCenter; visible: !parent.text && !parent.activeFocus
                            text: raiz.n && raiz.n.inlineReplyPlaceholder ? raiz.n.inlineReplyPlaceholder : "Responder… (Enter)"; color: Paleta.suave; font.pixelSize: Estilo.textoPeq } }
                }
                // botones de acción, sin la «default» (esa es el clic en el aviso); si solo hay esa, la fila no ocupa sitio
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
