import QtQuick
import Quickshell
import qs.core
import "skin.js" as Skin

// The time as an impact: heavy numerals with an edge, so that they stand in front of whatever is drawn behind.
Item {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property int size: 196
    implicitWidth: Math.ceil(numerals.width) + 16      // and the edge around them
    implicitHeight: size
    transformOrigin: Item.TopLeft

    Row {
        id: numerals
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
            model: [Qt.formatTime(clock.date, "hh"), ":", Qt.formatTime(clock.date, "mm")]
            Inked {
                required property string modelData
                s: root.s
                size: root.size
                text: modelData
                fill: modelData === ":" ? root.s.accText : root.s.fg
                ink: root.s.card
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
