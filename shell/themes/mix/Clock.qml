import QtQuick
import Quickshell
import qs.core
import qs.services

// The time, large enough to stand on the red line. Its "pm", with a clock of 12 hours, is small and stands behind it.
Item {
    id: root
    required property var t
    readonly property color ink: (Look.light ? root.t.light : root.t.dark).fg
    implicitWidth: 312 + (half.text ? 56 : 0)
    implicitHeight: 104
    transformOrigin: Item.TopLeft
    Mono {
        t: root.t
        anchors { right: parent.left; rightMargin: -312; verticalCenter: parent.verticalCenter }
        text: Settings.hour(clock.date) + Qt.formatTime(clock.date, ":mm")
        color: root.ink
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        font { pixelSize: 104; bold: true; letterSpacing: -2.08 }
    }
    Mono { id: half; t: root.t; x: 324; y: 60; text: Settings.half(clock.date); color: root.ink; font { pixelSize: 26; bold: true } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
