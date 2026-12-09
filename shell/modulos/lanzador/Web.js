.pragma library
// Web search from the launcher with the chosen search engine (Centre → Settings → Launcher)
const MOTORES = { duckduckgo: ["DuckDuckGo", "https://duckduckgo.com/?q="], google: ["Google", "https://www.google.com/search?q="],
                  bing: ["Bing", "https://www.bing.com/search?q="], brave: ["Brave", "https://search.brave.com/search?q="],
                  startpage: ["Startpage", "https://www.startpage.com/do/search?q="], ecosia: ["Ecosia", "https://www.ecosia.org/search?q="] }
function motor(clave) { return MOTORES[clave] || MOTORES.duckduckgo }
function nombre(clave) { return motor(clave)[0] }
function url(clave, texto) { return motor(clave)[1] + encodeURIComponent(texto) }
