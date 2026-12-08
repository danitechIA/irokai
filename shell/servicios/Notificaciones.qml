pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Hyprland
import "../nucleo"

// Servidor de notificaciones propio. Guarda el historial (máx. 100) en ~/.cache/irokai/notificaciones.json
Singleton {
    id: raiz
    property var lista: []          // historial: {id, app, icono, titulo, cuerpo, imagen, hora, urgencia}
    property var emergentes: []
    // No molestar: a mano o por horario (de «desde» a «hasta», también pasando la medianoche)
    readonly property bool porHorario: { const a = Ajustes.a; if (!a.noMolestarHorario) return false
        const h = Reloj.fecha.getHours(); if (a.noMolestarDesde === a.noMolestarHasta) return true; return a.noMolestarDesde > a.noMolestarHasta ? (h >= a.noMolestarDesde || h < a.noMolestarHasta) : (h >= a.noMolestarDesde && h < a.noMolestarHasta) }
    // compartiendo pantalla (Hyprland avisa con «screencast>>1,…» al empezar y «screencast>>0,…» al acabar)
    property bool compartiendo: false
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "screencast") raiz.compartiendo = e.data.split(",")[0] === "1" } }
    readonly property bool silencio: Ajustes.a.noMolestar || porHorario || (compartiendo && Ajustes.a.silencioAlCompartir)     // objetos Notification vivos que se ven ahora
    signal nueva(var n)
    // No molestar durante un rato (Ajustes rápidos → flecha de No molestar): se quita solo al llegar la hora
    function noMolestarDurante(ms) { Ajustes.a.noMolestarFin = ms > 0 ? Date.now() + ms : 0; Ajustes.a.noMolestar = true; Ajustes.guardar() }
    function hastaManana() { const d = new Date(); d.setHours(8, 0, 0, 0); if (d.getTime() <= Date.now()) d.setDate(d.getDate() + 1); return d.getTime() - Date.now() }
    Timer { interval: 20000; repeat: true; triggeredOnStart: true; running: Ajustes.a.noMolestar && Ajustes.a.noMolestarFin > 0
        onTriggered: if (Date.now() >= Ajustes.a.noMolestarFin) { Ajustes.a.noMolestar = false; Ajustes.a.noMolestarFin = 0; Ajustes.guardar() } }
    Connections { target: Ajustes; function onCambiado(k) { if (k === "noMolestar" && !Ajustes.a.noMolestar && Ajustes.a.noMolestarFin) Ajustes.a.noMolestarFin = 0 } }

    readonly property bool activo: servidor.objectName !== "" || true

    function quitar(id) { lista = lista.filter(x => x.id !== id); guardar.restart() }
    function quitarApp(app) { lista = lista.filter(x => x.app !== app); guardar.restart() }
    // historial ordenado por app (la más reciente primero) para agruparlo en el centro de avisos
    readonly property var agrupada: {
        const orden = []; for (const n of lista) if (orden.indexOf(n.app) < 0) orden.push(n.app)
        return orden.reduce((r, a) => r.concat(lista.filter(n => n.app === a)), [])
    }
    function limpiar() { lista = []; guardar.restart() }
    // Al quitarse de la pantalla (tiempo cumplido), la notificación se suelta: queda en el historial (lista) y la app sabe
    // que ya se vio. Antes seguía «tracked» para siempre: con No molestar ninguna se soltaba y la memoria crecía con cada una.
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
        inlineReplySupported: true   // responder desde el aviso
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
                // ráfaga (una app que manda cientos): como mucho 20 en cola; las viejas se sueltan (siguen en el historial).
                // Antes se quedaban esperando sin caducar y salían durante minutos, una tras otra, al irse las visibles
                const sobran = raiz.emergentes.length - 20
                if (sobran > 0) for (const x of raiz.emergentes.slice(0, sobran)) if (x.urgency !== NotificationUrgency.Critical) x.expire()
            } else n.expire()   // con No molestar no se enseña: ya está en el historial, se suelta al momento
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
