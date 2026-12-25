import QtQuick
import Quickshell
import qs.core
import qs.services

// The counter of the tape: the hour and the minute, burnt in as tall as her face.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    implicitWidth: 868
    implicitHeight: 284
    transformOrigin: Item.TopLeft
    readonly property real start: counter.x      // where the digits begin
    Counter { id: counter; x: (parent.width - width) / 2; t: root.t; ink: root.c.ink; cut: root.c.cast; digits: [Settings.hour(clock.date), Qt.formatTime(clock.date, "mm")]; half: Settings.half(clock.date) }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
