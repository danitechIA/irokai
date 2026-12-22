import QtQuick
import QtQuick.Shapes
import "../../nucleo"
import "../../componentes"
import "../../servicios"
import "Catalogo.js" as Cat
import "../../componentes/Formas.js" as Formas

// Clock with styles: card (like the macOS widget), minimal (just the time), cookie (wavy edge), analogue, vertical (hours over minutes) and flip cards
Item {
    id: raiz
    property var datos: ({})
    readonly property int nTono: Cat.tono(datos)
    readonly property color ac: Estilo.tono(nTono)
    readonly property string v: datos.variante || "tarjeta"
    readonly property bool seg: !!Cat.opcion(datos, "segundos")
    // (only while visible: behind windows it woke the whole desktop up every second)
    readonly property bool aLaVista: raiz.Window.window ? raiz.Window.window.visible : true
    property bool pide: false
    function pedir(si) { if (si !== pide) { Reloj.pideSegundos += si ? 1 : -1; pide = si } }
    onSegChanged: pedir(seg && aLaVista)
    onALaVistaChanged: pedir(seg && aLaVista)
    Component.onCompleted: pedir(seg && aLaVista)
    Component.onDestruction: pedir(false)
    readonly property date f: Reloj.fecha
    readonly property string hm: Reloj.corta(f, seg)
    implicitWidth: v === "laminas" ? laminas.implicitWidth : v === "galleta" ? 220 : v === "analogico" ? 200 : v === "vertical" ? 170 : v === "minimal" ? txtMin.implicitWidth : v === "moderno" ? moderno.implicitWidth + 40 : v === "clasico" ? clasico.implicitWidth + 40 : 260
    implicitHeight: v === "laminas" ? laminas.implicitHeight : v === "galleta" ? 220 : v === "analogico" ? 200 : v === "vertical" ? 230 : v === "minimal" ? txtMin.implicitHeight : v === "moderno" ? moderno.implicitHeight + 40 : v === "clasico" ? clasico.implicitHeight + 36 : (ciudadExtra ? 150 : 130)
    readonly property var kanjis: ["日", "月", "火", "水", "木", "金", "土"]
    readonly property var dias: Idioma.ingles ? ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"] : ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    readonly property var meses: Idioma.ingles ? ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"] : ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
    // Another city: its real time (daylight saving included) if it's a known one, or the UTC offset given in the options if not
    readonly property string ciudadEscrita: String(Cat.opcion(datos, "ciudadExtra") || "").trim()
    readonly property var otra: ciudadEscrita ? Husos.leer(ciudadEscrita) : null
    onOtraChanged: if (otra && otra.zona) Qt.callLater(() => { if (raiz.otra && raiz.otra.zona) Husos.pedir([raiz.otra.zona]) })
    readonly property string ciudadExtra: otra ? otra.n : ciudadEscrita
    readonly property real husoExtra: { const d = otra && otra.zona ? Husos.desfases[otra.zona] : otra ? otra.z : undefined
        return d !== undefined ? d : Cat.opcion(datos, "zonaExtra") || 0 }
    readonly property string horaExtra: Qt.formatDateTime(Husos.hora(husoExtra), Ajustes.a.reloj24 ? "HH:mm" : "h:mm AP")
    readonly property int semana: { const d = new Date(Date.UTC(f.getFullYear(), f.getMonth(), f.getDate())); const n = d.getUTCDay() || 7
        d.setUTCDate(d.getUTCDate() + 4 - n); return Math.ceil(((d - new Date(Date.UTC(d.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7) }

    Tarjeta { anchors.fill: parent; visible: (raiz.v === "tarjeta" || raiz.v === "analogico" || raiz.v === "moderno" || raiz.v === "clasico") && raiz.datos.fondo !== false; sombra: false; radius: raiz.v === "analogico" ? width / 2 : Estilo.radio * 1.45 }
    // Card
    Column {
        visible: raiz.v === "tarjeta"; anchors.centerIn: parent; spacing: 0
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Estilo.fechaLarga(raiz.f); color: raiz.ac; font.pixelSize: 14; font.weight: Font.DemiBold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.hm; font.pixelSize: 58; font.weight: Font.Bold; font.family: Estilo.fuente }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; visible: raiz.ciudadExtra !== ""; text: raiz.ciudadExtra + "  " + raiz.horaExtra; font.pixelSize: 12; color: Paleta.suave }
    }
    // Minimal
    Texto { id: txtMin; visible: raiz.v === "minimal"; text: raiz.hm; font.pixelSize: 96; font.weight: Font.Thin; font.family: Estilo.fuenteTitulo
        color: Fondo.tinta(0.95, raiz.datos); style: Text.Raised; styleColor: Fondo.sombraTinta(raiz.datos) }
    // Flip cards: hours and minutes (and seconds, smaller) on cards that turn over
    Row {
        id: laminas
        visible: raiz.v === "laminas"; anchors.centerIn: parent; spacing: 14
        Laminas { width: 190; height: 200; valor: raiz.v === "laminas" ? Reloj.horasDe(raiz.f) : "" }
        Laminas { width: 190; height: 200; valor: raiz.v === "laminas" ? Qt.formatDateTime(raiz.f, "mm") : ""; tinta: raiz.ac }
        Laminas { visible: raiz.seg; width: 96; height: 100; anchors.bottom: parent.bottom; valor: raiz.seg && raiz.v === "laminas" ? Qt.formatDateTime(raiz.f, "ss") : "" }
    }
    // Vertical
    // (each half looks at its own piece of wallpaper: with the hour on a dark hill and the minutes on a light one, the average made the hour unreadable)
    Column {
        id: vertical
        function mitad(dy) { return Object.assign({}, raiz.datos, { y: raiz.datos.y + dy }) }
        readonly property var arriba: mitad(-0.055)
        readonly property var abajo: mitad(0.055)
        visible: raiz.v === "vertical"; anchors.centerIn: parent; spacing: -28
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Reloj.horasDe(raiz.f); font.pixelSize: 120; font.weight: Estilo.pesoTitulos; color: Fondo.legible(raiz.ac, vertical.arriba); font.family: Estilo.fuenteTitulo }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(raiz.f, "mm"); font.pixelSize: 120; font.weight: Estilo.pesoTitulos; color: Fondo.tinta(0.92, vertical.abajo); style: contorno ? Text.Outline : Text.Raised; styleColor: contorno ? Qt.rgba(0, 0, 0, 0.9) : Fondo.sombraTinta(vertical.abajo); font.family: Estilo.fuenteTitulo }
    }
    // Cookie: a wavy-edged circle (9 waves) with thick rounded hands and the day in a pill
    // (an "expressive" Material 3 style shape; our own drawing). The shape stays put: only the hands turn.
    Item {
        id: galleta
        visible: raiz.v === "galleta"; anchors.fill: parent
        readonly property string borde: Formas.galleta(width, 9, 0.055, 4)
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { fillColor: raiz.datos.fondo === false ? Paleta.alfa(raiz.ac, 0.3) : Paleta.alfa(Paleta.fondo, 0.72)
                strokeColor: Paleta.alfa(raiz.ac, 0.45); strokeWidth: 2; PathSvg { path: galleta.borde } }
        }
        Repeater { model: 12   // hour dots
            Rectangle { required property int index; width: index % 3 === 0 ? 8 : 5; height: width; radius: width / 2
                color: Paleta.alfa(raiz.ac, index % 3 === 0 ? 0.9 : 0.4)
                x: galleta.width / 2 + Math.sin(index * Math.PI / 6) * galleta.width * 0.36 - width / 2
                y: galleta.height / 2 - Math.cos(index * Math.PI / 6) * galleta.height * 0.36 - height / 2 } }
        Rectangle {   // day
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.64
            width: dia.implicitWidth + 16; height: 22; radius: 11; color: Paleta.alfa(raiz.ac, 0.2)
            Texto { id: dia; anchors.centerIn: parent; text: raiz.dias[raiz.f.getDay()].slice(0, 3) + " " + raiz.f.getDate(); font.pixelSize: 12; font.weight: Font.DemiBold; color: raiz.ac }
        }
        Rectangle { width: 12; height: galleta.height * 0.25; radius: 6; color: raiz.ac; x: galleta.width / 2 - 6; y: galleta.height / 2 - height + 6
            transformOrigin: Item.Bottom; rotation: (raiz.f.getHours() % 12) * 30 + raiz.f.getMinutes() / 2 }
        Rectangle { width: 7; height: galleta.height * 0.36; radius: 3.5; color: Paleta.texto; x: galleta.width / 2 - 3.5; y: galleta.height / 2 - height + 3.5
            transformOrigin: Item.Bottom; rotation: raiz.f.getMinutes() * 6 + raiz.f.getSeconds() / 10 }
        Rectangle { visible: raiz.seg; width: 2; height: galleta.height * 0.4; color: Paleta.error; x: galleta.width / 2 - 1; y: galleta.height / 2 - height
            transformOrigin: Item.Bottom; rotation: raiz.f.getSeconds() * 6 }
        Rectangle { width: 16; height: 16; radius: 8; color: Paleta.fondo; border.width: 4; border.color: raiz.ac; anchors.centerIn: parent }
    }
    // Analogue
    Item {
        visible: raiz.v === "analogico"; anchors.fill: parent
        Repeater { model: 12
            Rectangle { required property int index; width: index % 3 === 0 ? 4 : 2; height: index % 3 === 0 ? 14 : 8; radius: 2; color: Paleta.velo(index % 3 === 0 ? 0.9 : 0.45)
                x: raiz.width / 2 - width / 2; y: 12; transform: Rotation { origin.x: width / 2; origin.y: raiz.height / 2 - 12; angle: index * 30 } } }
        Rectangle { id: hora; width: 6; height: raiz.height * 0.26; radius: 3; color: Paleta.texto; x: raiz.width / 2 - 3; y: raiz.height / 2 - height
            transformOrigin: Item.Bottom; rotation: (raiz.f.getHours() % 12) * 30 + raiz.f.getMinutes() / 2 }
        Rectangle { width: 4; height: raiz.height * 0.36; radius: 2; color: Paleta.texto; x: raiz.width / 2 - 2; y: raiz.height / 2 - height
            transformOrigin: Item.Bottom; rotation: raiz.f.getMinutes() * 6 + raiz.f.getSeconds() / 10 }
        Rectangle { visible: raiz.seg; width: 2; height: raiz.height * 0.4; color: raiz.ac; x: raiz.width / 2 - 1; y: raiz.height / 2 - height
            transformOrigin: Item.Bottom; rotation: raiz.f.getSeconds() * 6 }
        Rectangle { width: 12; height: 12; radius: 6; color: raiz.ac; anchors.centerIn: parent }
    }
    // Modern: short date, HH:MM with the minutes in colour, how much of the day has gone and, below, kanji and weather
    Column {
        id: moderno
        visible: raiz.v === "moderno"; anchors.centerIn: parent; spacing: 6
        Texto { text: (raiz.dias[raiz.f.getDay()] + " " + raiz.f.getDate() + " " + raiz.meses[raiz.f.getMonth()]).toUpperCase(); font.pixelSize: 11; font.bold: true; color: raiz.ac }
        Row {
            Texto { id: horaM; text: Reloj.horasDe(raiz.f); font.pixelSize: 74; font.bold: true }
            Texto { text: ":"; font.pixelSize: 74; font.bold: true; color: Paleta.alfa(raiz.ac, 0.7) }
            Texto { text: Qt.formatDateTime(raiz.f, "mm"); font.pixelSize: 74; font.bold: true; color: raiz.ac }
            Texto { visible: raiz.seg; anchors.baseline: horaM.baseline; text: " " + Qt.formatDateTime(raiz.f, "ss"); font.pixelSize: 20; color: Paleta.suave }
        }
        Rectangle {
            width: 176; height: 3; radius: 2; color: Paleta.alfa(raiz.ac, 0.2)
            Rectangle { height: parent.height; radius: 2; color: raiz.ac; width: parent.width * (raiz.f.getHours() * 60 + raiz.f.getMinutes()) / 1440 }
        }
        Row {
            spacing: 8
            Rectangle { width: 22; height: 22; radius: 11; color: Paleta.alfa(raiz.ac, 0.22)
                Texto { anchors.centerIn: parent; text: raiz.kanjis[raiz.f.getDay()]; font.pixelSize: 12; font.bold: true; color: raiz.ac } }
            Texto { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: Paleta.suave
                text: raiz.ciudadExtra ? raiz.ciudadExtra + " · " + raiz.horaExtra
                    : Tiempo.hay && Tiempo.datos ? Tiempo.datos.ciudad + " · " + Tiempo.grados(Tiempo.datos.actual.temp) : Idioma.t("Semana ") + raiz.semana }
        }
    }
    // Classic: seal with the kanji, the spaced-out day, time and date
    Column {
        id: clasico
        visible: raiz.v === "clasico"; anchors.centerIn: parent; spacing: 2
        Row {
            spacing: 8
            Rectangle { width: 22; height: 22; radius: 7; color: raiz.ac
                Texto { anchors.centerIn: parent; text: raiz.kanjis[raiz.f.getDay()]; font.pixelSize: 13; font.bold: true; color: Estilo.sobreTono(raiz.nTono) } }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: raiz.dias[raiz.f.getDay()].toUpperCase(); font.pixelSize: 11; font.bold: true; font.letterSpacing: 3; color: raiz.ac }
        }
        Row {
            spacing: 6
            Texto { id: horaC; text: Reloj.corta(raiz.f); font.pixelSize: 64; font.bold: true }
            Texto { visible: raiz.seg; anchors.baseline: horaC.baseline; text: Qt.formatDateTime(raiz.f, "ss"); font.pixelSize: 19; color: raiz.ac }
        }
        Texto { text: raiz.f.getDate() + " " + raiz.meses[raiz.f.getMonth()] + " " + raiz.f.getFullYear() + (raiz.ciudadExtra ? "  ·  " + raiz.ciudadExtra + " " + raiz.horaExtra : ""); font.pixelSize: 13; color: Paleta.suave }
    }
}
