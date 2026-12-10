// Prueba de shell/modulos/fondo/Fundido.qml (la usa test_fondo_fundido.py con dev/render.sh). DIR: carpeta con f1/f2/f3.png
FondoM.Fundido { id: p; width: 640; height: 360
    property int malas: 0
    property int muestras: 0
    readonly property string d: "DIR"
    ruta: d + "/f1.png"
    // tras el primer fondo, la capa de arriba siempre se ve entera y cargada (nunca negro ni a medias)
    Timer { interval: 8; running: true; repeat: true; onTriggered: { if (!p.arriba) return; p.muestras++; if (p.arriba.opacity < 0.99 || p.arriba.status !== Image.Ready) p.malas++ } }
    Timer { interval: 1500; running: true; onTriggered: p.ruta = p.d + "/f2.png" }
    Timer { interval: 1530; running: true; onTriggered: p.ruta = p.d + "/f3.png" }
    Timer { interval: 1560; running: true; onTriggered: p.ruta = p.d + "/f1.png" }      // vuelve a la que se ve
    Timer { interval: 1590; running: true; onTriggered: p.ruta = p.d + "/f3.png" }
    Timer { interval: 1900; running: true; onTriggered: p.ruta = p.d + "/f2.png" }      // a mitad del fundido
    Timer { interval: 3200; running: true; onTriggered: console.log("DEPURA uno", String(p.arriba.source).split("/").pop()) }
    Timer { interval: 3300; running: true; onTriggered: p.ruta = p.d + "/no-existe.png" }  // imagen rota: se queda la de antes
    // Super+N several times quickly: the one coming in becomes the base (before, the first one came back and the animation went from it)
    Timer { interval: 4700; running: true; onTriggered: p.ruta = p.d + "/f3.png" }
    Timer { interval: 4850; running: true; onTriggered: p.ruta = p.d + "/f1.png" }      // f3 still coming in
    Timer { interval: 4950; running: true; onTriggered: console.log("DEPURA base", String(p.arriba.source).split("/").pop()) }
    Timer { interval: 4600; running: true; onTriggered: console.log("DEPURA final", String(p.arriba.source).split("/").pop(), "malas", p.malas, "de", p.muestras) }
}
