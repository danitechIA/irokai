pragma Singleton
import QtQuick
import Quickshell
import "../nucleo"
import "../modulos/lanzador/Tempo.js" as Tempo

// What is running right now and you want to keep an eye on: a recording, a timer or a focus round (in that order). While there
// is one, every bar shows its count where the date goes (Reloj.fechaBarra), so no shape needs a place of its own for it.
Singleton {
    readonly property var ronda: Pomodoros.enMarcha
    readonly property string tipo: Grabacion.activa ? "grabar" : Temporizadores.proximo ? "temporizador" : ronda ? (ronda.descanso ? "descanso" : "ronda") : ""
    readonly property string icono: ({ grabar: "󰑊", temporizador: "󰔛", ronda: "󰓾", descanso: "󰅶" })[tipo] || ""
    readonly property string cuenta: tipo === "grabar" ? Grabacion.tiempo : tipo === "temporizador" ? Tempo.queda(Temporizadores.proximo.fin - Temporizadores.ahora)
                                   : tipo ? Tempo.queda(ronda.quedan * 1000) : ""
    readonly property string texto: tipo ? icono + "  " + cuenta : ""
    // for the bars on the side: "24:10" fits, "1:02:33" doesn't
    readonly property string corta: cuenta.split(":").length > 2 ? cuenta.split(":").slice(0, 2).join("h") : cuenta
    readonly property color tono: tipo === "grabar" ? Paleta.error : tipo === "descanso" ? Paleta.terciario : Paleta.acento
}
