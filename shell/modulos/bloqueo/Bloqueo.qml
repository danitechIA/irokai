import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../nucleo"
import "../../servicios"

// Secure lock screen (ext-session-lock): if Irokai Shell crashes, the session stays locked.
// State (password, error) lives in Sesion and is shared by every display.
WlSessionLock {
    locked: Sesion.bloqueada
    WlSessionLockSurface { id: sup; Pantalla_ { pantalla: sup.screen ? sup.screen.name : "" } }
}
