pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The time in other cities, with each one's real daylight saving. One lookup for everyone who shows them (world clocks, the
// clock's second city): "pedir" adds zones, "desfases" has their UTC offset once the system has answered.
Singleton {
    id: raiz
    readonly property var conocidas: ({ "tokio": "Asia/Tokyo", "tokyo": "Asia/Tokyo", "osaka": "Asia/Tokyo", "seul": "Asia/Seoul",
        "pekin": "Asia/Shanghai", "shanghai": "Asia/Shanghai", "hong kong": "Asia/Hong_Kong", "singapur": "Asia/Singapore",
        "delhi": "Asia/Kolkata", "bombay": "Asia/Kolkata", "dubai": "Asia/Dubai", "moscu": "Europe/Moscow", "estambul": "Europe/Istanbul",
        "londres": "Europe/London", "lisboa": "Europe/Lisbon", "madrid": "Europe/Madrid", "barcelona": "Europe/Madrid", "paris": "Europe/Paris",
        "berlin": "Europe/Berlin", "roma": "Europe/Rome", "amsterdam": "Europe/Amsterdam", "canarias": "Atlantic/Canary",
        "nueva york": "America/New_York", "new york": "America/New_York", "miami": "America/New_York", "toronto": "America/Toronto",
        "chicago": "America/Chicago", "mexico": "America/Mexico_City", "ciudad de mexico": "America/Mexico_City", "denver": "America/Denver",
        "los angeles": "America/Los_Angeles", "san francisco": "America/Los_Angeles", "seattle": "America/Los_Angeles",
        "bogota": "America/Bogota", "lima": "America/Lima", "caracas": "America/Caracas", "santiago": "America/Santiago",
        "buenos aires": "America/Argentina/Buenos_Aires", "sao paulo": "America/Sao_Paulo", "sidney": "Australia/Sydney",
        "sydney": "Australia/Sydney", "melbourne": "Australia/Melbourne", "auckland": "Pacific/Auckland", "utc": "UTC" })
    function plano(x) { return x.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim() }
    // "Tokio" | "Mi oficina America/Chicago" | "Base 5.5" → { n: name, zona: "Area/City" } or { n, z: fixed hours from UTC }; null if it makes no sense
    function leer(x) {
        const fija = x.match(/^(.*?)\s*([+-]?\d+(?:[.,]\d+)?)$/)
        if (fija) { const z = parseFloat(fija[2].replace(",", ".")); return !isNaN(z) && z >= -12 && z <= 14 ? { n: fija[1].trim() || "UTC", z: z } : null }
        const zona = x.match(/^(.*?)\s*\b([A-Z][A-Za-z_]+\/[A-Za-z_\/+-]+)$/)
        if (zona) return { n: zona[1].trim() || zona[2].split("/").pop().replace(/_/g, " "), zona: zona[2] }
        return { n: x, zona: conocidas[plano(x)] || "?" + plano(x).replace(/ /g, "_") }      // "?": looked up by name among the system's zones
    }
    // each zone's current UTC offset, from the system: "TZ=zone date +%z"
    property var desfases: ({})
    property var miradas: []           // the zones already looked up
    property var zonas: []
    function pedir(l) { const n = l.filter((z, i) => z && l.indexOf(z) === i && zonas.indexOf(z) < 0); 
        // (the ones that turned out not to exist are dropped: writing a name letter by letter left one per letter)
        if (n.length) { zonas = zonas.filter(z => !miradas.includes(z) || desfases[z] !== undefined).concat(n); mirarZonas() } }
    function mirarZonas() { if (!zonas.length || mirar.running) return; mirar.pedido = zonas.join(); mirar.command = mirar.guion.concat(zonas); mirar.running = true }
    Process {
        id: mirar
        property string pedido
        readonly property var guion: ["sh", "-c", 'cd /usr/share/zoneinfo || exit; for z; do f=$z
            case $z in "?"*) f=$(find . \\( -name posix -o -name right \\) -prune -o -type f -iname "${z#?}" -print | head -1); f=${f#./};; esac
            [ -n "$f" ] && [ -e "$f" ] && printf "%s %s\\n" "$z" "$(TZ="$f" date +%z)"; done', "sh"]
        stdout: StdioCollector { onStreamFinished: {
            const d = {}
            for (const l of text.split("\n")) { const m = l.match(/^(\S+) ([+-])(\d\d)(\d\d)$/); if (m) d[m[1]] = (m[2] === "-" ? -1 : 1) * (+m[3] + +m[4] / 60) }
            raiz.desfases = d; raiz.miradas = raiz.miradas.concat(mirar.command.slice(4)).filter((z, i, l) => l.indexOf(z) === i) } }
        // cities changed while it was looking: that request was lost and the new ones never showed up
        onExited: if (raiz.zonas.join() !== mirar.pedido) Qt.callLater(raiz.mirarZonas)
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: raiz.zonas.length > 0; onTriggered: raiz.mirarZonas() }   // (clock change)
    readonly property real local: -Reloj.fecha.getTimezoneOffset() / 60
    function hora(z) { return new Date(Reloj.fecha.getTime() + (z - local) * 3600000) }
}
