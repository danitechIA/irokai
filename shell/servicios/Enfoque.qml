pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "../modulos/widgets/Catalogo.js" as Cat

// What the Focus panel works with: the same round as your Pomodoro widget and the same list as your Tasks widget if you
// have them (their own ones if you don't), and the stopwatch.
Singleton {
    id: raiz
    readonly property int iRonda: Widgets_.lista.findIndex(w => w.tipo === "pomodoro")
    readonly property var widget: iRonda >= 0 ? Widgets_.lista[iRonda] : null
    readonly property string uid: widget ? widget.uid || "pomodoro" + iRonda : "enfoque"
    readonly property int trabajo: (widget ? Cat.opcion(widget, "trabajo") : Ajustes.a.enfoqueTrabajo) * 60
    readonly property int pausa: (widget ? Cat.opcion(widget, "descanso") : Ajustes.a.enfoquePausa) * 60
    readonly property var e: Pomodoros.de(uid, trabajo)
    readonly property string uidTareas: { const i = Widgets_.lista.findIndex(w => w.tipo === "tareas"); return i < 0 ? "enfoque" : Widgets_.lista[i].uid || "tareas" + i }
    onTrabajoChanged: Pomodoros.ajustarTrabajo(uid, trabajo)
    function alternar() { Pomodoros.alternar(uid, trabajo, pausa) }
    function reiniciar() { Pomodoros.reiniciar(uid, trabajo) }
    function saltar() { Pomodoros.saltar(uid, trabajo, pausa) }
    function duraciones(t, p) {
        if (widget) { Widgets_.cambiar(iRonda, "trabajo", t); Widgets_.cambiar(iRonda, "descanso", p) }
        else { Ajustes.a.enfoqueTrabajo = t; Ajustes.a.enfoquePausa = p }
    }

    // stopwatch: counts from the clock, so closing the panel or suspending doesn't stop it
    property real desde: 0          // 0 = stopped
    property real acumulado: 0
    property var vueltas: []
    property real ahora: 0
    readonly property bool contando: desde > 0
    readonly property real cronometro: acumulado + (contando ? Math.max(0, ahora - desde) : 0)
    function contar() { ahora = Date.now(); if (contando) { acumulado += ahora - desde; desde = 0 } else desde = ahora }
    function vuelta() { ahora = Date.now(); vueltas = [cronometro].concat(vueltas).slice(0, 50) }
    function aCero() { desde = 0; acumulado = 0; vueltas = [] }
    // tenths only while somebody is looking
    Timer { interval: 100; repeat: true; triggeredOnStart: true; running: raiz.contando && Paneles.abierto === "enfoque"; onTriggered: raiz.ahora = Date.now() }

    IpcHandler {
        target: "enfoque"
        function alternar(): void { raiz.alternar() }
        function saltar(): void { raiz.saltar() }
        function reiniciar(): void { raiz.reiniciar() }
        function cronometro(): void { raiz.contar() }
        function estado(): string { return JSON.stringify({ corriendo: raiz.e.corriendo, descanso: raiz.e.descanso, quedan: raiz.e.quedan, hoy: Pomodoros.hoy.rondas, callando: Pomodoros.callando }) }
    }
}
