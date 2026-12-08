pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Puntuar.js" as P

// Apps instaladas (DesktopEntries), búsqueda aproximada y uso (las más abiertas, primero)
Singleton {
    id: raiz
    property var uso: ({})
    readonly property var todas: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    function plano(s) { return P.plano(s) }
    // Puntuación y sinónimos de categorías: Puntuar.js
    function puntuar(texto, q) { return P.puntuar(texto, q, true) }
    function buscar(consulta) {
        const q = plano(consulta.trim())
        const r = []
        for (const a of todas) {
            const p = P.puntuarApp(a, q)
            if (p > 0) r.push({ app: a, p: p + Math.min(30, (uso[a.id] || 0) * 2) })
        }
        // si hay coincidencias claras, fuera las de «letras sueltas en orden» (evita ruido)
        const mejor = r.reduce((m, x) => Math.max(m, x.p), 0)
        return r.filter(x => !q || x.p >= Math.min(55, mejor * 0.5)).sort((x, y) => y.p - x.p).map(x => x.app)
    }
    function abrir(a) {
        uso[a.id] = (uso[a.id] || 0) + 1; uso = Object.assign({}, uso); guardar.restart()
        a.execute()
    }
    function porId(id) { return DesktopEntries.heuristicLookup(id) }

    Timer { id: guardar; interval: 1000; onTriggered: archivo.setText(JSON.stringify(raiz.uso)) }
    FileView { id: archivo; path: Quickshell.env("HOME") + "/.cache/irokai/apps-uso.json"; atomicWrites: true; printErrors: false
        onLoaded: { try { raiz.uso = JSON.parse(text()) } catch (e) {} } }
}
