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
    function horas(): string { return Qt.formatDateTime(fecha, Ajustes.a.reloj24 ? "HH" : "h") }
    function minutos(): string { return Qt.formatDateTime(fecha, "mm") }
    // "propio": that bar shape's own format, used while the date is left at its default; "Sin fecha" → ""
    function fechaBarra(propio: string, mayus: bool): string {
        const f = Ajustes.a.barraFecha
        if (f === "") return ""
        const fmt = f === Esq.entrada("barraFecha").def ? propio : f
        if (!fmt) return ""       // (shapes with no date of their own: only shown if you pick a format)
        const t = Qt.locale("es_ES").toString(fecha, fmt).replace(/\./g, "")
        return mayus === false ? t : t.charAt(0).toUpperCase() + t.slice(1)
    }
    SystemClock { id: reloj; precision: Ajustes.a.barraSegundos || pideSegundos > 0 ? SystemClock.Seconds : SystemClock.Minutes }
}
