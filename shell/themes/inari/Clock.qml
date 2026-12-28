import QtQuick
import Quickshell
import qs.services

// The hour in her writing, cut in two: hours over minutes. `flat`: in one line.
Item {
    id: root
    required property var t
    property color dye: t.dark.sky
    property bool flat: false
    property int size: flat ? 172 : 430
    implicitWidth: flat ? line.width * 1.16 : size * 1.21
    implicitHeight: size * (flat ? 1.1 : 1.8)
    transformOrigin: Item.TopLeft
    readonly property string hours: { const h = String(Settings.hour(clock.date)); return Settings.half(clock.date) || h.length > 1 ? h : "0" + h }
    readonly property string minutes: Qt.formatTime(clock.date, "mm")
    Sliced { id: line; visible: root.flat; x: root.size * 0.12; t: root.t; size: root.size; text: root.hours + ":" + root.minutes; ink: root.dye }
    Sliced { visible: !root.flat; x: root.size * 0.05; t: root.t; size: root.size; text: root.hours; ink: root.dye }
    Sliced { visible: !root.flat; x: root.size * 0.2; y: root.size * 0.795; t: root.t; size: root.size; text: root.minutes; ink: root.dye }
    Big { visible: text; t: root.t; x: root.size * 1.22; y: root.size * (root.flat ? 0.6 : 1.3); size: root.size * 0.16; text: Settings.half(clock.date); color: root.dye }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
