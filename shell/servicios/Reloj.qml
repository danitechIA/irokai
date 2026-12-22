pragma Singleton
import QtQuick
import Quickshell
import "../nucleo"
import "../nucleo/Esquema.js" as Esq

// Desktop-wide clock. It only ticks every second if someone asks for it (bar with seconds, or a widget): fewer wakeups.
Singleton {
    readonly property date fecha: reloj.date
    property int pideSegundos: 0
    // Time and date for ALL bars in one place: they honour "Time format", "Seconds on the clock" and "Date"
    // (bar shapes with their own design used to hard-code "HH:mm")
    function hora(): string {
        const s = Ajustes.a.barraSegundos
        return Qt.formatDateTime(fecha, Ajustes.a.reloj24 ? (s ? "HH:mm:ss" : "HH:mm") : (s ? "h:mm:ss ap" : "h:mm ap"))
    }
    // any other moment ("Hasta 18:30"), with the same 12/24 h choice and no seconds
    function horaDe(d): string { return Qt.formatDateTime(d, Ajustes.a.reloj24 ? "HH:mm" : "h:mm ap") }
    // Big clocks without "am/pm". (Qt only gives 12 h if the format has "ap": without it, it showed 15:04 with the 12 h clock on)
    function horas(): string { return horasDe(fecha) }
    function horasDe(d): string { const h = d.getHours(); return Ajustes.a.reloj24 ? String(h).padStart(2, "0") : String(h % 12 || 12) }
    function corta(d, seg): string { return horasDe(d) + Qt.formatDateTime(d, seg ? ":mm:ss" : ":mm") }
    // "18:30" (sunset, forecast hours…) in the chosen format
    function deTexto(t): string { const x = /^(\d{1,2}):(\d{2})/.exec(t || ""); return x ? horaDe(new Date(2000, 0, 1, +x[1], +x[2])) : "" }
    function minutos(): string { return Qt.formatDateTime(fecha, "mm") }
    // "propio": that bar shape's own format, used while the date is left at its default; "Sin fecha" → ""
    // While something is being timed (EnCurso: recording, timer, focus round) its count takes the date's place
    readonly property bool conFecha: Ajustes.a.barraFecha !== "" || EnCurso.tipo !== ""
    function fechaBarra(propio: string): string {
        if (EnCurso.tipo) return EnCurso.texto
        const f = Ajustes.a.barraFecha
        if (f === "") return ""
        const fmt = f === Esq.entrada("barraFecha").def ? propio : f
        if (!fmt) return ""       // (shapes with no date of their own: only shown if you pick a format)
        const t = Idioma.fecha(fecha, fmt).replace(/\./g, "")
        return t.charAt(0).toUpperCase() + t.slice(1)
    }
    SystemClock { id: reloj; precision: Ajustes.a.barraSegundos || pideSegundos > 0 ? SystemClock.Seconds : SystemClock.Minutes }
}
