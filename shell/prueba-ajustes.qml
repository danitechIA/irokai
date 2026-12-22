// Settings core test, no windows: QT_QPA_PLATFORM=offscreen HOME=<empty> qs -p shell/prueba-ajustes.qml
// Checks: reading and validating shell.json (broken values → defaults, ranges clamped, unknown keys kept),
// writing and saving, reset, export/apply, and that every schema setting accepts its default and its extremes.
import QtQuick
import Quickshell
import "nucleo"
import "nucleo/Esquema.js" as Esq

ShellRoot {
    property int fallos: 0
    function mal(t) { console.log("✘ " + t); fallos++ }
    function ok(t) { console.log("✔ " + t) }
    function igual(a, b, t) { if (JSON.stringify(a) === JSON.stringify(b)) ok(t); else mal(t + ": " + JSON.stringify(a) + " ≠ " + JSON.stringify(b)) }
    Timer {
        id: prueba; interval: 100
        onTriggered: {
            const A = Ajustes.a
            igual(A.barraAlto, 64, "un número fuera de rango se recorta (999 → 64)")
            igual(A.radio, 18, "un valor roto vuelve al de fábrica")
            igual(A.panelAnim, "escala", "un valor válido se respeta")
            igual(Ajustes.extra.desconocida, 1, "una clave desconocida se conserva")
            A.dockTam = 52
            igual(A.dockTam, 52, "se puede escribir como siempre")
            igual(Ajustes.fijar("dockTam", 9999), true, "fijar acepta y recorta"); igual(A.dockTam, 72, "…al máximo")
            igual(Ajustes.fijar("panelAnim", "inventada"), false, "fijar rechaza una opción que no existe")
            Ajustes.restablecer("dockTam"); igual(A.dockTam, 46, "restablecer vuelve al de fábrica")
            const ex = Ajustes.exportar()
            igual(ex.noMolestar, undefined, "lo personal no se exporta")
            A.radio = 4; Ajustes.aplicar(ex, true); igual(A.radio, 18, "aplicar un perfil")
            // an empty or damaged profile doesn't reset the look
            A.radio = 4; igual(Ajustes.aplicar({}, true), false, "un perfil vacío se rechaza"); igual(A.radio, 4, "…y no toca nada")
            igual(Ajustes.aplicar({ radio: "x", dockTam: 50 }, true), true, "un perfil con algo válido se aplica")
            igual(A.radio, 4, "…un valor malo se queda como estaba"); igual(A.dockTam, 50, "…el bueno se pone")
            let n = 0
            for (const e of Esq.lista()) {
                if (e.tipo === "num") { Ajustes.fijar(e.k, e.min); Ajustes.fijar(e.k, e.max) }
                if (e.tipo === "op") for (const o of e.ops) Ajustes.fijar(e.k, o[0])
                if (e.tipo === "si") { Ajustes.fijar(e.k, !e.def) }
                Ajustes.restablecer(e.k); n++
            }
            ok(n + " ajustes recorridos")
            // Lists that come in through a QML function (as from "irokai ajuste poner") used to be rejected
            igual(Ajustes.fijar("calendarios", ["/tmp/a.ics"]), true, "una lista de calendarios se acepta")
            igual(Ajustes.fijar("rapidosBotones", ["luz", "tema"]), true, "una lista de botones se acepta")
            igual(Ajustes.fijar("widgets", { no: "es lista" }), false, "un objeto donde va una lista se rechaza")
            // widgets with junk in them: only objects with a type, x/y between 0 and 1, 40 at most
            Ajustes.fijar("widgets", [null, 5, "x", [], {}, { tipo: "reloj", x: 1e308, y: "abc" }, { tipo: "dia", x: 0.5, y: -3 }])
            igual(JSON.stringify(A.widgets), JSON.stringify([{ tipo: "reloj", x: 1 }, { tipo: "dia", x: 0.5, y: 0 }]), "widgets con basura se limpian")
            const muchos = []; for (let i = 0; i < 207; i++) muchos.push({ tipo: "reloj", x: 0.5, y: 0.5 })
            Ajustes.fijar("widgets", muchos); igual(A.widgets.length, 40, "como mucho 40 widgets")
            Ajustes.restablecer("widgets")
            Ajustes.restablecer("calendarios"); Ajustes.restablecer("rapidosBotones")
            // Looks and undo
            const radioAntes = A.radio, piezasAntes = JSON.stringify(A.barraPiezas)
            igual(Ajustes.ponerLook("ventanas"), true, "poner un look")
            igual(A.barraPosicion, "abajo", "…cambia lo suyo")
            igual(Ajustes.deshacer(), true, "deshacer el look")
            igual(A.barraPosicion, "arriba", "…vuelve la barra")
            igual(A.radio, radioAntes, "…y el redondeo")
            igual(JSON.stringify(A.barraPiezas), piezasAntes, "…y las piezas")
            for (let i = 0; i < 25; i++) Ajustes.lookSiguiente()
            ok("25 looks seguidos sin errores")
            // a look leaves nothing behind for the next one, unless you changed it yourself since
            for (const e of Esq.lista()) Ajustes.restablecer(e.k)
            Ajustes.ponerLook("obsidiana"); igual(A.sombras, false, "obsidiana quita las sombras")
            Ajustes.fijar("radio", 13)
            Ajustes.ponerLook("ref-texto", { notifCara: "consola", dockTam: 60 }, "editor"); igual(A.escritorio, "editor", "se recuerda el escritorio puesto")
            Ajustes.ponerLook("terminal"); igual(A.cristal, Esq.defecto("cristal"), "el cristal vuelve solo")
            igual(A.escritorio, "", "un look suelto no es un escritorio")
            Ajustes.fijar("animVelocidad", 1.3); Ajustes.ponerLook("islas"); igual(A.animVelocidad, 1.3, "lo que cambiaste tú se respeta")
            igual(JSON.stringify(A.fuenteNumeros), JSON.stringify(Esq.defecto("fuenteNumeros")), "la letra de los relojes vuelve sola")
            igual(Ajustes.ponerLook("no-existe"), false, "un look que no existe no hace nada")
            for (const e of Esq.lista()) Ajustes.restablecer(e.k)
            fin.start()
        }
    }
    Timer { running: true; interval: 50; repeat: true; onTriggered: if (Ajustes.cargado) { stop(); prueba.start() } }
    Timer { running: true; interval: 8000; onTriggered: { console.log("✘ Ajustes no llegó a cargar"); Qt.exit(1) } }
    Timer { id: fin; interval: 900; onTriggered: {
        console.log(fallos ? "FALLOS " + fallos : "TODO BIEN"); Qt.exit(fallos ? 1 : 0) } }
}
