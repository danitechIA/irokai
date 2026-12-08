pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Pam
import "../nucleo"

// Bloqueo, inactividad (bloquear → apagar pantalla → suspender) y acciones de sesión
Singleton {
    id: raiz
    property bool bloqueada: false
    // Los «ganchos» que antes lanzaba Noctalia: sonidos, avisos y modo de energía de Irokai
    function evento(e) { if (!dev) Quickshell.execDetached([Irokai.bin, "_evento", e]) }   // (una copia de pruebas no lanza sonidos ni cambia la energía)
    onBloqueadaChanged: evento(bloqueada ? "bloquear" : "desbloquear")
    readonly property bool enBateria: UPower.onBattery
    onEnBateriaChanged: evento(enBateria ? "desenchufar" : "enchufar")
    readonly property int bateria: UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? Math.round(UPower.displayDevice.percentage * 100) : -1
    onBateriaChanged: if (bateria >= 0) evento("bateria-cambio")
    function bloquear() { error = ""; comprobando = false; bloqueada = true; marca.setText("1") }
    function desbloquear() { bloqueada = false; Quickshell.execDetached(["rm", "-f", marca.path]) }
    // Si el escritorio se reinicia (caída, actualización) con la pantalla bloqueada, se vuelve a bloquear al arrancar
    // (al cargarse, no en Component.onCompleted: ahí aún podía no estar leído y el escritorio volvía sin bloquear)
    // La marca es de ESTA sesión de Hyprland: antes era una sola para todo el equipo y un escritorio de pruebas (Hyprland
    // anidado) que se cerró bloqueado dejó la marca y bloqueó la pantalla del escritorio real al reiniciarlo (auditoría de robustez, 05/12/2026)
    FileView { id: marca; path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/irokai-bloqueada-" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "sin-hyprland")
        printErrors: false; blockLoading: true
        onLoaded: if (!raiz.bloqueada && text().trim() === "1" && !Quickshell.env("IROKAI_DEV")) raiz.bloquear() }   // (una copia de pruebas no bloquea)
    // Contraseña del bloqueo (PAM). Estado compartido por todas las pantallas bloqueadas
    property string error: ""
    property bool comprobando: false
    property string _pendiente: ""
    function probar(clave) { if (comprobando || !clave) return; comprobando = true; error = ""; _aviso = ""; _pendiente = clave; pam.start() }
    // lo que PAM dice sin pedir nada (p. ej. faillock: «la cuenta está bloqueada… quedan 10 minutos»). Antes se ignoraba y
    // ponía «Contraseña incorrecta» aunque escribieras la buena, sin saber que había que esperar
    property string _aviso: ""
    function explicar(m) {
        const t = (m || "").trim(); if (!t) return ""
        const min = /(\d+)\s*min/i.exec(t)
        if (/lock|bloque/i.test(t)) return "Demasiados intentos: espera " + (min ? min[1] + (min[1] === "1" ? " minuto" : " minutos") : "unos minutos")
        return ""      // (otros avisos, como «pon el dedo» del lector de huellas, no cambian el mensaje)
    }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: { if (responseRequired) respond(raiz._pendiente); else if (message) raiz._aviso = message }
        onCompleted: (r) => {
            raiz._pendiente = ""; raiz.comprobando = false
            if (r === PamResult.Success) raiz.desbloquear()
            else raiz.error = raiz.explicar(raiz._aviso) || (r === PamResult.MaxTries ? "Demasiados intentos" : "Contraseña incorrecta")
        }
        onError: (e) => { raiz._pendiente = ""; raiz.comprobando = false; raiz.error = "No se pudo comprobar" }
    }
    function apagar() { Quickshell.execDetached(["systemctl", "poweroff"]) }
    function reiniciar() { Quickshell.execDetached(["systemctl", "reboot"]) }
    function suspender() { bloquear(); Quickshell.execDetached(["sh", "-c", "sleep 0.6; systemctl suspend"]) }
    function salir() { evento("salir"); Quickshell.execDetached(["sh", "-c", "sleep 0.4; command -v uwsm >/dev/null && uwsm stop || " + Hypr.salirOrden()]) }

    // con música sonando (y el ajuste puesto) no se bloquea, ni se apaga la pantalla, ni se suspende
    // una copia de pruebas (IROKAI_DEV=1) no bloquea, ni apaga pantallas, ni suspende: eso es del escritorio de verdad
    readonly property bool dev: !!Quickshell.env("IROKAI_DEV")
    readonly property bool sonando: Ajustes.a.reposoMusica && Musica.actual !== null && Musica.actual.isPlaying
    // «Bloquear solo con el escritorio vacío» (BLOQUEO_VACIO en irokai.conf): con ventanas en algún escritorio a la vista
    // no se bloquea ni se apaga la pantalla por inactividad (estás leyendo o viendo algo). Con la sesión ya bloqueada la
    // pantalla se apaga siempre. Antes solo lo miraba «irokai bloquear» (Noctalia) y en Irokai 3 el interruptor no hacía nada.
    property bool soloVacio: false
    FileView { path: Quickshell.env("HOME") + "/.config/irokai/irokai.conf"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: raiz.soloVacio = /^BLOQUEO_VACIO="?si/m.test(text()) }
    function hayVentanasALaVista() {
        const activos = Hyprland.monitors.values.map(m => m.activeWorkspace ? m.activeWorkspace.id : null)
        return Hyprland.toplevels.values.some(t => t.workspace && activos.indexOf(t.workspace.id) >= 0)
    }
    function respetaVacio() { return soloVacio && !bloqueada && hayVentanasALaVista() }
    IdleMonitor {
        enabled: Ajustes.a.bloquearTras > 0 && !Pantalla.cafeina && !raiz.sonando && !raiz.dev
        timeout: Ajustes.a.bloquearTras * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !raiz.respetaVacio()) raiz.bloquear()
    }
    IdleMonitor {
        enabled: Ajustes.a.apagarTras > 0 && !Pantalla.cafeina && !raiz.sonando && !raiz.dev
        timeout: Ajustes.a.apagarTras * 60
        respectInhibitors: true
        onIsIdleChanged: { if (!isIdle) Hypr.pantallas(true); else if (!raiz.respetaVacio()) Hypr.pantallas(false) }
    }
    IdleMonitor {
        enabled: Ajustes.a.suspenderTras > 0 && !Pantalla.cafeina && !raiz.sonando && !raiz.dev
        timeout: Ajustes.a.suspenderTras * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) raiz.suspender()
    }
    // Bloquear antes de suspender (tapa del portátil, menú…), vía logind
    Process {
        running: !raiz.dev
        command: ["setpriv", "--pdeathsig", "TERM", "dbus-monitor", "--system", "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]   // (muere con el escritorio)
        stdout: SplitParser { onRead: (l) => { if (l.indexOf("boolean true") >= 0) raiz.bloquear() } }
    }
    IpcHandler {
        target: "sesion"
        function bloquear(): void { raiz.bloquear() }
        function estado(): string { return raiz.bloqueada ? "bloqueada" : "abierta" }
    }
}
