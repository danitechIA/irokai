import QtQuick

// The song's progress bar, the part you touch: click or drag to where you want to hear. While dragging, «avance» and
// «segundos» follow the pointer, and the player gets ONE jump on release (every move used to be a jump)
MouseArea {
    id: zona
    property var p: null                 // the MPRIS player
    property real enMano: -1             // 0-1 while dragging, -1 otherwise
    readonly property real largo: p && p.length > 0 ? p.length : 0
    readonly property real avance: enMano >= 0 ? enMano : largo > 0 ? Math.max(0, Math.min(1, p.position / largo)) : 0
    readonly property real segundos: enMano >= 0 ? enMano * largo : p ? p.position : 0
    function llevar(x) { enMano = Math.max(0, Math.min(1, x / width)) }
    enabled: !!p && p.canSeek && largo > 0
    preventStealing: true
    cursorShape: Qt.PointingHandCursor
    onPressed: (m) => llevar(m.x)
    onPositionChanged: (m) => { if (pressed) llevar(m.x) }
    onReleased: { if (p && enMano >= 0) p.position = Math.min(enMano * largo, Math.max(0, largo - 1)); enMano = -1 }     // (the very end would skip the song)
    onCanceled: enMano = -1
}
