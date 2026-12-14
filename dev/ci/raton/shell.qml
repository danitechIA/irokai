import QtQuick
import QtTest
import Quickshell
import "modulos/centro"
import "modulos/widgets"
import "servicios" as S
import "nucleo"

// Mouse tests of the colour editor, run by dev/ci/raton.sh (quickshell, offscreen: nothing shows on the desktop).
// Prints "OK <name>" or "FALLO <name>: …" and quits.
ShellRoot {
    FloatingWindow {
        id: ventana; implicitWidth: 1000; implicitHeight: 700; visible: true
        EditorColores {
            id: ed; width: 980
            roles: [["base","Fondo","Fondos","#101014"],["manto","M","Fondos","#0a0a0d"],["sup0","T","Fondos","#1a1a20"],["sup1","T2","Fondos","#22222a"],
                    ["sup2","T3","Fondos","#2c2c36"],["texto","Texto","Texto","#eeeeee"],["sub","S","Texto","#aaaaaa"],["borde","B","Texto","#555555"],
                    ["a1","Color principal","Acentos","#7aa2f7"],["a2","Secundario","Acentos","#bb9af7"],["a3","Terciario","Acentos","#9ece6a"],["err","E","Acentos","#f7768e"],
                    ["t0","r","Terminal","#ff0000"],["t1","g","Terminal","#00ff00"],["t2","y","Terminal","#ffff00"],["t3","b","Terminal","#0000ff"],["t4","m","Terminal","#ff00ff"],["t5","c","Terminal","#00ffff"]]
            property var enviado: null
            property string retoque: ""
            onAplicar: (p) => enviado = p
            onRetocar: (c) => retoque = c
        }
        Bienvenida { id: bien; y: 0; width: 980; height: 700; visible: false }
        Inspector { id: insp; visible: false; ventana: ({ width: 1000, height: 700, margenIzq: 0, margenDer: 0, margenArriba: 0, margenAbajo: 0, modelData: { name: "X" } }) }
    }
    // stands in for a placed widget's delegate: like Widgets.qml, "vivo" includes the unsaved draft
    QtObject { id: falso; property int idx: 0; property var modelData: ({ i: idx }); property real x: 0; property real width: 100; property real height: 100
        property bool enBorde: false
        property var vivo: S.Widgets_.borrador && S.Widgets_.borrador.i === idx ? S.Widgets_.borrador.datos : S.Widgets_.lista[idx] }
    TestCase {
        id: t; name: "raton"; when: false
        function hijo(raiz, prueba) {   // first descendant matching
            for (const c of raiz.children) { if (prueba(c)) return c; const r = hijo(c, prueba); if (r) return r }
            return null
        }
        function texto(txt) { return hijo(ed, c => c.texto === txt || c.text === txt) }
        function comprobar(nombre, ok, msg) { console.log((ok ? "OK " : "FALLO ") + nombre + (ok ? "" : ": " + msg)) }
        function correr() {
            // 1. initial handles: a1 #7aa2f7 → hue ~0.62
            comprobar("selector-inicial", Math.abs(ed.hue - 0.62) < 0.03 && ed.sat > 0.4, "hue " + ed.hue + " sat " + ed.sat)
            // 2. click a chip: "Texto" selects texto
            const chip = hijo(ed, c => c.modelData !== undefined && c.modelData[0] === "texto" && c.es !== undefined)
            mouseClick(chip); comprobar("elegir-color", ed.sel === "texto", ed.sel)
            mouseClick(hijo(ed, c => c.modelData !== undefined && c.modelData[0] === "a1" && c.es !== undefined))
            // 3. drag in the square: top-right = vivid, bright
            const cuadro = hijo(ed, c => c.objectName === "cuadro")
            mousePress(cuadro, cuadro.width - 2, 2); mouseMove(cuadro, cuadro.width - 3, 3); mouseRelease(cuadro, cuadro.width - 3, 3)
            comprobar("cuadro", ed.sat > 0.95 && ed.val > 0.95, "sat " + ed.sat + " val " + ed.val)
            // 4. hue bar: middle = cyan (0.5)
            const barra = hijo(ed, c => c.objectName === "barraTono")
            mousePress(barra, 10, barra.height / 2); mouseRelease(barra, 10, barra.height / 2)
            comprobar("barra-tono", Math.abs(ed.hue - 0.5) < 0.02, "hue " + ed.hue)
            const c = Qt.color(ed.v.a1); comprobar("color-resultante", c.g > 0.9 && c.b > 0.9 && c.r < 0.1, ed.v.a1)
            // 5. sent to the desktop once after letting go (debounced)
            wait(400); comprobar("enviado", ed.enviado && ed.enviado.indexOf(ed.v.a1) > 0, JSON.stringify(ed.enviado))
            // 6. a suggested swatch
            const sug = hijo(ed, c => c.modelData === "#ffd166"); mouseClick(sug)
            comprobar("sugerido", ed.v.a1 === "#ffd166", ed.v.a1)
            // 7. simple mode: background drags its darker shade along
            mouseClick(hijo(ed, c => c.modelData !== undefined && c.modelData[0] === "base" && c.es !== undefined))
            mouseClick(hijo(ed, c => c.modelData === "#2e3440"))
            comprobar("tonos-relacionados", ed.v.base === "#2e3440" && ed.v.manto !== "#0a0a0d", ed.v.manto)
            // 8. one-tap buttons
            mouseClick(texto("Sorpréndeme")); comprobar("sorprendeme", ed.retoque === "sorprendeme", ed.retoque)
            mouseClick(texto("Más cálido")); comprobar("calido", ed.retoque === "calido", ed.retoque)
            // 9. contrast warning appears with unreadable text
            mouseClick(hijo(ed, c => c.modelData !== undefined && c.modelData[0] === "texto" && c.es !== undefined))
            mouseClick(hijo(ed, c => c.modelData === "#282a36"))
            comprobar("aviso-contraste", ed.pocoContraste, "sin aviso")
            // 10. all colours
            mouseClick(texto("Todos los colores (18)")); comprobar("todos", ed.lista.length === 18, ed.lista.length)
            // ── Palette change: blended over ~0.35 s, not a jump ──
            Paleta.poner({ primary: "#000000", surface_container: "#000000" }); wait(500)
            Paleta.poner({ primary: "#ffffff", surface_container: "#000000" }); wait(120)
            const medio = Paleta.acento.r
            comprobar("transicion-a-medias", medio > 0.05 && medio < 0.98, medio)
            wait(400); comprobar("transicion-final", Paleta.acento.r > 0.99, Paleta.acento.r)
            // ── Welcome: colours and widget steps ──
            ed.visible = false; bien.visible = true
            S.Centro.d = { paleta: "fondo", paletas: [["fondo", "Del fondo", "fondo", "#e67265", "#291614", "#d4e250", "#291614,#452521,#f3f2f2,#e67265,#e2a850,#d4e250,#cb3221,#716361"],
                                                      ["nord", "Nord", "incluida", "#88c0d0", "#2e3440", "#a3be8c", "#2e3440,#3b4252,#eceff4,#88c0d0,#81a1c1,#a3be8c,#bf616a,#4c566a"]] }
            const sig = hijo(bien, c => c.texto === "Siguiente")
            comprobar("bienvenida-paso-colores", bien.paso === 0 && bien.titulos[0] === "Tus colores", bien.paso)   // (no look step any more)
            let ordenes = []; bien.paletaElegida.connect(id => ordenes.push("paleta poner " + id))
            const tarjeta = hijo(bien, c => c.modelData !== undefined && c.modelData[0] === "nord" && c.visible)
            comprobar("bienvenida-tarjetas", !!tarjeta && tarjeta.width > 0, "sin tarjeta")
            mouseClick(tarjeta); comprobar("bienvenida-poner-paleta", ordenes.indexOf("paleta poner nord") >= 0, JSON.stringify(ordenes))
            mouseClick(sig); comprobar("bienvenida-paso-widgets", bien.paso === 1, bien.paso)
            const pack = hijo(bien, c => c.texto !== undefined && String(c.texto).indexOf("Productivo") === 0 && c.visible)
            mouseClick(pack); comprobar("bienvenida-pack", S.Widgets_.lista.map(w => w.tipo).indexOf("calendario") >= 0, JSON.stringify(S.Widgets_.lista.map(w => w.tipo)))
            for (let k = 0; k < 10; k++) mouseClick(sig)
            comprobar("bienvenida-final", bien.paso === bien.ultimo, bien.paso)
            bien.visible = false
            // ── Widget inspector: own colour, copy and paste style ──
            insp.visible = true
            falso.idx = 0; insp.item = falso
            const rojo = hijo(insp, c => c.modelData !== undefined && c.modelData[0] === "#ef5350")
            mouseClick(rojo); comprobar("widget-color", S.Widgets_.borrador && S.Widgets_.borrador.datos.tinte === "#ef5350", JSON.stringify(S.Widgets_.borrador))
            mouseClick(hijo(insp, c => c.texto === "Copiar estilo"))
            comprobar("widget-copiar", S.Widgets_.estiloCopiado && S.Widgets_.estiloCopiado.tinte === "#ef5350", JSON.stringify(S.Widgets_.estiloCopiado))
            S.Widgets_.fijar()
            falso.idx = 1
            mouseClick(hijo(insp, c => c.texto === "Pegar estilo")); S.Widgets_.fijar()
            comprobar("widget-pegar", S.Widgets_.lista[1].tinte === "#ef5350", JSON.stringify(S.Widgets_.lista[1]))
            mouseClick(hijo(insp, c => c.modelData !== undefined && c.modelData[0] === "" && c.index === 0)); S.Widgets_.fijar()
            comprobar("widget-como-todos", !S.Widgets_.lista[1].tinte, JSON.stringify(S.Widgets_.lista[1]))
            S.Widgets_.deshacerPack()
            comprobar("pack-deshacer", S.Widgets_.lista.map(w => w.tipo).indexOf("calendario") < 0, JSON.stringify(S.Widgets_.lista.map(w => w.tipo)))
            Qt.quit()
        }
    }
    Timer { running: true; interval: 800; onTriggered: t.correr() }
}
