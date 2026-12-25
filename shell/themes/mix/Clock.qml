import QtQuick
import Quickshell
import qs.core

// The time, large enough to stand on the red line.
Item {
    id: root
    required property var t
    implicitWidth: 312
    implicitHeight: 104
    transformOrigin: Item.TopLeft
    Mono {
        t: root.t
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: Qt.formatTime(clock.date, "hh:mm")
        color: (Look.light ? root.t.light : root.t.dark).fg
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        font { pixelSize: 104; bold: true; letterSpacing: -2.08 }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
