import QtQuick

// Four corners round the one thing that has the lock.
Item {
    id: root
    property color ink
    property real arm: 28
    property real thick: 3
    Repeater {
        model: 8
        Rectangle {
            required property int index
            readonly property bool flat: index % 2
            x: index & 2 ? root.width - width : 0
            y: index & 4 ? root.height - height : 0
            width: flat ? Math.min(root.arm, root.width / 2) : root.thick
            height: flat ? root.thick : Math.min(root.arm, root.height / 2)
            color: root.ink
        }
    }
}
