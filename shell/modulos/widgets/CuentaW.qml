import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Countdown to a date (days, hours and minutes)
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 260; implicitHeight: Math.max(120, col.implicitHeight + 24)
    // the date; null if invalid (including impossible ones like 2026-02-31, which Date silently rolled into March)
    // no date: next 1 January (a fixed "2027-01-01" would have counted "N days ago" from 2027 onwards)
    readonly property var meta: {
        const t = String(Cat.opcion(datos, "fecha") || "").trim()
        if (!t) return new Date(Reloj.fecha.getFullYear() + 1, 0, 1)
        const m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/)
        if (!m) return null
        const d = new Date(+m[1], +m[2] - 1, +m[3])
        return d.getMonth() === +m[2] - 1 && d.getDate() === +m[3] ? d : null
    }
    // "hasta" (countdown) or "desde" (days elapsed: anniversaries, streaks…)
    readonly property bool desde: Cat.opcion(datos, "modo") === "desde"
    // calendar days from today to the date (negative: already passed); otherwise a past date said "¡Hoy!" forever
    readonly property int dias: {
        if (!meta) return 0
        const f = Reloj.fecha, hoy = new Date(f.getFullYear(), f.getMonth(), f.getDate())
        return Math.round((meta.getTime() - hoy.getTime()) / 86400000)
    }
    // countdown: the real time left until 0:00 that day (so it matches the hours below: "29 días · 13 h 57 min")
    readonly property real ms: meta ? meta.getTime() - Reloj.fecha.getTime() : 0
    readonly property int n: desde ? -dias : dias > 0 ? Math.floor(ms / 86400000) : dias
    function plural(x) { return x + (x === 1 ? Idioma.t(" día") : Idioma.t(" días")) }
    readonly property string grande: !meta ? Idioma.t("Fecha no válida") : !desde && dias > 0 && n === 0 ? Idioma.t("Mañana")
        : n > 0 ? plural(n) : n === 0 ? (desde ? Idioma.t("Hoy") : Idioma.t("¡Hoy!")) : desde ? Idioma.t("Aún no") : Idioma.t("Ya pasó")
    readonly property string pequeno: {
        if (!meta) return Idioma.t("Escríbela así: 2027-01-01")
        if (!desde && dias > 0) return (n === 0 ? Idioma.t("en ") : "") + Idioma.duracion(Math.floor(ms / 60000) % 1440)
        if (!desde && dias < 0) return Idioma.t("hace " + plural(-dias))
        if (desde && dias > 0) return Idioma.t("faltan " + plural(dias))
        return ""
    }
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        id: col; anchors.centerIn: parent; spacing: 2; width: parent.width - 24
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: Cat.opcion(raiz.datos, "titulo"); color: raiz.ac; font.weight: Font.DemiBold }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Font.Bold
            font.pixelSize: raiz.meta ? 40 : 22; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
            text: raiz.grande }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: text !== ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
            text: raiz.pequeno }
    }
}
