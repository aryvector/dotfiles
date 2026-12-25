import QtQuick

// So many cells of a row are lit.
Row {
    id: root
    property var c
    property int count: 20
    property real value: 0                  // 0 to 1
    property bool off: false
    property real wide: 14
    property real tall: 18
    property bool tape: false               // on tape and not on the wound
    property color shade: tape || c.cut !== "#000000" ? "transparent" : c.cut
    spacing: 3
    Repeater {
        model: root.count
        Item {
            required property int index
            readonly property bool on: index < Math.round(root.count * root.value)
            width: root.wide; height: root.tall
            Rectangle { visible: parent.on; x: 2; y: 2; width: parent.width; height: parent.height; color: root.shade }
            Rectangle { anchors.fill: parent; color: parent.on ? root.tape ? root.c.onTape : root.c.ink : root.tape ? root.c.rim : root.c.cut; opacity: parent.on ? root.off ? 0.55 : 1 : root.tape ? 1 : 0.45 }
        }
    }
}
