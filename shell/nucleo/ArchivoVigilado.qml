import QtQuick
import Quickshell
import Quickshell.Io

// A file two displays share (a note, a task list): what one writes, the other shows. A missing file isn't watched, so it is
// created empty first, never replacing one that has just appeared (both displays do this at the same time).
FileView {
    id: fv
    printErrors: false; atomicWrites: true; watchChanges: true
    onLoadFailed: (e) => {
        if (e !== FileViewError.FileNotFound || !path) return
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")"; set -C; : > "$1"', "sh", path]); nace.restart()
    }
    property Timer nace: Timer { interval: 500; onTriggered: fv.reload() }
}
