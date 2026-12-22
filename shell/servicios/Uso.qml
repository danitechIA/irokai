pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../compositor"
import "../nucleo"
import "Uso.js" as U

// Screen time: how long each app is in front, and a nudge to rest. Off by default. Only on this computer
// (~/.local/state/irokai/uso.json, 14 days, app names only: never window titles). Nothing counts while the session is
// locked or nobody has touched anything for 3 minutes (a playing video counts: it holds the idle inhibitor).
Singleton {
    id: raiz
    readonly property int paso: 15
    readonly property bool encendido: Ajustes.a.usoActivo && !Sesion.dev
    readonly property bool contando: (encendido || Ajustes.a.descansoCada > 0) && !Sesion.bloqueada && !quieto.isIdle
    property var dias: ({})
    property var hoy: new Date()
    property bool cargado: false
    readonly property var deHoy: dias[U.clave(hoy)] || ({})
    readonly property var semana: U.semana(dias, hoy)
    readonly property int totalHoy: U.total(deHoy)
    readonly property var primeras: U.primeras(deHoy, 6)
    function texto(s) { return U.texto(s) }

    // seconds in a row without a pause: the break reminder counts from the last real rest
    property int seguido: 0
    property real parado: 0
    onContandoChanged: {
        if (!contando) { parado = Date.now(); return }
        // the 3 idle minutes had already gone by; after a lock, it's a rest from 3 minutes on
        if (quieto.descanso || Date.now() - parado > 180000) seguido = 0
        quieto.descanso = false
    }
    IdleMonitor { id: quieto
        property bool descanso: false
        enabled: raiz.encendido || Ajustes.a.descansoCada > 0
        timeout: 180; respectInhibitors: true
        onIsIdleChanged: if (isIdle) descanso = true }

    property int sinGuardar: 0
    Timer { interval: raiz.paso * 1000; repeat: true; running: raiz.contando; onTriggered: raiz.tic() }
    function tic() {
        hoy = new Date()
        seguido += paso
        if (Ajustes.a.descansoCada > 0 && seguido >= Ajustes.a.descansoCada * 60) {
            // nobody wants it in the middle of a presentation: it waits until the end
            if (!Pantalla.presentando) { Avisos.mostrar(Idioma.t("Toca descansar"), Idioma.t("Llevas un buen rato seguido: levántate y mira lejos un momento"), "󰒲"); seguido = 0 }
        }
        if (!encendido || !cargado) return
        const v = Escena.activeToplevel, c = v ? Dock.clase(v) : ""
        if (!c) return
        dias = U.sumar(dias, U.clave(hoy), c, paso)
        if (++sinGuardar >= 4) guardar()          // once a minute, not on every tick
    }
    function guardar() { sinGuardar = 0; archivo.setText(JSON.stringify({ dias: U.limpiar({ dias: dias }, hoy) })) }
    function borrar() { dias = ({}); guardar() }
    Connections { target: Ajustes; function onASalvo() { if (raiz.sinGuardar > 0) { archivo.blockWrites = true; raiz.guardar(); archivo.blockWrites = false } } }
    FileView { id: archivo; path: Quickshell.env("HOME") + "/.local/state/irokai/uso.json"; atomicWrites: true; printErrors: false
        onLoaded: { if (raiz.cargado) return; try { raiz.dias = U.limpiar(JSON.parse(text()), new Date()) } catch (e) {} raiz.cargado = true }
        onLoadFailed: raiz.cargado = true }
    IpcHandler {
        target: "uso"
        function hoy(): string { return JSON.stringify(raiz.deHoy) }
        function estado(): string { return JSON.stringify({ encendido: raiz.encendido, contando: raiz.contando, quieto: quieto.isIdle, bloqueada: Sesion.bloqueada, cargado: raiz.cargado, seguido: raiz.seguido,
            app: Escena.activeToplevel ? Dock.clase(Escena.activeToplevel) : "" }) }
        function borrar(): void { raiz.borrar() }
    }
}
