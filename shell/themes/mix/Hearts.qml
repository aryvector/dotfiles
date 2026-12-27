import QtQuick
import qs.core

// A value from 0 to 1 in hearts that fill from below. `size` is one of 9, 11, 13, 15, 18, 27 and 34 of the pixels of art/.
Row {
    id: root
    property real value: 0
    property int count: 5
    property int size: 13
    property int gap: 3
    property string on: ""         // what they stand on: "" a panel, "on" the chosen line, "lit" something lit
    property bool paper: false     // a thing of hers, which is paper by day
    readonly property string kind: `heart${size}${paper && Look.light && on === "lit" ? "" : on}`
    spacing: 2 * gap - 8           // the pictures have two pixels of air on each side
    Repeater {
        model: root.count
        Item {
            id: heart
            required property int index
            readonly property real part: Math.max(0, Math.min(1, root.value * root.count - index))
            width: 2 * (root.size + 4); height: width
            y: root.size > 13 ? index % 2 * 2 : 0
            Art { name: root.kind + "-0"; paper: root.paper }
            Item {
                visible: heart.part > 0
                clip: true
                readonly property int cut: 2 * Math.round((1 - heart.part) * root.size + (heart.part < 1 ? 2 : 0))
                y: cut
                width: parent.width; height: parent.height - y
                Art { name: root.kind + "-1"; paper: root.paper; y: -parent.y }
            }
        }
    }
}
