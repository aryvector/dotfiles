import QtQuick
import "cut.js" as Shapes

// One flame, 0 to 1 high: how busy something is. Black outside, so that it stands on the picture and on paper too.
Item {
    id: root
    required property var c
    property real value: 0
    property bool high: value > 0.9   // more than is good: it burns in c.hot
    readonly property real tall: Math.max(0.16, Math.min(1, value || 0)) * height
    implicitWidth: 92; implicitHeight: 260
    Cut { x: root.width / 2; y: root.height; path: Shapes.flame(root.width, root.tall); fill: root.c.ink }
    Cut { x: root.width / 2; y: root.height; path: Shapes.flame(root.width * 0.6, root.tall * 0.64); fill: root.high ? "#e0190c" : root.c.eye }
}
