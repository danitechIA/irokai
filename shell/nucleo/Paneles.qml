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

    // The open right-click menu (dock, desktop), one at a time. The compositor closes a popup when you click on another program,
    // but not on the bar or the wallpaper: they are Irokai's too, so for it that click is still "inside". They call cerrarMenu().
    property var menu: null
    // Quick settings open with their volume and brightness sliders in sight: the floating indicator would say it twice
    property bool sinNiveles: false      // (they're on the Wi-Fi or Bluetooth list, which has no sliders)
    readonly property bool nivelesALaVista: abierto === "rapidos" && !(sinNiveles && (Ajustes.a.rapidosCara || "panel") === "panel")   // (the other faces have no such lists, and the mark could be left over)
    // What was behind the open panel, small and clean ({ pantalla, dueno, imagen }). Going straight from one panel to another
    // (the bar stays clickable) the second one would capture the first still on screen, and it stayed blurred behind.
    property var fotoLimpia: null
    function pedirFoto(pantalla) { const f = fotoLimpia; return f && f.pantalla === pantalla ? f.imagen : null }
    function soltarFoto(quien) { if (fotoLimpia && fotoLimpia.dueno === quien) fotoLimpia = null }
    property bool conTeclado: false     // walking a panel with the keyboard: buttons that only show under the mouse show too
    function abrirMenu(m) { if (menu !== m) cerrarMenu(); menu = m; m.visible = true }
    function cerrarMenu() { if (menu) menu.visible = false; menu = null }
    onAbiertoChanged: if (abierto !== "") cerrarMenu()

    // names that exist (each Cargador registers itself when created). Without this, "panel abrir whatever" left a phantom
    // panel "open": nothing on screen, but notifications stayed silent and the live wallpaper paused until the next panel
    property var conocidos: []
    function conocer(n) { if (conocidos.indexOf(n) < 0) conocidos = conocidos.concat([n]) }
    function existe(n) { return conocidos.length === 0 || conocidos.indexOf(n) >= 0 }
    // only the regular quick settings have the network, Bluetooth and sound views inside; with the other shapes they open in
    // their own panel (modulos/rapidos/Conexiones.qml) instead of being ignored
    readonly property var vistasRapidos: ["wifi", "bluetooth", "sonido"]
    function destino(n, arg) { return n === "rapidos" && vistasRapidos.indexOf(arg) >= 0 && (Ajustes.a.rapidosCara || "panel") !== "panel" ? "conexiones" : n }
    function abrir(n, arg) { n = destino(n, arg); if (!existe(n)) { console.warn("panel desconocido:", n); return false } argumento = arg || ""; abierto = n; return true }
    function cerrar() { abierto = "" }
    // windows the click tests can walk through (servicios/PruebaUI.qml): "panel" (the open one), "barra", "dock"…
    property var superficies: ({})
    function registrar(nombre, ventana) { const s = Object.assign({}, superficies); s[nombre] = (s[nombre] || []).filter(v => v !== ventana).concat([ventana]); superficies = s }
    function quitarRegistro(nombre, ventana) { const s = Object.assign({}, superficies); s[nombre] = (s[nombre] || []).filter(v => v !== ventana); superficies = s }
    function alternar(n, arg) { n = destino(n, arg); if (abierto === n && !(arg && arg !== argumento)) { cerrar(); return true } return abrir(n, arg) }

    IpcHandler {
        target: "panel"
        function abrir(n: string, arg: string): string { return raiz.abrir(n, arg) ? "" : "error: no existe el panel " + n }
        function cerrar(): void { raiz.cerrar() }
        function alternar(n: string, arg: string): string { return raiz.alternar(n, arg) ? "" : "error: no existe el panel " + n }
        function lista(): string { return raiz.conocidos.join(" ") }
        function estado(): string { return raiz.abierto }
    }
}
