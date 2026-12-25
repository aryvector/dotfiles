import QtQuick
import Quickshell
import qs.core

Text {
    required property var t
    transformOrigin: Item.TopLeft
    text: Qt.formatTime(clock.date, "hh:mm")
    color: Look.light ? t.light.fg : t.dark.acc
    font { family: t.fonts.mono; pixelSize: 200 }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
