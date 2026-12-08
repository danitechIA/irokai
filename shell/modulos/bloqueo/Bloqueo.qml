import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"

// Pantalla de bloqueo segura (ext-session-lock): si Irokai Shell se cae, la sesión sigue bloqueada.
// El estado (contraseña, error) está en Sesion: lo comparten todas las pantallas.
WlSessionLock {
    locked: Sesion.bloqueada
    WlSessionLockSurface { id: sup; Pantalla_ { pantalla: sup.screen ? sup.screen.name : "" } }
}
