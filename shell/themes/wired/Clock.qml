import QtQuick
import Quickshell
import qs.core
import qs.services

// The time in figures of 16 dots, with a colon that is lit. Its "pm", with a clock of 12 hours, stands small behind it.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    implicitWidth: 640 + (half.text ? 80 : 0)
    implicitHeight: 240
    transformOrigin: Item.TopLeft
    component Figures: Dot { t: root.t; y: -8; height: 256; verticalAlignment: Text.AlignVCenter; color: root.c.fg; font.pixelSize: 256 }
    Row {
        id: figures
        Figures { text: Settings.hour(clock.date) }
        Figures { text: ":"; color: root.c.acc }
        Figures { text: Qt.formatTime(clock.date, "mm") }
    }
    Dot { id: half; t: root.t; anchors { left: figures.right; leftMargin: 8 } y: 150; text: Settings.half(clock.date); color: root.c.acc; font.pixelSize: 48 }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
