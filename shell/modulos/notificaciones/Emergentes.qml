import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../compositor"
import Quickshell.Services.Notifications
import "../../nucleo"
import "../../servicios"

// Popups at the top right, only on the focused display; they leave on their own (except urgent ones)
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    visible: Escena.focusedMonitor && Escena.focusedMonitor.name === modelData.name && (Notificaciones.emergentes.length > 0 || lista.count > 0) && Paneles.abierto !== "notificaciones"
    // Where they appear, how many at once and their width (Centre → Notifications and volume)
    readonly property string pos: Ajustes.a.notifPosicion
    readonly property int ancho: Ajustes.a.notifAncho
    anchors { top: pos.indexOf("arriba") === 0; bottom: pos.indexOf("abajo") === 0; right: pos.indexOf("derecha") > 0; left: pos.indexOf("izquierda") > 0 }
    margins { top: 6; right: 10; left: 10; bottom: 10 }
    implicitWidth: ancho + 20; implicitHeight: hueco + 10
    // it grows at once and shrinks when the others have finished closing the gap: shrinking straight away cut them halfway
    property real hueco: 0
    readonly property real pide: columna.implicitHeight
    onPideChanged: if (pide > hueco) hueco = pide; else encoge.restart()
    Timer { id: encoge; interval: Estilo.normal + 40; onTriggered: ventana.hueco = ventana.pide }
    readonly property bool abajo: pos.indexOf("abajo") === 0
    readonly property string anim: Ajustes.a.notifAnim
    readonly property int tiempoSalida: anim === "ninguna" ? 0 : Math.round(Estilo.normal * 0.8)
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-avisos"
    // For typing a reply, only after clicking into it. Not from the start: niri hands the keyboard to any window that appears asking for
    // it, so each notification took it away while you were typing. It asks once the mouse gets to it.
    WlrLayershell.keyboardFocus: tocado ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property bool tocado: false
    onVisibleChanged: if (!visible) tocado = false
    HoverHandler { onHoveredChanged: if (hovered) ventana.tocado = true }
    PointHandler { onActiveChanged: if (active) ventana.tocado = true }
    readonly property var porId: { const m = {}; for (const x of Notificaciones.emergentes) m[x.id] = x; return m }
    ListModel { id: lista }
    // only the focused display holds the popups (the other doesn't create them: no extra work or images in memory)
    readonly property bool enfocada: Escena.focusedMonitor !== null && Escena.focusedMonitor.name === modelData.name
    onEnfocadaChanged: sincronizar()
    function sincronizar() {
        const quiero = enfocada ? Notificaciones.emergentes.slice(-Ajustes.a.notifMax).map(x => x.id) : []
        for (let i = lista.count - 1; i >= 0; i--) {
            const fuera = quiero.indexOf(lista.get(i).nid) < 0
            // (they used to vanish in one frame: now each one leaves the way it came and only then is it removed)
            if (fuera && (tiempoSalida <= 0 || !enfocada)) lista.remove(i); else if (lista.get(i).fuera !== fuera) lista.setProperty(i, "fuera", fuera)
        }
        for (const id of quiero) { let esta = false; for (let i = 0; i < lista.count; i++) if (lista.get(i).nid === id) { esta = true; break } if (!esta) lista.append({ nid: id, fuera: false }) }
    }
    function quitar(id) { for (let i = 0; i < lista.count; i++) if (lista.get(i).nid === id && lista.get(i).fuera) { lista.remove(i); return } }
    // what a notification says, kept for its way out: the real one is gone by then and the card would leave blank
    function copiar(x) {
        return { id: x.id, appName: x.appName, summary: x.summary, body: x.body, image: x.image, appIcon: x.appIcon, urgency: x.urgency, hints: x.hints,
                 desktopEntry: x.desktopEntry, hasInlineReply: x.hasInlineReply, inlineReplyPlaceholder: x.inlineReplyPlaceholder,
                 actions: x.actions.map(a => ({ identifier: a.identifier, text: a.text, invoke: () => {} })) }
    }
    Connections { target: Notificaciones; function onEmergentesChanged() { ventana.sincronizar() } }
    Connections { target: Ajustes.a; function onNotifMaxChanged() { ventana.sincronizar() } }
    Component.onCompleted: sincronizar()
    Item {
        id: pie; width: parent.width
        anchors { top: ventana.abajo ? undefined : parent.top; bottom: ventana.abajo ? parent.bottom : undefined }
    Column {
        id: columna
        y: ventana.abajo ? -implicitHeight : 0      // (at the bottom they rest on the edge)
        Behavior on y { enabled: ventana.abajo; NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutCubic } }
        x: 10; width: ventana.ancho; spacing: Math.round(8 * Estilo.aire)
        move: Transition { NumberAnimation { properties: "y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
        // A list that changes one item at a time (ListModel of ids): when a popup comes or goes, the rest stay as they are.
        // Recreating all of them made them flicker, replay their entry and restart their timeout.
        Repeater {
            model: lista
            Aviso {
                id: av
                required property int nid
                readonly property var noti: ventana.porId[nid] || null
                required property bool fuera
                property var copia: null
                onNotiChanged: if (noti) copia = ventana.copiar(noti)
                visible: noti !== null || (fuera && copia !== null)
                enabled: !fuera
                // 0 = not here yet, 1 = in its place; "lado" is where it comes from (and where it goes, unless it was swiped away)
                property real dentro: ventana.anim === "ninguna" ? 1 : 0
                Component.onCompleted: { if (noti) copia = ventana.copiar(noti); if (dentro < 1) entra.start() }
                onFueraChanged: { if (fuera) { entra.stop(); sale.start(); adios.restart() } else { sale.stop(); adios.stop(); entra.start() } }
                NumberAnimation { id: entra; target: av; property: "dentro"; to: 1; duration: Estilo.lento; easing.type: ventana.anim === "crecer" ? Easing.OutBack : Easing.OutQuint; easing.overshoot: 1.1 }
                NumberAnimation { id: sale; target: av; property: "dentro"; to: 0; duration: ventana.tiempoSalida; easing.type: Easing.InCubic }
                Timer { id: adios; interval: ventana.tiempoSalida; onTriggered: ventana.quitar(av.nid) }
                readonly property bool centrado: ventana.pos.indexOf("centro") > 0
                readonly property int lado: corrido ? Math.sign(corrido) : ventana.pos.indexOf("izquierda") > 0 ? -1 : 1
                opacity: ventana.anim === "deslizar" && !centrado ? 1 : Math.min(1, dentro * 1.4)
                scale: ventana.anim === "crecer" ? 0.8 + 0.2 * dentro : 1
                transformOrigin: ventana.abajo ? Item.Bottom : Item.Top
                transform: Translate {
                    x: ventana.anim === "deslizar" && (!av.centrado || av.corrido) ? av.lado * (ventana.ancho + 20) * (1 - av.dentro) : 0
                    y: ventana.anim === "caer" || (ventana.anim === "deslizar" && av.centrado && !av.corrido) ? (ventana.abajo ? 1 : -1) * 46 * (1 - av.dentro) : 0 }
                n: noti || copia; viva: true; width: ventana.ancho
                onCerrar: if (noti) noti.dismiss()
                // it waits while the pointer is over it (time to read), and one sent with "never expires" (0) stays until closed
                Timer {
                    id: plazo
                    running: av.noti !== null && av.noti.expireTimeout !== 0 && !av.encima && av.noti.urgency !== NotificationUrgency.Critical && !av.escribiendo
                    interval: av.noti && av.noti.expireTimeout > 0 ? av.noti.expireTimeout : Ajustes.a.notifDuracion
                    onTriggered: if (av.noti) Notificaciones.cerrarEmergente(av.noti)
                }
                // the app changed it while on screen (a download): it counts again from there
                Connections { target: av.noti; ignoreUnknownSignals: true
                    function onBodyChanged() { if (plazo.running) plazo.restart(); av.copia = ventana.copiar(av.noti) }
                    function onSummaryChanged() { if (plazo.running) plazo.restart(); av.copia = ventana.copiar(av.noti) }
                    function onHintsChanged() { if (plazo.running) plazo.restart(); av.copia = ventana.copiar(av.noti) } }
            }
        }
    }
    }
}
