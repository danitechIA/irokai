pragma Singleton
import QtQuick
import Quickshell
import "../nucleo"
import "../nucleo/Esquema.js" as Esq

// La hora de todo el escritorio. Solo va al segundo si alguien lo pide (la barra con segundos o un widget): ahorra despertares.
Singleton {
    readonly property date fecha: reloj.date
    property int pideSegundos: 0
    // La hora y la fecha de TODAS las barras, en un sitio: respetan «Formato de la hora», «Segundos en el reloj» y «Fecha»
    // (antes solo la barra de piezas; las formas con diseño propio llevaban «HH:mm» fijo)
    function hora(): string {
        const s = Ajustes.a.barraSegundos
        return Qt.formatDateTime(fecha, Ajustes.a.reloj24 ? (s ? "HH:mm:ss" : "HH:mm") : (s ? "h:mm:ss ap" : "h:mm ap"))
    }
    function horas(): string { return Qt.formatDateTime(fecha, Ajustes.a.reloj24 ? "HH" : "h") }
    function minutos(): string { return Qt.formatDateTime(fecha, "mm") }
    // «propio»: el formato de esa forma de barra, que se usa mientras la fecha esté como de fábrica; «Sin fecha» → ""
    function fechaBarra(propio: string, mayus: bool): string {
        const f = Ajustes.a.barraFecha
        if (f === "") return ""
        const fmt = f === Esq.entrada("barraFecha").def ? propio : f
        if (!fmt) return ""       // (formas sin fecha propia: solo sale si eliges un formato)
        const t = Qt.locale("es_ES").toString(fecha, fmt).replace(/\./g, "")
        return mayus === false ? t : t.charAt(0).toUpperCase() + t.slice(1)
    }
    SystemClock { id: reloj; precision: Ajustes.a.barraSegundos || pideSegundos > 0 ? SystemClock.Seconds : SystemClock.Minutes }
}
