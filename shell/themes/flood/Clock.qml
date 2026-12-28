import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// The hour, cut out of something black: the light behind it shines through. On this desktop the black is the figure of the
// picture; anywhere else it brings a black sheet of its own. `flat`: only the numbers, in one colour.
Item {
    id: root
    required property var t
    readonly property var c: t.dark
    property bool own: true               // a sheet of its own
    property bool flat: false
    property color dye: c.sky             // of the flat ones; not "ink", which is read-only in the clocks of other themes
    property color core: c.core           // the light behind it
    property real wide: 726               // the room for the numbers
    property real high: 234
    readonly property real em: Math.min(wide / 3.24, high * 0.97)
    readonly property string hours: String(Settings.hour(clock.date))
    readonly property string all: hours + Qt.formatTime(clock.date, "mm")
    readonly property real begin: (wide - (all.length * 0.755 + 0.18) * em) / 2
    implicitWidth: wide + (own ? 120 : 0)
    implicitHeight: high + (own ? 100 : 0)
    transformOrigin: Item.TopLeft

    Sheet { visible: root.own; anchors { fill: parent; margins: 6 } fill: root.c.ink; off: 5; seed: 4 }
    Item {
        id: numbers
        x: root.own ? 60 : 0; y: root.own ? 50 : 0
        width: root.wide; height: root.high
        visible: root.flat
        layer.enabled: !root.flat
        Repeater {
            model: root.all.length
            Text {
                id: digit
                required property int index
                readonly property int from: index + 4 - root.all.length      // 0 to 3, "7:05" begins with the second
                x: root.begin + (index * 0.755 + (index < root.hours.length ? 0 : 0.18)) * root.em
                y: (root.high - height) / 2 + [0.04, -0.05, 0.03, -0.05][from] * root.em
                width: 0.755 * root.em
                horizontalAlignment: Text.AlignHCenter
                text: root.all[index]
                color: root.dye
                font { family: root.t.fonts.display; pixelSize: Math.max(1, Math.round(root.em)) }
                TextMetrics { id: black; font: digit.font; text: digit.text }
                // A wide one, such as 5 or 8, gets narrower than the rest: else it touches the next. The same in Digits.qml.
                transform: [Scale { origin { x: 0.377 * root.em; y: height / 2 } xScale: Math.min(0.92, 0.7 * root.em / Math.max(1, black.tightBoundingRect.width)); yScale: from % 2 ? 1.16 : 1.06 }, Rotation { origin { x: 0.377 * root.em; y: height / 2 } angle: [-3, 2, -2, 3][from] }]
            }
        }
    }
    Item {
        id: light
        anchors.fill: numbers
        visible: false
        layer.enabled: !root.flat
        Rectangle { anchors.fill: parent; color: Qt.lighter(root.core, 1.16) }
        Grain { anchors.fill: parent; much: 0.5 }
    }
    MultiEffect { visible: !root.flat; anchors.fill: numbers; source: light; maskEnabled: true; maskSource: numbers; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    Big {
        visible: text
        t: root.t
        // Under the last number, or beside it where the day stands under them.
        x: numbers.x + root.begin + (root.flat ? (root.all.length * 0.755 + 0.18) * root.em + 6 : (root.all.length * 0.755 - 0.32) * root.em - width); y: numbers.y + root.high * (root.flat ? 0.6 : 0.98)
        size: Math.max(24, Math.round(root.em * 0.2))
        text: Settings.half(clock.date)
        color: root.flat ? root.dye : Qt.lighter(root.core, 1.16)
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }
}
