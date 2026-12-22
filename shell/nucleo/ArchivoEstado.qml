import QtQuick
import Quickshell
import Quickshell.Io

// A one-word state file the Irokai CLI writes (~/.local/state/irokai/<nombre>) and the desktop follows live.
// A FileView whose file doesn't exist when it loads never notices it being created: on a fresh install the "Game mode" button
// stayed off until the next login. So a missing file is created here with its neutral value.
FileView {
    required property string nombre
    property string inicial: ""
    readonly property string valor: loaded ? text().trim() : ""
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/irokai/" + nombre
    watchChanges: true; printErrors: false
    onFileChanged: reload()
    onLoadFailed: (e) => { if (e === FileViewError.FileNotFound) { setText(inicial + "\n"); reload() } }
}
