pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../nucleo"
import "Puntuar.js" as P

// Installed apps (DesktopEntries), fuzzy search and usage (most opened first)
Singleton {
    id: raiz
    property var uso: ({})
    readonly property var todas: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    function plano(s) { return P.plano(s) }
    // Scoring and category synonyms: Puntuar.js
    function puntuar(texto, q) { return P.puntuar(texto, q, true) }
    function accionPrimero(nombre, q, app) { return P.accionPrimero(nombre, q, app, app ? uso[app.id] : 0) }
    function buscar(consulta) {
        const q = plano(consulta.trim())
        const r = []
        for (const a of todas) {
            const p = P.puntuarApp(a, q)
            if (p > 0) r.push({ app: a, p: p + Math.min(30, (uso[a.id] || 0) * 2) })
        }
        // with clear matches, drop the "loose letters in order" ones (avoids noise)
        const mejor = r.reduce((m, x) => Math.max(m, x.p), 0)
        return r.filter(x => !q || x.p >= Math.min(55, mejor * 0.5)).sort((x, y) => y.p - x.p).map(x => x.app)
    }
    function abrir(a) {
        uso[a.id] = (uso[a.id] || 0) + 1; uso = Object.assign({}, uso); guardar.restart()
        lanzar(a, a)
    }
    // The shell runs with a few variables of its own (bin/irokai, _escritorio): an app must get the session's, or a game opened
    // from the dock would not find the NVIDIA card. execute() keeps them, and also ignores "Terminal=true" (btop, yazi).
    readonly property var entorno: ({ __EGL_VENDOR_LIBRARY_FILENAMES: Quickshell.env("IROKAI_EGL_SESION") || null, QSG_RENDER_LOOP: Quickshell.env("IROKAI_BUCLE_SESION") || null,
                                      MALLOC_CONF: Quickshell.env("IROKAI_MALLOC_SESION") || null, IROKAI_EGL_SESION: null, IROKAI_BUCLE_SESION: null, IROKAI_MALLOC_SESION: null, IROKAI_SIN_COPIA: null, QS_DISABLE_CRASH_HANDLER: null })
    function lanzar(orden, app) {   // orden: the app itself or one of its actions
        const c = Array.from(orden.command || [])
        if (!c.length) return
        Quickshell.execDetached({ command: app && app.runInTerminal ? [Irokai.bin, "_terminal", "-e"].concat(c) : c,
                                  workingDirectory: app && app.workingDirectory || Quickshell.env("HOME"), environment: entorno })
    }
    function porId(id) { return DesktopEntries.heuristicLookup(id) }
    function nombre(id) { const a = porId(id); return a ? a.name : P.nombreDeClase(id) }

    Timer { id: guardar; interval: 1000; onTriggered: archivo.setText(JSON.stringify(raiz.uso)) }
    Connections { target: Ajustes; function onASalvo() { if (guardar.running) { guardar.stop(); archivo.blockWrites = true; archivo.setText(JSON.stringify(raiz.uso)); archivo.blockWrites = false } } }
    FileView { id: archivo; path: Quickshell.env("HOME") + "/.cache/irokai/apps-uso.json"; atomicWrites: true; printErrors: false
        onLoaded: { try { raiz.uso = JSON.parse(text()) } catch (e) {} } }
}
