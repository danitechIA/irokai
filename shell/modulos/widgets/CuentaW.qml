import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat

// Cuenta atrás hasta una fecha (días, horas y minutos)
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    implicitWidth: 260; implicitHeight: 120
    // la fecha; null si no es válida (también las imposibles como 2026-02-31, que Date pasaba a marzo sin decir nada)
    // sin fecha: el próximo 1 de enero (antes venía «2027-01-01» fijo: desde 2027 decía «hace N días» del «Año nuevo»)
    readonly property var meta: {
        const t = String(Cat.opcion(datos, "fecha") || "").trim()
        if (!t) return new Date(Reloj.fecha.getFullYear() + 1, 0, 1)
        const m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/)
        if (!m) return null
        const d = new Date(+m[1], +m[2] - 1, +m[3])
        return d.getMonth() === +m[2] - 1 && d.getDate() === +m[3] ? d : null
    }
    // «hasta» (cuenta atrás) o «desde» (días que han pasado: aniversarios, rachas…)
    readonly property bool desde: Cat.opcion(datos, "modo") === "desde"
    // días de calendario de hoy a la fecha (negativo: ya pasó). Antes una fecha pasada decía «¡Hoy!» para siempre
    readonly property int dias: {
        if (!meta) return 0
        const f = Reloj.fecha, hoy = new Date(f.getFullYear(), f.getMonth(), f.getDate())
        return Math.round((meta.getTime() - hoy.getTime()) / 86400000)
    }
    // cuenta atrás: lo que falta de verdad hasta las 0:00 de ese día (así cuadra con las horas de debajo: «29 días · 13 h 57 min»)
    readonly property real ms: meta ? meta.getTime() - Reloj.fecha.getTime() : 0
    readonly property int n: desde ? -dias : dias > 0 ? Math.floor(ms / 86400000) : dias
    function plural(x) { return x + (x === 1 ? " día" : " días") }
    readonly property string grande: !meta ? "Fecha no válida" : !desde && dias > 0 && n === 0 ? "Mañana"
        : n > 0 ? plural(n) : n === 0 ? (desde ? "Hoy" : "¡Hoy!") : desde ? "Aún no" : "Ya pasó"
    readonly property string pequeno: {
        if (!meta) return "Escríbela así: 2027-01-01"
        if (!desde && dias > 0) return (n === 0 ? "en " : "") + Math.floor(ms / 3600000) % 24 + " h " + Math.floor(ms / 60000) % 60 + " min"
        if (!desde && dias < 0) return "hace " + plural(-dias)
        if (desde && dias > 0) return "faltan " + plural(dias)
        return ""
    }
    Tarjeta { anchors.fill: parent; visible: raiz.datos.fondo !== false; sombra: false }
    Column {
        anchors.centerIn: parent; spacing: 2; width: parent.width - 24
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: Cat.opcion(raiz.datos, "titulo"); color: raiz.ac; font.weight: Font.DemiBold }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Font.Bold
            font.pixelSize: raiz.meta ? 40 : 22; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
            text: raiz.grande }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: text !== ""; color: Paleta.suave; font.pixelSize: Estilo.textoPeq
            text: raiz.pequeno }
    }
}
