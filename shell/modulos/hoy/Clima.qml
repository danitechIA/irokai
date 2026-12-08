import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Calendario con el tiempo (clic en la hora de la barra «línea»): el del perfil «Anillos». A la izquierda el
// mes, el día elegido y la luna de esta semana (siete lunas, la de hoy marcada, con su nombre y cuánto se ve); a la
// derecha la ciudad, los grados en grande, la hora con segundos en el centro de una elipse por la que giran las
// próximas horas, el arco del sol (sale · se pone) y cuatro medidores: viento, humedad, lluvia y sensación. Medidas
// tomadas de mirar el escritorio de otro escritorio: dibujo y código propios.
// Cara «tarjeta» (climaCara, la del perfil «Texto»): solo el tiempo, sin adornos: el icono y los grados
// enormes a la izquierda; a la derecha la ciudad en mayúsculas espaciadas y sensación, viento y humedad; una raya y
// los tres días siguientes con su icono, máxima y mínima.
Panel {
    id: panel
    nombre: "clima"
    desde: Ajustes.a.barraPosicion === "abajo" ? "abajo" : "arriba"
    alineacion: 0.62
    margen: 8
    readonly property bool tarjeta: Ajustes.a.climaCara === "tarjeta"
    ancho: tarjeta ? 640 : 720; alto: tarjeta ? 260 : 360
    readonly property bool hay: Tiempo.hay && Tiempo.datos !== null
    readonly property var actual: hay ? Tiempo.datos.actual : null
    readonly property var hoy: hay && Tiempo.datos.dias.length ? Tiempo.datos.dias[0] : null
    readonly property var horas: hay ? Tiempo.proximas(7) : []
    onAbriendo: if (!hay || Date.now() - Tiempo.datos.hora > 1200000) Tiempo.actualizar()

    // fase de la luna (0 nueva · 0,5 llena) de un día: ciclo sinódico desde una luna nueva conocida (6/1/2000 18:14 UTC)
    function fase(d) { const p = ((d.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000) / 29.530588853; return p - Math.floor(p) }
    function luz(f) { return (1 - Math.cos(2 * Math.PI * f)) / 2 }
    function nombreFase(f) {
        const n = ["Luna nueva", "Creciente", "Cuarto creciente", "Gibosa creciente", "Luna llena", "Gibosa menguante", "Cuarto menguante", "Menguante"]
        return n[Math.round(f * 8) % 8]
    }
    function capital(t) { return t.charAt(0).toUpperCase() + t.slice(1) }
    function aMin(h) { const p = (h || "0:0").split(":"); return +p[0] * 60 + +p[1] }

    Tarjeta { anchors.fill: parent }

    // la luna de un día: el disco apagado y la parte iluminada encima
    component Luna: Item {
        id: lu
        property real f: 0
        property bool marcada: false
        width: 26; height: 26
        Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: 9; visible: lu.marcada; color: "transparent"; border.width: 1.5; border.color: Paleta.texto }
        onFChanged: lienzo.requestPaint()
        Canvas {
            id: lienzo
            anchors.fill: parent
            readonly property color claro: Paleta.texto
            readonly property color oscuro: Paleta.alfa(Paleta.texto, 0.14)
            onClaroChanged: requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                // solo se pinta la parte iluminada: del borde de la luna (a la derecha si crece) al terminador, que es
                // media elipse de ancho cos(2πf). (Con una sombra translúcida encima se veía siempre media luna.)
                const g = getContext("2d"), r = width / 2, f = lu.f, crece = f < 0.5, k = Math.cos(2 * Math.PI * f), lado = crece ? 1 : -1
                g.reset()
                g.fillStyle = oscuro; g.beginPath(); g.arc(r, r, r, 0, 2 * Math.PI); g.fill()
                g.fillStyle = claro; g.beginPath()
                const n = 24
                for (let i = 0; i <= n; i++) { const y = -r + 2 * r * i / n, w = Math.sqrt(Math.max(0, r * r - y * y)); g.lineTo(r + lado * w, r + y) }
                for (let i = n; i >= 0; i--) { const y = -r + 2 * r * i / n, w = Math.sqrt(Math.max(0, r * r - y * y)); g.lineTo(r + lado * k * w, r + y) }
                g.closePath(); g.fill()
            }
        }
    }
    // medidor redondo abierto abajo, con su icono dentro, la cifra debajo y el nombre
    component Medidor2: Column {
        id: m
        property real valor: 0
        property string icono
        property string cifra
        property string nombre
        spacing: 0
        Item {
            id: aro
            width: 52; height: 52; anchors.horizontalCenter: parent.horizontalCenter
            readonly property real v: Math.max(0, Math.min(1, m.valor))
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Paleta.alfa(Paleta.acento, 0.18); strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 26; centerY: 26; radiusX: 22; radiusY: 22; startAngle: 120; sweepAngle: 300 } }
                ShapePath { strokeColor: Paleta.acento; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 26; centerY: 26; radiusX: 22; radiusY: 22; startAngle: 120; sweepAngle: Math.max(0.5, 300 * aro.v) } }
            }
            IconoM { anchors.centerIn: parent; text: m.icono; tam: 18; color: Paleta.acento }
        }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: m.cifra; font.pixelSize: 12; font.weight: Font.DemiBold }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: m.nombre; font.pixelSize: 10; color: Paleta.suave }
    }

    // ── cara «tarjeta» («Texto»)
    component Dato: Column {
        property string titulo: ""
        property string valor: ""
        spacing: 6
        Text { text: parent.titulo; font.family: Estilo.fuenteMono; font.pixelSize: 11; font.letterSpacing: 2; color: Paleta.suave }
        Text { text: parent.valor; font.family: Estilo.fuenteMono; font.pixelSize: 17; color: Paleta.texto }
    }
    Item {
        visible: panel.tarjeta
        anchors.fill: parent; anchors.margins: 22
        Text { anchors.centerIn: parent; visible: !panel.hay; text: Tiempo.error || "Cargando el tiempo…"; font.family: Estilo.fuenteMono; color: Paleta.suave }
        Row {
            id: arribaT
            visible: panel.hay; x: 14; spacing: 18; height: 120
            Text { anchors.verticalCenter: parent.verticalCenter; text: panel.hay ? Tiempo.icono(panel.actual.codigo, panel.actual.dia) : ""
                font.family: Estilo.fuenteIconos; font.pixelSize: 60; color: Paleta.texto }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: panel.hay ? panel.actual.temp : ""; font.family: Estilo.fuenteMono; font.pixelSize: 76; font.weight: Font.Bold; color: Paleta.texto }
                Text { text: "°C"; y: 12; font.family: Estilo.fuenteMono; font.pixelSize: 26; color: Paleta.texto }
            }
        }
        Column {
            visible: panel.hay
            anchors.left: arribaT.right; anchors.leftMargin: 44; y: 10; spacing: 16
            Row { spacing: Math.round(8 * Estilo.aire)
                IconoM { text: "location_on"; tam: 16; relleno: true; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                Text { text: panel.hay ? (Tiempo.datos.ciudad || "").toUpperCase() : ""; font.family: Estilo.fuenteMono; font.pixelSize: 13; font.letterSpacing: 2.5; color: Paleta.suave } }
            Row { spacing: 34
                Dato { titulo: "SENSACIÓN"; valor: panel.hay ? panel.actual.sensacion + "°C" : "" }
                Dato { titulo: "VIENTO"; valor: panel.hay ? panel.actual.viento + " km/h" : "" }
                Dato { titulo: "HUMEDAD"; valor: panel.hay ? panel.actual.humedad + "%" : "" } }
        }
        Rectangle { visible: panel.hay; y: 136; width: parent.width; height: 1; color: Paleta.alfa(Paleta.texto, 0.12) }
        Row {
            visible: panel.hay
            y: 158; anchors.horizontalCenter: parent.horizontalCenter; spacing: 56
            Repeater {
                model: panel.hay ? Tiempo.datos.dias.slice(1, 4) : []
                Row {
                    required property var modelData
                    spacing: Math.round(12 * Estilo.aire)
                    Text { anchors.verticalCenter: parent.verticalCenter; text: Tiempo.icono(modelData.codigo, true); font.family: Estilo.fuenteIconos; font.pixelSize: 26; color: Paleta.texto }
                    Column { spacing: 4
                        Text { text: Qt.locale("es_ES").toString(new Date(modelData.fecha + "T12:00:00"), "dddd").toUpperCase(); font.family: Estilo.fuenteMono; font.pixelSize: 11; font.letterSpacing: 2; color: Paleta.suave }
                        Row { spacing: Math.round(8 * Estilo.aire)
                            Text { text: modelData.max + "°"; font.family: Estilo.fuenteMono; font.pixelSize: 15; color: Paleta.texto }
                            Text { text: modelData.min + "°"; font.family: Estilo.fuenteMono; font.pixelSize: 15; color: Paleta.suave } } }
                }
            }
        }
    }

    RowLayout {
        visible: !panel.tarjeta
        anchors.fill: parent; anchors.margins: 18; spacing: 18
        // ── izquierda: calendario y luna
        ColumnLayout {
            Layout.preferredWidth: 250; Layout.maximumWidth: 250; Layout.fillWidth: false; Layout.fillHeight: true; spacing: Math.round(8 * Estilo.aire)
            Calendario { id: cal; Layout.fillWidth: true; acento: Paleta.acento }
            Item { Layout.fillHeight: true }
            RowLayout { spacing: 6
                IconoM { text: "calendar_today"; tam: 13; color: Paleta.suave }
                Texto { font.pixelSize: 12; text: panel.capital(Qt.locale("es_ES").toString(Reloj.fecha, "dddd, d MMMM")) } }
            Row {
                Layout.fillWidth: true; Layout.topMargin: 4; spacing: (250 - 7 * 26) / 6
                Repeater {
                    model: 7
                    Luna { required property int index
                        readonly property var d: new Date(Reloj.fecha.getFullYear(), Reloj.fecha.getMonth(), Reloj.fecha.getDate() + index - 3, 21)
                        f: panel.fase(d); marcada: index === 3 }
                }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 4
                readonly property real f: panel.fase(new Date(Reloj.fecha.getFullYear(), Reloj.fecha.getMonth(), Reloj.fecha.getDate(), 21))
                Texto { text: panel.nombreFase(parent.f); font.pixelSize: 12; Layout.fillWidth: true }
                Texto { text: Math.round(panel.luz(parent.f) * 100) + "%"; font.pixelSize: 12; color: Paleta.suave }
            }
        }
        // ── derecha: el tiempo
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            Texto { visible: !panel.hay; anchors.centerIn: parent; color: Paleta.suave; text: Tiempo.error ? "Sin datos del tiempo" : "Mirando el tiempo…" }
            Row {   // la ciudad
                visible: panel.hay; spacing: 6
                IconoM { text: "location_on"; tam: 14; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                Texto { text: panel.hay ? (Tiempo.datos.ciudad || "") : ""; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                Item { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                    IconoM { anchors.centerIn: parent; text: "refresh"; tam: 14; color: Paleta.suave }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Tiempo.actualizar() } }
            }
            Column {   // los grados, arriba a la derecha
                visible: panel.hay; anchors.right: parent.right; y: -6; spacing: 0
                Text { anchors.right: parent.right; text: panel.actual ? panel.actual.temp + "°C" : ""; font.family: Estilo.fuente; font.pixelSize: 34; font.weight: Font.Bold; color: Paleta.acento }
                Texto { anchors.right: parent.right; text: panel.actual ? Tiempo.texto(panel.actual.codigo) : ""; font.pixelSize: 11 }
                Texto { anchors.right: parent.right; text: panel.hoy ? "↑ " + panel.hoy.max + "° ↓ " + panel.hoy.min + "°" : ""; font.pixelSize: 10; color: Paleta.suave }
            }
            // la elipse con las horas y la hora en el centro
            Item {
                id: elipse
                visible: panel.hay
                x: 0; y: 34; width: parent.width - 70; height: 150
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Paleta.alfa(Paleta.texto, 0.3); strokeWidth: 1; fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [3, 4]
                        PathAngleArc { centerX: elipse.width / 2; centerY: elipse.height / 2; radiusX: elipse.width / 2 - 26; radiusY: elipse.height / 2 - 22; startAngle: 0; sweepAngle: 360 } }
                }
                Repeater {
                    model: panel.horas
                    Item {
                        required property var modelData
                        required property int index
                        // de izquierda, por abajo, a la derecha y por arriba (como las agujas del reloj, empezando a las 9)
                        readonly property real ang: Math.PI - index * 2 * Math.PI / Math.max(1, panel.horas.length)
                        width: 46; height: 46
                        x: elipse.width / 2 + Math.cos(ang) * (elipse.width / 2 - 26) - width / 2
                        y: elipse.height / 2 - Math.sin(-ang) * (elipse.height / 2 - 22) - height / 2
                        Rectangle { anchors.fill: parent; radius: 12; visible: index === 0; color: Paleta.alfa(Paleta.texto, 0.22) }
                        Column { anchors.centerIn: parent; spacing: -1
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.hora; font.pixelSize: 9; color: Paleta.suave }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Tiempo.icono(modelData.codigo, modelData.dia); font.family: Estilo.fuenteIconos; font.pixelSize: 15; color: Paleta.texto }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.temp + "°C"; font.pixelSize: 10; font.weight: Font.DemiBold } }
                    }
                }
                Column {
                    anchors.centerIn: parent; spacing: 0
                    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 3
                        Text { text: Qt.formatDateTime(Reloj.fecha, "HH:mm"); font.family: Estilo.fuente; font.pixelSize: 44; font.weight: Font.Bold; color: Paleta.acento }
                        Column { anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                            Texto { text: Qt.formatDateTime(Reloj.fecha, "ss"); font.pixelSize: 13; color: Paleta.acento } } }
                    Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("es_ES").toString(Reloj.fecha, "dddd, MMMM d"); font.pixelSize: 11; color: Paleta.suave }
                }
            }
            // abajo: el arco del sol y los cuatro medidores
            Row {
                visible: panel.hay
                anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; spacing: Math.round(12 * Estilo.aire)
                Item {
                    id: sol
                    width: 120; height: 72
                    readonly property real ahora: Reloj.fecha.getHours() * 60 + Reloj.fecha.getMinutes()
                    readonly property real sale: panel.aMin(panel.hoy ? panel.hoy.sale : "07:00")
                    readonly property real pone: panel.aMin(panel.hoy ? panel.hoy.pone : "19:00")
                    readonly property real v: Math.max(0, Math.min(1, (ahora - sale) / Math.max(1, pone - sale)))
                    Shape {
                        width: 100; height: 50; x: 10; preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: Paleta.alfa(Paleta.acento, 0.2); strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: 50; centerY: 48; radiusX: 44; radiusY: 44; startAngle: 180; sweepAngle: 180 } }
                        ShapePath { strokeColor: Paleta.acento; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: 50; centerY: 48; radiusX: 44; radiusY: 44; startAngle: 180; sweepAngle: Math.max(0.5, 180 * sol.v) } }
                    }
                    Rectangle { width: 9; height: 9; radius: 4.5; color: Paleta.acento
                        x: 10 + 50 - Math.cos(Math.PI * parent.v) * 44 - 4.5; y: 48 - Math.sin(Math.PI * parent.v) * 44 - 4.5 }
                    Row { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                        IconoM { text: "wb_twilight"; tam: 12; color: Paleta.suave; anchors.verticalCenter: parent.verticalCenter }
                        Texto { text: (panel.hoy ? panel.hoy.sale : "") + "  " + (panel.hoy ? panel.hoy.pone : ""); font.pixelSize: 10 } }
                }
                Medidor2 { icono: "air"; valor: panel.actual ? panel.actual.viento / 60 : 0; cifra: panel.actual ? panel.actual.viento + " km/h" : ""; nombre: "Viento" }
                Medidor2 { icono: "water_drop"; valor: panel.actual ? panel.actual.humedad / 100 : 0; cifra: panel.actual ? panel.actual.humedad + "%" : ""; nombre: "Humedad" }
                Medidor2 { readonly property int ll: panel.horas.length && panel.horas[0].lluvia !== undefined ? panel.horas[0].lluvia : (panel.hoy ? panel.hoy.lluvia || 0 : 0)
                    icono: "rainy"; valor: ll / 100; cifra: ll + "%"; nombre: "Lluvia" }
                Medidor2 { icono: "thermostat"; valor: panel.actual ? (panel.actual.sensacion + 10) / 50 : 0; cifra: panel.actual ? (panel.actual.sensacion !== undefined ? panel.actual.sensacion : panel.actual.temp) + "°C" : ""; nombre: "Sensación" }
            }
        }
    }
}
