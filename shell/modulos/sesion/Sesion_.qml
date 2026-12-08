import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Menú de apagado: botones grandes; teclas B S C R A (bloquear, suspender, cerrar sesión, reiniciar, apagar)
// Caras (sesionCara): «fila» (la de siempre, en el centro) o «columna» (pegada al borde derecho, botones cuadrados de
// 80 px uno debajo de otro con la mascota en medio, como el de «Riel»; flechas arriba/abajo) o «rejilla» (la pantalla
// entera tapada con el fondo casi opaco, el título, una ayuda y 8 botones de 120 px en 4 columnas que se vuelven círculo
// al elegirlos, con el nombre del elegido debajo, como la de «Grupos»; código propio) o «lista» (una tarjeta de 300 px en
// el centro con el título y una fila por acción, icono y nombre, la elegida resaltada, como el menú de «Texto»).
Panel {
    id: panel
    nombre: "sesion"
    readonly property bool columna: Ajustes.a.sesionCara === "columna"
    readonly property bool rejilla: Ajustes.a.sesionCara === "rejilla"
    readonly property bool lista: Ajustes.a.sesionCara === "lista"
    // cuadrante (cuatro botones de 190 px que se tocan formando un cuadrado con solo las esquinas de fuera redondas; el
    // elegido se redondea entero, se separa hacia su esquina y su icono crece, como el menú de «Hojas»; código propio)
    readonly property bool cuadrante: Ajustes.a.sesionCara === "cuadrante"
    // círculos (a pantalla completa sobre el fondo desenfocado: una fila de seis círculos de 150 px del primario al 20 %;
    // el elegido se llena del primario y encoge un poco, como el menú de «Cápsula»; código propio)
    readonly property bool circulos: Ajustes.a.sesionCara === "circulos"
    // iconos (lo mismo sin círculos: seis iconos sueltos sobre un velo oscuro que crecen al elegirlos, como «Colores»)
    readonly property bool iconos: Ajustes.a.sesionCara === "iconos"
    readonly property bool enCirculos: circulos || iconos
    cristalSolo: !cuadrante && !enCirculos          // sin tarjeta: el desenfoque de detrás dejaba un recuadro claro alrededor
    desde: columna ? "derecha" : "centro"; oscurecer: columna || rejilla ? 0 : iconos ? 0.7 : circulos ? 0.2 : 0.45
    ancho: columna ? 80 + 2 * 16 : rejilla ? width : lista ? 300 : enCirculos ? 6 * 170 + 20 : cuadrante ? 2 * 190 + 40 : fila.implicitWidth + 48
    alto: columna ? col.implicitHeight + 2 * 16 : rejilla ? height : lista ? colL.implicitHeight + 2 * 14 : enCirculos ? 230 : cuadrante ? 2 * 190 + 40 : 200
    property int sel: 0
    readonly property var opciones: rejilla ? [
        ["󰌾", "Bloquear", "B", () => Sesion.bloquear(), "lock"],
        ["󰒲", "Suspender", "S", () => Sesion.suspender(), "dark_mode"],
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir(), "logout"],
        ["󰨇", "Monitor del sistema", "M", () => Paneles.abrir("sistema"), "browse_activity"],
        ["󰋊", "Hibernar", "H", () => Quickshell.execDetached(["systemctl", "hibernate"]), "downloading"],
        ["󰐥", "Apagar", "A", () => Sesion.apagar(), "power_settings_new"],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar(), "restart_alt"],
        ["󰒓", "Reiniciar a la BIOS", "F", () => Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"]), "settings_applications"]
    ] : columna ? [
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir(), "logout"],
        ["󰐥", "Apagar", "A", () => Sesion.apagar(), "power_settings_new"],
        ["󰒲", "Suspender", "S", () => Sesion.suspender(), "downloading"],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar(), "cached"]
    ] : cuadrante ? [
        ["󰌾", "Bloquear", "B", () => Sesion.bloquear(), "lock"],
        ["󰐥", "Apagar", "A", () => Sesion.apagar(), "power_settings_new"],
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir(), "logout"],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar(), "restart_alt"]
    ] : enCirculos ? [
        ["󰌾", "Bloquear", "B", () => Sesion.bloquear(), "lock"],
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir(), "logout"],
        ["󰒲", "Suspender", "S", () => Sesion.suspender(), "bedtime"],
        ["󰋊", "Hibernar", "H", () => Quickshell.execDetached(["systemctl", "hibernate"]), "downloading"],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar(), "restart_alt"],
        ["󰐥", "Apagar", "A", () => Sesion.apagar(), "power_settings_new"]
    ] : lista ? [
        ["󰌾", "Bloquear", "B", () => Sesion.bloquear(), "lock"],
        ["󰒲", "Suspender", "S", () => Sesion.suspender(), "bedtime"],
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir(), "logout"],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar(), "restart_alt"],
        ["󰐥", "Apagar", "A", () => Sesion.apagar(), "power_settings_new"]
    ] : [
        ["󰌾", "Bloquear", "B", () => Sesion.bloquear()],
        ["󰒲", "Suspender", "S", () => Sesion.suspender()],
        ["󰍃", "Cerrar sesión", "C", () => Sesion.salir()],
        ["󰜉", "Reiniciar", "R", () => Sesion.reiniciar()],
        ["󰐥", "Apagar", "A", () => Sesion.apagar()]
    ]
    // con argumento (p. ej. «apagar» desde el lanzador) ya sale elegido ese botón; si no, Bloquear
    onAbriendo: { const i = (rejilla ? ["bloquear", "suspender", "salir", "sistema", "hibernar", "apagar", "reiniciar", "bios"] : columna ? ["salir", "apagar", "suspender", "reiniciar"] : cuadrante ? ["bloquear", "apagar", "salir", "reiniciar"] : enCirculos ? ["bloquear", "salir", "suspender", "hibernar", "reiniciar", "apagar"] : ["bloquear", "suspender", "salir", "reiniciar", "apagar"]).indexOf(Paneles.argumento)
                  sel = Math.max(0, i); caja.forceActiveFocus() }
    function hacer(i) { Paneles.cerrar(); opciones[i][3]() }
    caja.Keys.onPressed: (k) => {
        const n = opciones.length
        if (cuadrante && (k.key === Qt.Key_Up || k.key === Qt.Key_Down)) sel = (sel + 2) % 4
        else if (rejilla && k.key === Qt.Key_Up) sel = (sel + n - 4) % n
        else if (rejilla && k.key === Qt.Key_Down) sel = (sel + 4) % n
        else if (k.key === Qt.Key_Left || k.key === Qt.Key_Up) sel = (sel + n - 1) % n
        else if (k.key === Qt.Key_Right || k.key === Qt.Key_Down || k.key === Qt.Key_Tab) sel = (sel + 1) % n
        else if (k.key === Qt.Key_Return || k.key === Qt.Key_Space) hacer(sel)
        else { const i = opciones.findIndex(o => o[2] === k.text.toUpperCase()); if (i >= 0) hacer(i) }   // (sin toUpperCase solo iban con Mayús)
    }
    Tarjeta { anchors.fill: parent; visible: !panel.rejilla && !panel.cuadrante && !panel.enCirculos }
    // ── rejilla («Grupos»): toda la pantalla; un clic fuera de los botones cierra
    Rectangle {
        anchors.fill: parent; visible: panel.rejilla; color: Paleta.alfa(Paleta.fondo, 0.95)
        MouseArea { anchors.fill: parent; onClicked: Paneles.cerrar() }
        Column {
            anchors.centerIn: parent; spacing: 15
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Sesión"; font.family: Estilo.fuente; font.pixelSize: 22; font.weight: Font.DemiBold; color: Paleta.texto }
            Text { anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; font.family: Estilo.fuente; font.pixelSize: 16; color: Paleta.texto
                text: "Flechas para moverte, Intro para elegir\nEsc o un clic fuera para cancelar" }
            Item { width: 1; height: 4 }
            Grid {
                anchors.horizontalCenter: parent.horizontalCenter; columns: 4; spacing: 15
                Repeater {
                    model: panel.rejilla ? panel.opciones : []
                    Item {
                        required property var modelData
                        required property int index
                        readonly property bool elegido: panel.sel === index
                        width: 120; height: 120
                        Rectangle { anchors.fill: parent; radius: parent.elegido || zonaR.pressed ? 60 : 30
                            color: parent.elegido || zonaR.containsMouse ? Paleta.acento : Paleta.secundarioCaja
                            Behavior on radius { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                        IconoM { anchors.centerIn: parent; text: modelData[4] || ""; tam: 45
                            color: parent.elegido || zonaR.containsMouse ? Paleta.sobreAcento : Paleta.texto }
                        MouseArea { id: zonaR; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onPositionChanged: (m) => { if (panel.ratonSeMovio(zonaR, m)) panel.sel = index }; onClicked: panel.hacer(index) }
                    }
                }
            }
            Item { width: 1; height: 4 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; radius: 17; color: Paleta.capaAlta
                width: nombreR.implicitWidth + 30; height: nombreR.implicitHeight + 20
                Behavior on width { NumberAnimation { duration: Estilo.rapido } }
                Text { id: nombreR; anchors.centerIn: parent; text: panel.rejilla ? panel.opciones[panel.sel][1] : ""; font.family: Estilo.fuente; font.pixelSize: 15; color: Paleta.texto }
            }
        }
    }
    // ── columna («Riel»)
    Column {
        id: col; visible: panel.columna
        anchors.centerIn: parent; spacing: 16
        Repeater {
            model: panel.columna ? 5 : 0
            Item {
                required property int index
                readonly property int i: index < 2 ? index : index - 1          // el 2 es la mascota
                readonly property bool mascota: index === 2
                readonly property bool elegido: !mascota && panel.sel === i
                width: 80; height: 80
                Mascota { visible: parent.mascota; anchors.centerIn: parent; tam: 80; despierto: true }
                Rectangle {
                    visible: !parent.mascota; anchors.fill: parent
                    radius: zonaC.pressed ? 12 : parent.elegido ? 28 : 20
                    color: parent.elegido ? Paleta.secundarioCaja : Paleta.capa
                    Behavior on radius { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: Estilo.rapido } }
                    IconoM { anchors.centerIn: parent; tam: 30; text: parent.parent.mascota ? "" : panel.opciones[parent.parent.i][4]
                        color: parent.parent.elegido ? Paleta.sobreSecundarioCaja : Paleta.texto }
                }
                MouseArea { id: zonaC; anchors.fill: parent; enabled: !parent.mascota; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(zonaC, m)) panel.sel = parent.i }; onClicked: panel.hacer(parent.i) }
            }
        }
    }
    // ── cuadrante («Hojas»): 0 arriba-izq · 1 arriba-der · 2 abajo-izq · 3 abajo-der
    Item {
        id: cuad
        visible: panel.cuadrante
        anchors.centerIn: parent; width: 2 * 190; height: 2 * 190
        readonly property int r: 46
        Repeater {
            model: panel.cuadrante ? panel.opciones : []
            Item {
                id: bc
                required property var modelData
                required property int index
                readonly property bool der: index % 2 === 1
                readonly property bool baj: index >= 2
                readonly property bool elegido: panel.sel === index
                readonly property int sale: elegido ? 14 : 0          // se separa hacia su esquina
                x: (der ? 190 : 0) + (der ? sale : -sale); y: (baj ? 190 : 0) + (baj ? sale : -sale)
                width: 190; height: 190
                Behavior on x { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Behavior on y { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Rectangle {
                    anchors.fill: parent
                    color: bc.elegido ? Paleta.acento : Paleta.alfa(Paleta.fondo, 0.92)
                    Behavior on color { ColorAnimation { duration: Estilo.normal } }
                    // fuera: solo la esquina exterior; elegido: todas menos la que mira al centro
                    topLeftRadius: (!bc.der && !bc.baj) || (bc.elegido && !(bc.der && bc.baj)) ? cuad.r : 0
                    topRightRadius: (bc.der && !bc.baj) || (bc.elegido && !(!bc.der && bc.baj)) ? cuad.r : 0
                    bottomLeftRadius: (!bc.der && bc.baj) || (bc.elegido && !(bc.der && !bc.baj)) ? cuad.r : 0
                    bottomRightRadius: (bc.der && bc.baj) || (bc.elegido && !(!bc.der && !bc.baj)) ? cuad.r : 0
                }
                IconoM { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: bc.modelData[4] || ""; tam: bc.elegido ? 58 : 40
                    color: bc.elegido ? Paleta.sobreAcento : Paleta.texto
                    Behavior on tam { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 38; text: bc.modelData[1]
                    font.family: Estilo.fuenteMono; font.pixelSize: 13; color: bc.elegido ? Paleta.sobreAcento : Paleta.suave }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: panel.sel = bc.index; onClicked: panel.hacer(bc.index) }
            }
        }
    }

    // ── círculos («Cápsula»)
    Row {
        visible: panel.enCirculos
        anchors.centerIn: parent; spacing: 20
        Repeater {
            model: panel.enCirculos ? panel.opciones : []
            Item {
                id: ci
                required property var modelData
                required property int index
                readonly property bool elegido: panel.sel === index
                width: 150; height: 190
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 150; height: 150; radius: 75; scale: ci.elegido && !panel.iconos ? 0.86 : 1
                    color: panel.iconos ? "transparent" : ci.elegido ? Paleta.alfa(Paleta.acento, 0.9) : Paleta.alfa(Paleta.acento, 0.2)
                    Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: Estilo.normal } }
                    IconoM { anchors.centerIn: parent; text: ci.modelData[4] || ""; tam: panel.iconos ? (ci.elegido ? 88 : 46) : ci.elegido ? 46 : 36
                        color: panel.iconos ? (ci.elegido ? Paleta.acento : Paleta.texto) : ci.elegido ? Paleta.sobreAcento : Paleta.texto
                        Behavior on tam { NumberAnimation { duration: Estilo.normal } } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 162; text: ci.modelData[1]
                    font.family: Estilo.fuente; font.pixelSize: 16; font.weight: Font.DemiBold; color: Paleta.texto }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: panel.sel = ci.index; onClicked: panel.hacer(ci.index) }
            }
        }
    }

    // ── lista («Texto»)
    Column {
        id: colL; visible: panel.lista
        x: 14; y: 14; width: parent.width - 28; spacing: 2
        Text { text: "Sistema"; font.family: Estilo.fuente; font.pixelSize: 15; font.weight: Font.DemiBold; color: Paleta.texto; height: 34; verticalAlignment: Text.AlignVCenter; leftPadding: 8 }
        Repeater {
            model: panel.lista ? panel.opciones : []
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool elegido: panel.sel === index
                width: colL.width; height: 34; radius: Estilo.radioPeq
                color: elegido ? Paleta.acento : "transparent"
                Row {
                    anchors.verticalCenter: parent.verticalCenter; x: 8; spacing: Math.round(10 * Estilo.aire)
                    IconoM { text: modelData[4] || ""; tam: 18; anchors.verticalCenter: parent.verticalCenter; color: parent.parent.elegido ? Paleta.sobreAcento : Paleta.texto }
                    Text { text: modelData[1]; font.family: Estilo.fuente; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter
                        color: parent.parent.elegido ? Paleta.sobreAcento : Paleta.texto }
                }
                Text { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[2]
                    font.family: Estilo.fuenteMono; font.pixelSize: 11; color: parent.elegido ? Paleta.alfa(Paleta.sobreAcento, 0.7) : Paleta.suave }
                MouseArea { id: zonaL; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(zonaL, m)) panel.sel = index }; onClicked: panel.hacer(index) }
            }
        }
    }
    RowLayout {
        id: fila; anchors.centerIn: parent; spacing: Math.round(12 * Estilo.aire); visible: !panel.columna && !panel.rejilla && !panel.lista && !panel.cuadrante && !panel.enCirculos
        Repeater {
            model: panel.columna || panel.rejilla || panel.lista || panel.cuadrante || panel.enCirculos ? [] : panel.opciones
            Item {
                required property var modelData
                required property int index
                readonly property bool elegido: panel.sel === index
                implicitWidth: 120; implicitHeight: 140
                Rectangle { anchors.fill: parent; radius: 22; color: parent.elegido ? (parent.index === 4 ? Paleta.error : Paleta.acento) : Paleta.velo(0.06)
                    Behavior on color { ColorAnimation { duration: Estilo.rapido } } }
                scale: elegido ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: Estilo.normal; easing.type: Easing.OutBack } }
                Column {
                    anchors.centerIn: parent; spacing: Math.round(10 * Estilo.aire)
                    Icono { text: modelData[0]; tam: 38; anchors.horizontalCenter: parent.horizontalCenter; color: parent.parent.elegido ? Paleta.sobreNeon : Paleta.texto }
                    Texto { text: modelData[1]; font.weight: Font.Medium; anchors.horizontalCenter: parent.horizontalCenter; color: parent.parent.elegido ? Paleta.sobreNeon : Paleta.texto }
                    Texto { text: modelData[2]; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Estilo.textoPeq; color: parent.parent.elegido ? Paleta.alfa(Paleta.sobreNeon, 0.7) : Paleta.suave }
                }
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPositionChanged: (m) => { if (panel.ratonSeMovio(zona, m)) panel.sel = index }; onClicked: panel.hacer(index) }
            }
        }
    }
}
