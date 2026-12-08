import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../../nucleo"
import "../../componentes"
import "../../servicios"

// Agente de polkit: la ventana que pide la contraseña cuando una app necesita permisos de administrador
// (en 2.x lo hacía Noctalia). Como el diálogo de macOS: tarjeta centrada, el resto de la pantalla oscurecido.
Scope {
    id: raiz
    PolkitAgent { id: agente }
    readonly property var flujo: agente.flow

    PanelWindow {
        visible: agente.isActive && raiz.flujo !== null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Paleta.alfa(Paleta.negro, 0.45)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "irokai-polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: { Teclado.pedir(visible); if (visible) { clave.text = ""; clave.forceActiveFocus() } }

        Item {
            id: tarjeta
            anchors.centerIn: parent; width: 380; height: col.implicitHeight + 48
            Tarjeta { anchors.fill: parent }
            Column {
                id: col
                x: 24; y: 24; width: parent.width - 48; spacing: 14
                Rectangle { width: 56; height: 56; radius: 16; color: Paleta.acento; anchors.horizontalCenter: parent.horizontalCenter
                    Icono { anchors.centerIn: parent; text: "󰌾"; tam: 28; color: Paleta.sobreAcento } }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Estilo.pesoTitulos; font.pixelSize: Estilo.textoGrande - 3
                    text: "Hace falta tu contraseña" }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Paleta.suave
                    text: raiz.flujo ? raiz.flujo.message : "" }
                Rectangle {
                    width: parent.width; height: 38; radius: 10; color: Paleta.velo(0.08)
                    border.width: 1; border.color: clave.activeFocus ? Paleta.acento : Paleta.velo(0.12)
                    TextInput {
                        id: clave; anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter; color: Paleta.texto; font.family: Estilo.fuente; font.pixelSize: Estilo.texto
                        echoMode: raiz.flujo && raiz.flujo.responseVisible ? TextInput.Normal : TextInput.Password
                        enabled: raiz.flujo && raiz.flujo.isResponseRequired
                        onAccepted: raiz.enviar()
                        Keys.onEscapePressed: raiz.cancelar()
                        Texto { visible: clave.text === ""; anchors.verticalCenter: parent.verticalCenter; color: Paleta.suave
                            text: raiz.flujo && raiz.flujo.inputPrompt && raiz.flujo.inputPrompt.indexOf("assword") < 0 ? raiz.flujo.inputPrompt : "Contraseña" }
                    }
                }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: Estilo.textoPeq
                    visible: text !== ""; color: raiz.flujo && raiz.flujo.supplementaryIsError ? Paleta.error : Paleta.suave
                    text: raiz.flujo && raiz.flujo.failed ? "Contraseña incorrecta. Prueba otra vez." : raiz.flujo ? (raiz.flujo.supplementaryMessage || "") : "" }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: Teclado.bloqMayus
                    text: "󰘲 Bloq Mayús activado"; color: Paleta.secundario; font.pixelSize: Estilo.textoPeq }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                    Boton { texto: "Cancelar"; implicitWidth: 120; onPulsado: raiz.cancelar() }
                    Boton { texto: "Autorizar"; activo: true; implicitWidth: 120; onPulsado: raiz.enviar() }
                }
            }
        }
    }
    function enviar() { if (flujo && flujo.isResponseRequired) { flujo.submit(clave.text); clave.text = "" } }
    function cancelar() { if (flujo) flujo.cancelAuthenticationRequest() }
}
