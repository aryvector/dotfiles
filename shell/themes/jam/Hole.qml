import QtQuick

// A hole of a waffle with a drawing in it. With jam it is on.
Item {
    id: root
    required property var t
    required property var c
    property bool on: false
    property bool lit: false            // the pointer is on it
    property string sign
    readonly property real k: height / 134
    Rectangle {
        anchors.fill: parent
        radius: 22 * root.k
        color: root.lit ? root.c.holeEdge : "#a35a24"
        border { width: Math.max(2.5, 5 * root.k); color: root.c.line }
        Rectangle { anchors { fill: parent; margins: 9 * root.k } radius: 18 * root.k; color: "transparent"; border { width: Math.max(1, 4 * root.k); color: root.c.holeEdge } opacity: .7 }
        Rectangle { anchors { fill: parent; leftMargin: 20 * root.k; rightMargin: 20 * root.k; topMargin: 21 * root.k; bottomMargin: 21 * root.k } radius: 20 * root.k; color: root.c.hole }
    }
    Image { visible: root.on; anchors.centerIn: parent; width: 140 * root.k * Math.min(1, root.width / root.height / 1.18); height: 128 * root.k; source: root.t.dir + "art/dot.png"; mipmap: true }
    Sign { anchors.centerIn: parent; name: root.sign; size: Math.max(24, 44 * root.k); thick: 2.6; color: root.on ? "#fff3df" : root.c.onHole }
}
