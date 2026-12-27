import QtQuick
import Quickshell
import qs.core
import qs.services

// The time, written in jam from the spoon and leaning a little.
Item {
    id: root
    required property var t
    property bool iced: false      // on the crust it needs the cream under it by day too
    implicitWidth: time.width + half.width; implicitHeight: 404
    transformOrigin: Item.TopLeft
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -.07, 0, 28, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    Digits { id: time; t: root.t; day: Look.light && !root.iced; text: Settings.time(clock.date).split(" ")[0] }
    Big { id: half; t: root.t; x: time.width - 8; y: 60; width: text ? implicitWidth : 0; text: Settings.half(clock.date); color: root.t.dark.cream; style: Text.Outline; styleColor: root.t.dark.ink; font.pixelSize: 84 }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
