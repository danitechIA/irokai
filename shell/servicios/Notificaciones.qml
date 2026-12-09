pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Hyprland
import "../nucleo"

// Our own notification server. Keeps the history (100 max) in ~/.cache/irokai/notificaciones.json
Singleton {
    id: raiz
    property var lista: []          // history: {id, app, icono, titulo, cuerpo, imagen, hora, urgencia}
    property var emergentes: []
    // Do not disturb: manual or scheduled (from "desde" to "hasta", across midnight too)
    readonly property bool porHorario: { const a = Ajustes.a; if (!a.noMolestarHorario) return false
        const h = Reloj.fecha.getHours(); if (a.noMolestarDesde === a.noMolestarHasta) return true; return a.noMolestarDesde > a.noMolestarHasta ? (h >= a.noMolestarDesde || h < a.noMolestarHasta) : (h >= a.noMolestarDesde && h < a.noMolestarHasta) }
    // screen sharing (Hyprland reports "screencast>>1,…" when it starts and "screencast>>0,…" when it ends)
    property bool compartiendo: false
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "screencast") raiz.compartiendo = e.data.split(",")[0] === "1" } }
    readonly property bool silencio: Ajustes.a.noMolestar || porHorario || (compartiendo && Ajustes.a.silencioAlCompartir)     // live Notification objects currently on screen
    signal nueva(var n)
    // Do not disturb for a while (quick settings → arrow next to Do not disturb): lifts itself at the set time
    function noMolestarDurante(ms) { Ajustes.a.noMolestarFin = ms > 0 ? Date.now() + ms : 0; Ajustes.a.noMolestar = true; Ajustes.guardar() }
    function hastaManana() { const d = new Date(); d.setHours(8, 0, 0, 0); if (d.getTime() <= Date.now()) d.setDate(d.getDate() + 1); return d.getTime() - Date.now() }
    Timer { interval: 20000; repeat: true; triggeredOnStart: true; running: Ajustes.a.noMolestar && Ajustes.a.noMolestarFin > 0
        onTriggered: if (Date.now() >= Ajustes.a.noMolestarFin) { Ajustes.a.noMolestar = false; Ajustes.a.noMolestarFin = 0; Ajustes.guardar() } }
    Connections { target: Ajustes; function onCambiado(k) { if (k === "noMolestar" && !Ajustes.a.noMolestar && Ajustes.a.noMolestarFin) Ajustes.a.noMolestarFin = 0 } }

    readonly property bool activo: servidor.objectName !== "" || true

    function quitar(id) { lista = lista.filter(x => x.id !== id); guardar.restart() }
    function quitarApp(app) { lista = lista.filter(x => x.app !== app); guardar.restart() }
    // history grouped by app (most recent first) for the notification centre
    readonly property var agrupada: {
        const orden = []; for (const n of lista) if (orden.indexOf(n.app) < 0) orden.push(n.app)
        return orden.reduce((r, a) => r.concat(lista.filter(n => n.app === a)), [])
    }
    function limpiar() { lista = []; guardar.restart() }
    // Once it leaves the screen (timeout), the notification is released: it stays in the history (lista) and the app
    // knows it was seen. Keeping it "tracked" forever meant none got released under Do not disturb and memory grew with each one.
    function cerrarEmergente(n) {
        if (emergentes.indexOf(n) < 0) return
        emergentes = emergentes.filter(x => x !== n)
        try { if (n && n.tracked) n.expire() } catch (e) {}
    }

    NotificationServer {
        id: servidor
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: true   // reply from the notification
        onNotification: (n) => {
            n.tracked = true
            const e = { id: n.id + "-" + Date.now(), app: n.appName || "", entrada: n.desktopEntry || "", icono: n.appIcon || "", titulo: n.summary || "",
                        cuerpo: n.body || "", imagen: n.image || "", hora: Date.now(), urgencia: n.urgency }
            raiz.lista = [e].concat(raiz.lista).slice(0, 100)
            guardar.restart()
            const urgente = n.urgency === NotificationUrgency.Critical
            if (!raiz.silencio || urgente) {
                raiz.emergentes = raiz.emergentes.concat([n]); raiz.nueva(n)
                n.closed.connect(() => { raiz.emergentes = raiz.emergentes.filter(x => x !== n) })
                // burst (an app sending hundreds): at most 20 queued; older ones are released (they stay in the history).
                // Otherwise they waited without expiring and kept popping up for minutes, one after another
                const sobran = raiz.emergentes.length - 20
                if (sobran > 0) for (const x of raiz.emergentes.slice(0, sobran)) if (x.urgency !== NotificationUrgency.Critical) x.expire()
            } else n.expire()   // with Do not disturb it isn't shown: it's already in the history, release it now
        }
    }

    Timer { id: guardar; interval: 800; onTriggered: archivo.setText(JSON.stringify(raiz.lista)) }
    FileView {
        id: archivo
        path: Quickshell.env("HOME") + "/.cache/irokai/notificaciones.json"
        atomicWrites: true; printErrors: false
        onLoaded: { try { raiz.lista = JSON.parse(text()) } catch (e) {} }
    }
    IpcHandler {
        target: "notificaciones"
        function noMolestar(v: string): void { Ajustes.a.noMolestar = v === "si" ? true : v === "no" ? false : !Ajustes.a.noMolestar }
        function limpiar(): void { raiz.limpiar() }
        function cuantas(): int { return raiz.lista.length }
    }
}
