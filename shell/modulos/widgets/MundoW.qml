import QtQuick
import Quickshell.Io
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Relojes del mundo: varias ciudades con su hora, si es de día o de noche y cuántas horas de diferencia contigo.
// Ciudades: «Tokio, Nueva York, Londres» (las conocidas, con su horario de verano real), «Mi oficina America/Chicago»
// (cualquier zona del sistema) o, como antes, con la diferencia fija con UTC: «Base 5.5».
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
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
    // cada ciudad: { n: nombre, zona: "Area/Ciudad" } (hora real, con verano) o { n, z: horas fijas con UTC }
    readonly property var pedidas: String(Cat.opcion(datos, "ciudades") || "").split(",").map(x => x.trim()).filter(x => x).map(x => {
        const fija = x.match(/^(.*?)\s*([+-]?\d+(?:[.,]\d+)?)$/)
        if (fija) { const z = parseFloat(fija[2].replace(",", ".")); return !isNaN(z) && z >= -12 && z <= 14 ? { n: fija[1].trim() || "UTC", z: z } : null }
        const zona = x.match(/^(.*?)\s*\b([A-Z][A-Za-z_]+\/[A-Za-z_\/+-]+)$/)
        if (zona) return { n: zona[1].trim() || zona[2].split("/").pop().replace(/_/g, " "), zona: zona[2] }
        const c = conocidas[plano(x)]
        return c ? { n: x, zona: c } : null
    }).filter(x => x).slice(0, 6)
    // diferencia de cada zona con UTC ahora mismo (con su horario de verano), del sistema: «TZ=zona date +%z»
    property var desfases: ({})
    readonly property var zonas: pedidas.filter(x => x.zona).map(x => x.zona)
    onZonasChanged: if (zonas.length) mirar.running = true
    Process {
        id: mirar
        command: ["sh", "-c", 'for z; do [ -e "/usr/share/zoneinfo/$z" ] && printf "%s %s\\n" "$z" "$(TZ="$z" date +%z)"; done', "sh"].concat(raiz.zonas)
        stdout: StdioCollector { onStreamFinished: {
            const d = {}
            for (const l of text.split("\n")) { const m = l.match(/^(\S+) ([+-])(\d\d)(\d\d)$/); if (m) d[m[1]] = (m[2] === "-" ? -1 : 1) * (+m[3] + +m[4] / 60) }
            raiz.desfases = d } }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: raiz.zonas.length > 0; onTriggered: mirar.running = true }   // (cambio de hora)
    readonly property var ciudades: pedidas.map(x => x.zona ? (desfases[x.zona] !== undefined ? { n: x.n, z: desfases[x.zona] } : null) : x).filter(x => x)
    readonly property real local: -Reloj.fecha.getTimezoneOffset() / 60
    function hora(z) { return new Date(Reloj.fecha.getTime() + (z - local) * 3600000) }
    implicitWidth: 260; implicitHeight: 40 + Math.max(1, ciudades.length) * 42
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Texto { x: 16; y: 12; text: "Relojes del mundo"; font.pixelSize: 10; color: raiz.ac }
    Column {
        x: 16; y: 32; width: parent.width - 32; spacing: 2
        Repeater {
            model: raiz.ciudades
            Item {
                id: c
                required property var modelData
                readonly property date d: raiz.hora(modelData.z)
                readonly property bool dia: d.getHours() >= 7 && d.getHours() < 20
                readonly property real dif: modelData.z - raiz.local
                width: parent.width; height: 40
                Icono { anchors.verticalCenter: parent.verticalCenter; text: c.dia ? "󰖙" : "󰖔"; tam: 18; color: c.dia ? raiz.ac : Paleta.suave }
                Column {
                    x: 30; anchors.verticalCenter: parent.verticalCenter
                    Texto { text: c.modelData.n; font.weight: Font.DemiBold }
                    Texto { text: c.dif === 0 ? "Tu hora" : (c.dif > 0 ? "+" : "") + c.dif + " h" + (c.d.getDate() !== Reloj.fecha.getDate() ? (c.dif > 0 ? " · mañana" : " · ayer") : "")
                        font.pixelSize: 11; color: Paleta.suave }
                }
                Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(c.d, Ajustes.a.reloj24 ? "HH:mm" : "h:mm AP"); font.pixelSize: 24; font.weight: Estilo.pesoTitulos; font.family: Estilo.fuenteTitulo }
            }
        }
        Texto { visible: raiz.ciudades.length === 0; text: "Escribe ciudades en sus opciones: «Tokio, Nueva York, Londres»"; color: Paleta.suave; font.pixelSize: 11; width: parent.width; wrapMode: Text.Wrap }
    }
}
