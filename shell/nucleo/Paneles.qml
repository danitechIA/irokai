pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which panel is open (one at a time) and the IPC command the CLI uses:
// qs -c irokai ipc call panel abrir|cerrar|alternar <name>
Singleton {
    id: raiz
    property string abierto: ""      // centro, fondos, lanzador, hoy, rueda, sesion, notificaciones, sistema, tiempo, reloj…
    property string argumento: ""    // e.g. the Centre tab

    // names that exist (each Cargador registers itself when created). Without this, "panel abrir whatever" left a phantom
    // panel "open": nothing on screen, but notifications stayed silent and the live wallpaper paused until the next panel
    property var conocidos: []
    function conocer(n) { if (conocidos.indexOf(n) < 0) conocidos = conocidos.concat([n]) }
    function existe(n) { return conocidos.length === 0 || conocidos.indexOf(n) >= 0 }
    function abrir(n, arg) { if (!existe(n)) { console.warn("panel desconocido:", n); return false } argumento = arg || ""; abierto = n; return true }
    function cerrar() { abierto = "" }
    // windows the click tests can walk through (servicios/PruebaUI.qml): "panel" (the open one), "barra", "dock"…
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
