import QtQuick
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// The card that asks for the password. "flujo" is Quickshell's AuthFlow, or anything with the same properties (that is how it is
// drawn without a polkit daemon: see test_polkit.py)
Item {
    id: raiz
    property var flujo: null
    function enfocar() { clave.text = ""; clave.forceActiveFocus() }
    function enviar() { if (flujo && flujo.isResponseRequired) { flujo.submit(clave.text); clave.text = "" } }
    function cancelar() { if (flujo) flujo.cancelAuthenticationRequest() }
    Component.onCompleted: Teclado.pedir(true)
    Component.onDestruction: Teclado.pedir(false)
    width: 380; height: col.implicitHeight + 48

    // wrong password: it shakes, like the lock screen
    transform: Translate { id: temblor; x: 0 }
    SequentialAnimation { id: sacudir
        NumberAnimation { target: temblor; property: "x"; to: -12; duration: 50 }
        NumberAnimation { target: temblor; property: "x"; to: 12; duration: 70 }
        NumberAnimation { target: temblor; property: "x"; to: -6; duration: 60 }
        NumberAnimation { target: temblor; property: "x"; to: 0; duration: 50 } }
    readonly property bool fallo: !!flujo && !!flujo.failed
    onFalloChanged: if (fallo) sacudir.restart()

    Tarjeta { anchors.fill: parent }
    Column {
        id: col
        x: 24; y: 24; width: parent.width - 48; spacing: 14
        Rectangle { width: 56; height: 56; radius: Math.min(28, Estilo.radio); color: Paleta.acento; anchors.horizontalCenter: parent.horizontalCenter
            Icono { anchors.centerIn: parent; text: "󰌾"; tam: 28; color: Paleta.sobreAcento } }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Estilo.pesoTitulos; font.pixelSize: Estilo.textoGrande - 3
            text: Idioma.t("Hace falta tu contraseña") }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Paleta.suave
            text: raiz.flujo ? raiz.flujo.message : "" }
        Rectangle {
            width: parent.width; height: 38; radius: Math.min(19, Estilo.radioPeq); color: Paleta.velo(0.08)
            border.width: 1; border.color: clave.activeFocus ? Paleta.acento : Paleta.velo(0.12)
            TextInput {
                id: clave; anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.texto
                echoMode: raiz.flujo && raiz.flujo.responseVisible ? TextInput.Normal : TextInput.Password
                enabled: raiz.flujo && raiz.flujo.isResponseRequired
                // asked again after a wrong one: ready to type (and it shakes, also from the second time on)
                onEnabledChanged: if (enabled) { forceActiveFocus(); if (raiz.fallo) sacudir.restart() }
                onAccepted: raiz.enviar()
                Keys.onEscapePressed: raiz.cancelar()
                Texto { visible: clave.text === ""; anchors.verticalCenter: parent.verticalCenter; color: Paleta.suave
                    text: raiz.flujo && raiz.flujo.inputPrompt && raiz.flujo.inputPrompt.indexOf("assword") < 0 ? raiz.flujo.inputPrompt : Idioma.t("Contraseña") }
            }
        }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: Estilo.textoPeq
            visible: text !== ""; color: raiz.fallo || raiz.flujo && raiz.flujo.supplementaryIsError ? Paleta.error : Paleta.suave
            text: raiz.flujo && raiz.flujo.failed ? Idioma.t("Contraseña incorrecta. Prueba otra vez.") : raiz.flujo ? (raiz.flujo.supplementaryMessage || "") : "" }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: Teclado.bloqMayus
            text: Idioma.t("󰘲 Bloq Mayús activado"); color: Paleta.secundario; font.pixelSize: Estilo.textoPeq }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            Boton { texto: Idioma.t("Cancelar"); implicitWidth: 120; onPulsado: raiz.cancelar() }
            Boton { texto: Idioma.t("Autorizar"); activo: true; implicitWidth: 120; onPulsado: raiz.enviar() }
        }
    }
}
