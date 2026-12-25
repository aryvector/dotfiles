import QtQuick

// The edge of what hangs loose: dashed all round.
Item {
    id: root
    property color color
    Dashes { width: parent.width; height: 1; color: root.color }
    Dashes { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.color }
    Dashes { width: 1; height: parent.height; color: root.color }
    Dashes { anchors.right: parent.right; width: 1; height: parent.height; color: root.color }
}
