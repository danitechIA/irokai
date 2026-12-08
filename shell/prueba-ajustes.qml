// Prueba del núcleo de ajustes sin ventanas: QT_QPA_PLATFORM=offscreen HOME=<vacío> qs -p shell/prueba-ajustes.qml
// Comprueba: lee y valida shell.json (valores rotos → de fábrica, recorta rangos, conserva claves desconocidas),
// escribir y guardar, restablecer, exportar/aplicar, y que cada ajuste del esquema acepta su valor de fábrica y sus extremos.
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
            igual(A.barraAlto, 48, "un número fuera de rango se recorta (999 → 48)")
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
            // un perfil vacío o dañado no resetea el look (auditoría de robustez)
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
            // Listas que llegan por una función de QML (como desde «irokai ajuste poner»): antes se rechazaban
            igual(Ajustes.fijar("calendarios", ["/tmp/a.ics"]), true, "una lista de calendarios se acepta")
            igual(Ajustes.fijar("rapidosBotones", ["luz", "tema"]), true, "una lista de botones se acepta")
            igual(Ajustes.fijar("widgets", { no: "es lista" }), false, "un objeto donde va una lista se rechaza")
            // widgets con basura (auditoría de robustez): solo objetos con tipo, x/y entre 0 y 1, como mucho 40
            Ajustes.fijar("widgets", [null, 5, "x", [], {}, { tipo: "reloj", x: 1e308, y: "abc" }, { tipo: "dia", x: 0.5, y: -3 }])
            igual(JSON.stringify(A.widgets), JSON.stringify([{ tipo: "reloj", x: 1 }, { tipo: "dia", x: 0.5, y: 0 }]), "widgets con basura se limpian")
            const muchos = []; for (let i = 0; i < 207; i++) muchos.push({ tipo: "reloj", x: 0.5, y: 0.5 })
            Ajustes.fijar("widgets", muchos); igual(A.widgets.length, 40, "como mucho 40 widgets")
            Ajustes.restablecer("widgets")
            Ajustes.restablecer("calendarios"); Ajustes.restablecer("rapidosBotones")
            // Looks y deshacer
            const radioAntes = A.radio, piezasAntes = JSON.stringify(A.barraPiezas)
            igual(Ajustes.ponerLook("ventanas"), true, "poner un look")
            igual(A.barraPosicion, "abajo", "…cambia lo suyo")
            igual(Ajustes.deshacer(), true, "deshacer el look")
            igual(A.barraPosicion, "arriba", "…vuelve la barra")
            igual(A.radio, radioAntes, "…y el redondeo")
            igual(JSON.stringify(A.barraPiezas), piezasAntes, "…y las piezas")
            for (let i = 0; i < 25; i++) Ajustes.lookSiguiente()
            ok("25 looks seguidos sin errores")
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
