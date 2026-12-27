import QtQuick

// The name tag on her text box: who speaks, and up to three hearts.
Item {
    id: root
    required property var c
    property string text
    property real hearts: -1       // 0 to 1, -1 for none
    property real most: 560
    readonly property int size: Math.max(72, Math.min(312, 24 * Math.ceil((name.width / 2 + (hearts < 0 ? 0 : 62) + 44) / 24)))
    width: 2 * size; height: 52
    Art { name: "tag" + root.size; paper: true; x: -4; y: -16 }
    Hand { id: name; x: 36; y: -2; width: Math.min(implicitWidth, root.most - 88 - (root.hearts < 0 ? 0 : 124)); text: root.text; color: root.c.litFg }
    Hearts { visible: root.hearts >= 0; x: 48 + name.width; y: -4; count: 3; size: 15; value: root.hearts; on: "lit"; paper: true }
}
