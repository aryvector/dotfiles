import QtQuick
import Quickshell
import qs.core

// The time in large numerals with a hard shadow.
Tag {
    id: root
    ink: Look.light ? t.light.fg : t.dark.fg
    transformOrigin: Item.TopLeft
    text: Qt.formatTime(clock.date, "hh:mm")
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
