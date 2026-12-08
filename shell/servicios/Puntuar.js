.pragma library
// Búsqueda de apps del lanzador (la usa servicios/Apps.qml; prueba dev/ci/pruebas/test_apps_buscar.py).

function plano(s) { return (s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "") }

// empieza por > una palabra empieza por > contiene > letras en orden y juntas (vsc → VS Code).
// «difuso» (letras en orden) solo en textos cortos como el nombre, y con las letras cerca: en las palabras clave largas
// casi cualquier búsqueda cabía en orden («musica» sacaba Konsole; «correo», la configuración de impresión)
function puntuar(texto, q, difuso) {
    const t = plano(texto)
    if (!q) return 1
    if (!t) return 0
    if (t.startsWith(q)) return 100
    if (t.split(/[\s\-_.,;]+/).some(p => p.startsWith(q))) return 80
    if (t.indexOf(q) >= 0) return 60
    if (!difuso || q.length < 2) return 0
    // iniciales de las palabras: «vsc» → Visual Studio Code, «gp» → Gestor de particiones
    const ini0 = t.split(/[\s\-_.,;]+/).filter(x => x && !/^(de|del|la|el|y|of|the|and)$/.test(x)).map(x => x[0]).join("")
    if (ini0.startsWith(q)) return 70
    let i = 0, ini = -1, fin = -1
    for (let k = 0; k < t.length && i < q.length; k++) if (t[k] === q[i]) { if (i === 0) ini = k; i++; fin = k }
    if (i < q.length || fin - ini + 1 > q.length * 3) return 0
    return ini === 0 ? 40 : 30          // desde la primera letra cuenta más («ff» → Firefox antes que «diff» de Meld)
}

// lo que la gente escribe en español → categorías del estándar (las apps las traen en inglés)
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
    // cuantas más categorías coinciden, más de ese tipo es («música»: Spotify antes que el control de volumen)
    const n = cats.length ? (a.categories || []).filter(c => cats.indexOf(c) >= 0).length : 0
    if (n) p = Math.max(p, Math.min(62, 44 + 6 * n))
    return p
}
