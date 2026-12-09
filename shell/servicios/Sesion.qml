pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Pam
import "../nucleo"

// Locking, idle (lock → screen off → suspend) and session actions
Singleton {
    id: raiz
    property bool bloqueada: false
    // Hooks for Irokai's sounds, notices and power mode
    function evento(e) { if (!dev) Quickshell.execDetached([Irokai.bin, "_evento", e]) }   // (a test copy plays no sounds and doesn't change power settings)
    onBloqueadaChanged: evento(bloqueada ? "bloquear" : "desbloquear")
    readonly property bool enBateria: UPower.onBattery
    onEnBateriaChanged: evento(enBateria ? "desenchufar" : "enchufar")
    readonly property int bateria: UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? Math.round(UPower.displayDevice.percentage * 100) : -1
    onBateriaChanged: if (bateria >= 0) evento("bateria-cambio")
    function bloquear() { error = ""; comprobando = false; bloqueada = true; marca.setText("1") }
    function desbloquear() { bloqueada = false; Quickshell.execDetached(["rm", "-f", marca.path]) }
    // If the desktop restarts (crash, update) while the screen is locked, it locks again on startup
    // (on load, not in Component.onCompleted: the file might not have been read yet and the desktop came back unlocked)
    // The marker belongs to THIS Hyprland session. A single machine-wide marker meant a test desktop (nested
    // Hyprland) closed while locked left it behind and locked the real desktop on its next restart
    FileView { id: marca; path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/irokai-bloqueada-" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "sin-hyprland")
        printErrors: false; blockLoading: true
        onLoaded: if (!raiz.bloqueada && text().trim() === "1" && !Quickshell.env("IROKAI_DEV")) raiz.bloquear() }   // (a test copy doesn't lock)
    // Lock screen password (PAM). State shared by every locked display
    property string error: ""
    property bool comprobando: false
    property string _pendiente: ""
    function probar(clave) { if (comprobando || !clave) return; comprobando = true; error = ""; _aviso = ""; _pendiente = clave; pam.start() }
    // what PAM says without asking anything (e.g. faillock: "account locked… 10 minutes left"). Ignoring it showed
    // "Contraseña incorrecta" even with the right password, with no hint that you had to wait
    property string _aviso: ""
    function explicar(m) {
        const t = (m || "").trim(); if (!t) return ""
        const min = /(\d+)\s*min/i.exec(t)
        if (/lock|bloque/i.test(t)) return "Demasiados intentos: espera " + (min ? min[1] + (min[1] === "1" ? " minuto" : " minutos") : "unos minutos")
        return ""      // (other messages, like a fingerprint reader's "place your finger", don't change the text)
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

    // with music playing (and the setting on) it doesn't lock, turn the screen off or suspend
    // a test copy (IROKAI_DEV=1) doesn't lock, turn screens off or suspend: that's the real desktop's job
    readonly property bool dev: !!Quickshell.env("IROKAI_DEV")
    readonly property bool sonando: Ajustes.a.reposoMusica && Musica.actual !== null && Musica.actual.isPlaying
    // "Lock only with an empty desktop" (BLOQUEO_VACIO in irokai.conf): with windows on a visible workspace the
    // idle lock and screen-off don't happen (you're reading or watching something). With the session already locked
    // the screen always turns off.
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
    // Lock before suspending (laptop lid, menu…), via logind
    Process {
        running: !raiz.dev
        command: ["setpriv", "--pdeathsig", "TERM", "dbus-monitor", "--system", "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]   // (dies with the desktop)
        stdout: SplitParser { onRead: (l) => { if (l.indexOf("boolean true") >= 0) raiz.bloquear() } }
    }
    IpcHandler {
        target: "sesion"
        function bloquear(): void { raiz.bloquear() }
        function estado(): string { return raiz.bloqueada ? "bloqueada" : "abierta" }
    }
}
