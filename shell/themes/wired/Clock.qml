import QtQuick
import Quickshell
import qs.core

// The time in figures of 16 dots, with a colon that is lit.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    implicitWidth: 640
    implicitHeight: 240
    transformOrigin: Item.TopLeft
    component Figures: Dot { t: root.t; y: -8; height: 256; verticalAlignment: Text.AlignVCenter; color: root.c.fg; font.pixelSize: 256 }
    Row {
        Figures { text: Qt.formatTime(clock.date, "hh") }
        Figures { text: ":"; color: root.c.acc }
        Figures { text: Qt.formatTime(clock.date, "mm") }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
