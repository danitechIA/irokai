import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import "../../nucleo"
import "../../servicios"

// Popups at the top right, only on the focused display; they leave on their own (except urgent ones)
PanelWindow {
    id: ventana
    required property var modelData
    screen: modelData
    visible: Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === modelData.name && Notificaciones.emergentes.length > 0 && Paneles.abierto !== "notificaciones"
    // Where they appear, how many at once and their width (Centre → Notifications and volume)
    readonly property string pos: Ajustes.a.notifPosicion
    readonly property int ancho: Ajustes.a.notifAncho
    anchors { top: pos.indexOf("arriba") === 0; bottom: pos.indexOf("abajo") === 0; right: pos.indexOf("derecha") > 0; left: pos.indexOf("izquierda") > 0 }
    margins { top: 6; right: 10; left: 10; bottom: 10 }
    implicitWidth: ancho + 20; implicitHeight: columna.implicitHeight + 10
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "irokai-avisos"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand   // for typing a reply (only after clicking into it)
    readonly property var porId: { const m = {}; for (const x of Notificaciones.emergentes) m[x.id] = x; return m }
    ListModel { id: lista }
    // only the focused display holds the popups (the other doesn't create them: no extra work or images in memory)
    readonly property bool enfocada: Hyprland.focusedMonitor !== null && Hyprland.focusedMonitor.name === modelData.name
    onEnfocadaChanged: sincronizar()
    function sincronizar() {
        const quiero = enfocada ? Notificaciones.emergentes.slice(-Ajustes.a.notifMax).map(x => x.id) : []
        for (let i = lista.count - 1; i >= 0; i--) if (quiero.indexOf(lista.get(i).nid) < 0) lista.remove(i)
        for (const id of quiero) { let esta = false; for (let i = 0; i < lista.count; i++) if (lista.get(i).nid === id) { esta = true; break } if (!esta) lista.append({ nid: id }) }
    }
    Connections { target: Notificaciones; function onEmergentesChanged() { ventana.sincronizar() } }
    Connections { target: Ajustes.a; function onNotifMaxChanged() { ventana.sincronizar() } }
    Component.onCompleted: sincronizar()
    Column {
        id: columna
        x: 10; width: ventana.ancho; spacing: Math.round(8 * Estilo.aire)
        move: Transition { NumberAnimation { properties: "y"; duration: Estilo.normal; easing.type: Easing.OutCubic } }
        add: Transition { NumberAnimation { properties: "x"; from: ventana.pos.indexOf("izquierda") > 0 ? -ventana.ancho : ventana.pos.indexOf("centro") > 0 ? 10 : ventana.ancho + 20; duration: Estilo.lento; easing.type: Easing.OutQuint } }
        // A list that changes one item at a time (ListModel of ids): when a popup comes or goes, the rest stay as they are.
        // Recreating all of them made them flicker, replay their entry and restart their timeout.
        Repeater {
            model: lista
            Aviso {
                id: av
                required property int nid
                readonly property var noti: ventana.porId[nid] || null
                visible: noti !== null
                n: noti; viva: true; width: ventana.ancho
                onCerrar: if (noti) noti.dismiss()
                Timer {
                    running: av.noti !== null && av.noti.urgency !== NotificationUrgency.Critical && !av.escribiendo
                    interval: av.noti && av.noti.expireTimeout > 0 ? av.noti.expireTimeout : Ajustes.a.notifDuracion
                    onTriggered: if (av.noti) Notificaciones.cerrarEmergente(av.noti)
                }
            }
        }
    }
}
