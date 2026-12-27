import QtQuick
import Quickshell
import qs.core
import qs.services

// The time, printed. On the desktop of another theme it brings a piece of its sheet along: the digits are as light as paper.
Item {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real rim: Themes.now.theme === t.id ? 0 : 34
    implicitWidth: digits.implicitWidth + 2 * rim; implicitHeight: digits.implicitHeight + 2 * rim
    transformOrigin: Item.TopLeft
    Rectangle { visible: root.rim > 0; anchors.fill: parent; color: root.c.sheet; Lift { visible: root.rim > 0; anchors { right: parent.right; bottom: parent.bottom } size: 120; ground: "transparent" } }
    Digits { id: digits; x: root.rim; y: root.rim; t: root.t; time: Settings.time(clock.date).split(" ")[0]; half: Settings.half(clock.date) }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
