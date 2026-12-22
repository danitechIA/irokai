pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Interface language. The code and the data tables are written in Spanish; share/idiomas/<code>.json maps each Spanish
// text to its translation. t("Fondos") → "Wallpapers"; a text that isn't in the dictionary comes back unchanged, so a
// missing translation never leaves a blank. Entries with {} are for composed texts: "Pantalla {}" → "Display {}".
// Only for text that is about to be drawn: ids, setting values and search keys stay in Spanish.
Singleton {
    id: raiz
    readonly property string delSistema: Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || ""
    // «auto»: Spanish in Spain's and Latin America's locales (and with no locale at all), English everywhere else
    readonly property string codigo: Ajustes.a.idioma !== "auto" ? Ajustes.a.idioma : /^(es|ca|gl|eu|ast|C|POSIX|$)([_.@-]|$)/.test(delSistema) ? "es" : "en"
    readonly property bool ingles: codigo === "en"
    readonly property var locale: Qt.locale(ingles ? "en_GB" : "es_ES")
    readonly property var mapa: { if (!ingles) return null; try { return JSON.parse(archivo.text()) } catch (e) { return null } }
    readonly property var huecos: {
        const r = []
        for (const k in mapa || {}) if (k.indexOf("{}") >= 0)
            r.push([new RegExp("^" + k.split("{}").map(x => x.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("([\\s\\S]*?)") + "$"), mapa[k].split("{}"), k])
        return r.sort((a, b) => b[2].length - a[2].length)   // the longest, most specific one first
    }
    function t(s) {
        if (!mapa || typeof s !== "string" || s === "") return s
        const d = mapa[s]; if (d !== undefined) return d
        for (const h of huecos) { const m = h[0].exec(s); if (m) return h[1].map((x, i) => x + (i + 1 < h[1].length ? t(m[i + 1] || "") : "")).join("") }
        return s
    }
    // what Hace.js says ("12 min", "ayer 18:40", "4 dic") in this language
    function hace(s) {
        if (!ingles) return s
        const m = /^(\d+) ([a-z]{3})$/.exec(s), i = m ? ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"].indexOf(m[2]) : -1
        return i >= 0 ? m[1] + " " + locale.standaloneMonthName(i, Locale.ShortFormat) : /^\d+ (min|h)$/.test(s) ? s + " ago" : t(s)
    }
    // a number with its decimals the way each language writes them: 2,3 / 2.3
    function decimal(n, cifras) { const s = Number(n).toFixed(cifras === undefined ? 1 : cifras); return ingles ? s : s.replace(".", ",") }
    // a length of time from its minutes: "4 h", "4 h 5 min", "25 min" (each panel wrote its own: "4 h 0 min")
    function duracion(min) { const t = Math.max(0, Math.round(min)), h = Math.floor(t / 60), m = t % 60; return h && !m ? h + " h" : (h ? h + " h " : "") + m + " min" }
    // the same for a value already written in Spanish ("1,5 s", "1,1×")
    function cifra(s) { return ingles ? String(s).replace(/(\d),(\d)/g, "$1.$2") : s }
    // "Fijado · hace 5 min · 3 líneas": each part on its own (only for text Irokai composes, never for yours)
    function partes(s) { return ingles ? s.split(" · ").map(hace).join(" · ") : s }
    function fecha(d, formato) { return locale.toString(d, ingles ? formato.replace(/ 'de'/g, "") : formato) }
    // (read before the first text is drawn, so the desktop never flashes in Spanish)
    FileView { id: archivo; path: raiz.ingles ? (Quickshell.env("IROKAI_HOME") || Quickshell.shellDir.replace(/\/shell\/?$/, "")) + "/share/idiomas/en.json" : ""; blockLoading: true; printErrors: false }
}
