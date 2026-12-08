pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Qué panel está abierto (solo uno a la vez) y la orden IPC que usa el CLI:
//   qs -c irokai ipc call panel abrir|cerrar|alternar <nombre>
Singleton {
    id: raiz
    property string abierto: ""      // centro, fondos, lanzador, hoy, rueda, sesion, notificaciones, sistema, tiempo, reloj…
    property string argumento: ""    // p. ej. la pestaña del Centro

    // nombres que existen (cada Cargador se apunta al crearse). Antes «panel abrir loquesea» dejaba «abierto» con un panel
    // fantasma: nada en pantalla, pero los avisos se callaban y el fondo vivo se paraba hasta el siguiente panel (auditoría de robustez)
    property var conocidos: []
    function conocer(n) { if (conocidos.indexOf(n) < 0) conocidos = conocidos.concat([n]) }
    function existe(n) { return conocidos.length === 0 || conocidos.indexOf(n) >= 0 }
    function abrir(n, arg) { if (!existe(n)) { console.warn("panel desconocido:", n); return false } argumento = arg || ""; abierto = n; return true }
    function cerrar() { abierto = "" }
    // ventanas que se pueden recorrer en las pruebas de clics (servicios/PruebaUI.qml): «panel» (el abierto), «barra», «dock»…
    property var superficies: ({})
    function registrar(nombre, ventana) { const s = Object.assign({}, superficies); s[nombre] = (s[nombre] || []).filter(v => v !== ventana).concat([ventana]); superficies = s }
    function quitarRegistro(nombre, ventana) { const s = Object.assign({}, superficies); s[nombre] = (s[nombre] || []).filter(v => v !== ventana); superficies = s }
    function alternar(n, arg) { if (abierto === n && !(arg && arg !== argumento)) { cerrar(); return true } return abrir(n, arg) }

    IpcHandler {
        target: "panel"
        function abrir(n: string, arg: string): string { return raiz.abrir(n, arg) ? "" : "error: no existe el panel " + n }
        function cerrar(): void { raiz.cerrar() }
        function alternar(n: string, arg: string): string { return raiz.alternar(n, arg) ? "" : "error: no existe el panel " + n }
        function lista(): string { return raiz.conocidos.join(" ") }
        function estado(): string { return raiz.abierto }
    }
}
