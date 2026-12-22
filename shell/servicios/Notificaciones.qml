pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../compositor"
import "../nucleo"
import "Repetidos.js" as Repetidos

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
    Connections { target: Escena; function onRawEvent(e) { if (e.name === "screencast") raiz.compartiendo = e.data.split(",")[0] === "1" } }
    readonly property bool silencioFirme: Ajustes.a.noMolestar || Pantalla.presentando || porHorario || (compartiendo && Ajustes.a.silencioAlCompartir)
    // while a focus round runs ("Sin avisos mientras me concentro") only the round's own notices come through
    readonly property bool silencio: silencioFirme || Pomodoros.callando
    signal nueva(var n)
    // Do not disturb for a while (quick settings → arrow next to Do not disturb): lifts itself at the set time
    function noMolestarDurante(ms) { Ajustes.a.noMolestarFin = ms > 0 ? Date.now() + ms : 0; Ajustes.a.noMolestar = true; Ajustes.guardar() }
    function hastaManana() { const d = new Date(); d.setHours(8, 0, 0, 0); if (d.getTime() <= Date.now()) d.setDate(d.getDate() + 1); return d.getTime() - Date.now() }
    Timer { interval: 20000; repeat: true; triggeredOnStart: true; running: Ajustes.a.noMolestar && Ajustes.a.noMolestarFin > 0
        onTriggered: if (Date.now() >= Ajustes.a.noMolestarFin) { Ajustes.a.noMolestar = false; Ajustes.a.noMolestarFin = 0; Ajustes.guardar() } }
    Connections { target: Ajustes; function onCambiado(k) { if (k === "noMolestar" && !Ajustes.a.noMolestar && Ajustes.a.noMolestarFin) Ajustes.a.noMolestarFin = 0 } }

    readonly property bool activo: servidor.objectName !== "" || true

    // what is removed from the history leaves the screen too (an urgent one stayed floating after emptying the list)
    function retirar(cuales) { for (const n of emergentes.filter(cuales)) try { n.dismiss() } catch (e) {} }
    function quitar(id) { lista = lista.filter(x => x.id !== id); retirar(n => String(id).indexOf(n.id + "-") === 0); guardar.restart() }
    function quitarApp(app) { lista = lista.filter(x => x.app !== app); retirar(n => (n.appName || "") === app); guardar.restart() }
    property var veces: ({})        // live notification id → times the same one has arrived ("×3")
    // history grouped by app (most recent first) for the notification centre
    readonly property var agrupada: {
        const orden = []; for (const n of lista) if (orden.indexOf(n.app) < 0) orden.push(n.app)
        return orden.reduce((r, a) => r.concat(lista.filter(n => n.app === a)), [])
    }
    // Muted apps (bell in the notification centre): straight to the history, without popping up. Urgent ones still show.
    readonly property var calladas: Array.isArray(Ajustes.a.avisosCallados) ? Ajustes.a.avisosCallados : []
    function callada(app) { return calladas.indexOf(app) >= 0 }
    function callar(app, si) { ponerRegla(app, si ? "callada" : "normal") }
    // One rule per app (Centre → Notifications → By app). "siempre" gets through Do not disturb, but never while the screen is
    // being shared or presented: there other people would read it. "nunca" isn't even kept. Urgent ones ignore the rule.
    readonly property var reglas: ({ callada: "avisosCallados", siempre: "avisosSiempre", nunca: "avisosNunca" })
    function regla(app) { for (const r in reglas) if ((Ajustes.a[reglas[r]] || []).indexOf(app) >= 0) return r; return "normal" }
    function ponerRegla(app, cual) {
        for (const r in reglas) {
            const l = Ajustes.a[reglas[r]] || [], esta = l.indexOf(app) >= 0
            if (r === cual ? !esta : esta) Ajustes.a[reglas[r]] = r === cual ? l.concat([app]) : l.filter(x => x !== app)
        }
        if (cual === "nunca") quitarApp(app)
        Ajustes.guardar()
    }
    // apps to offer in the Centre: the ones that have a rule or something in the history. As text, so that a new notification
    // from an app already there doesn't rebuild every row of the Centre
    readonly property string appsConocidas: { const a = []; for (const r in reglas) for (const x of Ajustes.a[reglas[r]] || []) if (a.indexOf(x) < 0) a.push(x)
        for (const n of lista) if (a.indexOf(n.app) < 0) a.push(n.app)
        return JSON.stringify(a.sort((x, y) => x.toLowerCase() < y.toLowerCase() ? -1 : 1)) }
    // "Clear" can be undone for a few seconds: one slip emptied the whole history
    property var limpiados: []
    Timer { id: olvidarLimpiados; interval: 10000; onTriggered: raiz.limpiados = [] }
    function limpiar() { if (lista.length) { limpiados = lista; olvidarLimpiados.restart() } lista = []; retirar(() => true); guardar.restart() }
    function recuperar() { if (!limpiados.length) return; lista = lista.concat(limpiados); limpiados = []; olvidarLimpiados.stop(); guardar.restart() }
    // "Remind me later" (the clock on each notification): it leaves the screen and the history and comes back at its time, also
    // after a restart (~/.local/state/irokai/avisos-pospuestos.json). It returns without the app's buttons, which are gone by then.
    property var pospuestos: []     // [{ fin (ms), app, entrada, icono, titulo, cuerpo }], soonest first
    function ponerPospuestos(l) { pospuestos = l.slice().sort((a, b) => a.fin - b.fin); ficheroPos.setText(JSON.stringify(pospuestos)) }
    function posponer(n, viva, ms) {
        if (!n || !(ms > 0)) return
        const e = !viva ? n : lista.find(x => String(x.id).indexOf(n.id + "-") === 0)
            || { app: n.appName || "", entrada: n.desktopEntry || "", icono: n.appIcon || "", titulo: n.summary || "", cuerpo: n.body || "" }
        ponerPospuestos(pospuestos.concat([{ fin: Date.now() + ms, app: e.app, entrada: e.entrada || "", icono: e.icono || "", titulo: e.titulo, cuerpo: e.cuerpo }]))
        if (e.id) quitar(e.id); else n.dismiss()
    }
    function devolver(cuales) {
        const van = pospuestos.filter(cuales); if (!van.length) return
        ponerPospuestos(pospuestos.filter(x => van.indexOf(x) < 0))
        for (const e of van) Quickshell.execDetached(["notify-send", "-a", e.app || "Irokai", "-h", "string:x-irokai:pospuesto"]
            .concat(e.icono && e.icono.indexOf("image:") !== 0 ? ["-i", e.icono] : [], e.entrada ? ["-h", "string:desktop-entry:" + e.entrada] : [],
                    ["--", e.titulo || e.app || "Irokai", e.cuerpo || ""]))
    }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: raiz.pospuestos.length > 0 && !raiz.silencioFirme   // (in do not disturb they wait: they would go by unseen)
        onTriggered: { const t = Date.now(); raiz.devolver(x => x.fin <= t) } }
    FileView { id: ficheroPos; path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/avisos-pospuestos.json"
        atomicWrites: true; printErrors: false
        onLoaded: { try { const l = JSON.parse(text()); if (Array.isArray(l)) raiz.pospuestos = l.filter(x => x && x.fin > 0).sort((a, b) => a.fin - b.fin) } catch (e) {} } }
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
            const urgente = n.urgency === NotificationUrgency.Critical
            const regla = raiz.regla(e.app)
            if (regla === "nunca" && !urgente) { n.expire(); return }
            if (!n.transient) {         // (the app asks for passing ones not to be kept)
                // Under Do not disturb each update of a progress bar arrives as a new notification (the previous one was already
                // released): it takes the place of the last one instead of filling the history and pushing the others out
                const avanza = !!n.hints && n.hints["value"] !== undefined
                const resto = avanza ? raiz.lista.filter(x => !(x.avanza && x.app === e.app && x.titulo === e.titulo && e.hora - x.hora < 600000)) : raiz.lista
                if (avanza) e.avanza = true
                raiz.lista = Repetidos.poner(resto, e).slice(0, 100)
                guardar.restart()
                // a download that updates its own notification: the history keeps the last text, not "20 %"
                const cambia = () => { raiz.cambiadas[e.id] = n; alDia.start() }
                n.summaryChanged.connect(cambia); n.bodyChanged.connect(cambia)
                n.closed.connect(() => { raiz.ponerAlDia(); delete raiz.cambiadas[e.id] })
            }
            const ronda = !raiz.silencioFirme && !!n.hints && ["ronda", "pospuesto", "cita"].indexOf(n.hints["x-irokai"]) >= 0      // (what you asked to be reminded of shows even from a muted app; your meetings, also in the middle of a focus round)
            const pasa = regla === "siempre" && !Pantalla.presentando && !raiz.compartiendo
            if ((!raiz.silencio && regla !== "callada") || urgente || ronda || pasa) {
                const antes = raiz.emergentes.find(x => Repetidos.igual({ app: x.appName || "", titulo: x.summary || "", cuerpo: x.body || "" }, e))
                if (antes) {
                    const cuantas = (raiz.veces[antes.id] || 1) + 1
                    antes.expire()
                    raiz.veces = Object.assign({}, raiz.veces, { [n.id]: cuantas })
                }
                raiz.emergentes = raiz.emergentes.concat([n]); raiz.nueva(n)
                const suyo = n.id
                n.closed.connect(() => { raiz.emergentes = raiz.emergentes.filter(x => x !== n); delete raiz.veces[suyo] })
                // burst (an app sending hundreds): at most 20 queued; older ones are released (they stay in the history).
                // Otherwise they waited without expiring and kept popping up for minutes, one after another
                const sobran = raiz.emergentes.length - 20
                if (sobran > 0) for (const x of raiz.emergentes.slice(0, sobran)) if (x.urgency !== NotificationUrgency.Critical) x.expire()
            } else n.expire()   // with Do not disturb it isn't shown: it's already in the history, release it now
        }
    }

    property var cambiadas: ({})        // history id → live notification whose text changed
    function ponerAlDia() {
        const c = cambiadas; if (!Object.keys(c).length) return
        cambiadas = {}
        lista = lista.map(x => c[x.id] ? Object.assign({}, x, { titulo: c[x.id].summary || "", cuerpo: c[x.id].body || "", hora: Date.now() }) : x)
        guardar.restart()
    }
    Timer { id: alDia; interval: 400; onTriggered: raiz.ponerAlDia() }      // (a progress bar can change many times a second)
    Timer { id: guardar; interval: 800; onTriggered: archivo.setText(JSON.stringify(raiz.lista)) }
    Connections { target: Ajustes; function onASalvo() { if (guardar.running) { guardar.stop(); archivo.blockWrites = true; archivo.setText(JSON.stringify(raiz.lista)); archivo.blockWrites = false } } }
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
        function callar(app: string, si: string): void { raiz.callar(app, si !== "no") }
        function regla(app: string, cual: string): string { if (cual === "normal" || raiz.reglas[cual]) raiz.ponerRegla(app, cual); return raiz.regla(app) }
        function cuantas(): int { return raiz.lista.length }
        function posponer(app: string, minutos: string): void { const e = raiz.lista.find(x => x.app === app); if (e) raiz.posponer(e, false, parseFloat(minutos) * 60000) }
        function pospuestos(): string { return JSON.stringify(raiz.pospuestos) }
    }
}
