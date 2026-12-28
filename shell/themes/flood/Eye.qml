import QtQuick
import "cut.js" as Shapes

// The ringed eye, `r` pixels to its rim. Open while `on`; shut it is one bent line.
Item {
    id: root
    required property var c
    property real r: 26
    property bool on: true
    property int count: 3
    property int seed: 1
    property bool socket: false       // a black rim, for a place that is not black
    property color lid: c.lid
    implicitWidth: 2 * r; implicitHeight: 2 * r
    width: implicitWidth; height: implicitHeight
    Rectangle { visible: root.socket && root.on; anchors { fill: parent; margins: -4 } radius: width / 2; color: root.c.ink }
    Rectangle { visible: root.on; anchors.fill: parent; radius: width / 2; color: root.c.eye }
    Cut { visible: root.on; anchors.fill: parent; path: Shapes.rings(root.r, root.count, root.seed); ink: root.c.ink; thick: Math.max(2, root.r * 0.09) }
    Cut { visible: !root.on; anchors.fill: parent; path: `M${root.r * 0.2} ${root.r * 1.1}q${root.r * 0.8} ${root.r * 0.62} ${root.r * 1.6} 0`; ink: root.lid; thick: Math.max(3, root.r * 0.26) }
}
