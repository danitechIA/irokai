import QtQuick

// Turns a small thing slowly (the cover in the bar) in 10 steps a second instead of one per screen frame. The bar is always on
// screen and each frame redraws all of it, blur included: a smooth animation cost ~9 % of a core for as long as music played.
// At this size a step moves the edge half a pixel, so it looks the same. It also carries on from where it was after a pause.
Timer {
    required property Item de
    property int vuelta: 12000      // ms per turn
    interval: 100; repeat: true
    onTriggered: de.rotation = (de.rotation + 360 * interval / vuelta) % 360
}
