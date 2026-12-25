import QtQuick

Item {
    property color color: "#3a3a3a"
    height: 1
    clip: true
    Row { spacing: 3; Repeater { model: Math.ceil(parent.parent.width / 6); Rectangle { width: 3; height: 1; color: parent.parent.color } } }
}
