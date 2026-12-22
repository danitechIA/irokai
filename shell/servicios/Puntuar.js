.pragma library
// App search for the launcher (used by servicios/Apps.qml; tested by dev/ci/pruebas/test_apps_buscar.py).

function plano(s) { return (s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "") }

// starts with > a word starts with > contains > letters in order and together (vsc → VS Code).
// "fuzzy" (letters in order) only on short texts like the name, with the letters close together: in long keyword
// lists almost any query fit in order ("musica" matched Konsole; "correo", the print settings)
function puntuar(texto, q, difuso) {
    const t = plano(texto)
    if (!q) return 1
    if (!t) return 0
    if (t.startsWith(q)) return 100
    if (t.split(/[\s\-_.,;]+/).some(p => p.startsWith(q))) return 80
    if (t.indexOf(q) >= 0) return 60
    if (!difuso || q.length < 2) return 0
    // word initials: "vsc" → Visual Studio Code, "gp" → Gestor de particiones
    const ini0 = t.split(/[\s\-_.,;]+/).filter(x => x && !/^(de|del|la|el|y|of|the|and)$/.test(x)).map(x => x[0]).join("")
    if (ini0.startsWith(q)) return 70
    let i = 0, ini = -1, fin = -1
    for (let k = 0; k < t.length && i < q.length; k++) if (t[k] === q[i]) { if (i === 0) ini = k; i++; fin = k }
    if (i < q.length || fin - ini + 1 > q.length * 3) return 0
    return ini === 0 ? 40 : 30          // from the first letter counts more ("ff" → Firefox before Meld's "diff")
}

// what people type in Spanish → standard categories (apps ship them in English)
const CATEGORIAS = {
    musica: ["Audio", "Music", "Player"], audio: ["Audio"], sonido: ["Audio"], video: ["Video", "AudioVideo", "Player"], peliculas: ["Video"],
    fotos: ["Photography", "Graphics", "Viewer"], imagenes: ["Graphics", "Viewer"], dibujo: ["Graphics", "2DGraphics"], diseno: ["Graphics"],
    correo: ["Email"], email: ["Email"], juegos: ["Game"], juego: ["Game"], oficina: ["Office"], documentos: ["Office", "WordProcessor"],
    programar: ["Development", "IDE"], programacion: ["Development"], codigo: ["Development", "IDE", "TextEditor"],
    internet: ["Network", "WebBrowser"], chat: ["Chat", "InstantMessaging"], mensajes: ["Chat", "InstantMessaging"],
    pdf: ["Office", "Viewer"], visor: ["Viewer"], lector: ["Viewer", "Office"], navegador: ["WebBrowser"],
    sistema: ["System"], ajustes: ["Settings"], configuracion: ["Settings"], ciencia: ["Science"], educacion: ["Education"]
}

// a: {name, genericName, comment, keywords[], categories[], id}
function puntuarApp(a, q) {
    if (!q) return 1
    let p = Math.max(puntuar(a.name, q, true), puntuar(a.genericName, q, true) * 0.8, puntuar((a.keywords || []).join(" "), q, false) * 0.6,
                     puntuar(a.id, q, true) * 0.5, puntuar(a.comment, q, false) * 0.45)
    const cats = CATEGORIAS[q.replace(/s$/, "") + "s"] || CATEGORIAS[q] || []
    // the more categories match, the more it is of that kind ("música": Spotify before the volume control)
    const n = cats.length ? (a.categories || []).filter(c => cats.indexOf(c) >= 0).length : 0
    if (n) p = Math.max(p, Math.min(62, 44 + 6 * n))
    return p
}

// Does an Irokai action go above the apps? "captura" opened Spectacle (which only works in KDE) because it says so in its
// description, and "Captura de zona" was seventh. Not if an app is called that, if you use that app, or if it's a kind ("música")
function accionPrimero(accion, q, app, uso) {
    if (q.length < 3 || !plano(accion).startsWith(q)) return false
    if (!app) return true
    return puntuar(app.name, q, false) < 80 && (uso || 0) < 3 && !CATEGORIAS[q] && !CATEGORIAS[q.replace(/s$/, "") + "s"]
}

// An app that isn't installed any more, or a window without a launcher: "org.kde.dolphin" → "Dolphin", "com.spotify.Client" → "Spotify"
function nombreDeClase(c) {
    const s = String(c || "").replace(/\.desktop$/i, ""), p = /^[\w-]+(\.[\w-]+){2,}$/.test(s) ? s.split(".") : [s]
    while (p.length > 1 && /^(client|app|desktop|main|application)$/i.test(p[p.length - 1])) p.pop()
    const n = p[p.length - 1].replace(/[_-]+/g, " ").trim()
    return n ? n[0].toUpperCase() + n.slice(1) : s
}
