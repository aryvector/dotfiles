import QtQuick

// How full something is, in blocks.
Rectangle {
    id: root
    required property var c
    property real value: 0
    property bool high: value > 0.9     // more than is good
    readonly property int count: Math.max(1, Math.floor((width - 6) / 10))
    height: 22
    color: c.card
    border { width: 2; color: c.edge }
    Row {
        x: 4; y: 4
        spacing: 2
        Repeater { model: Math.round(Math.max(0, Math.min(1, root.value || 0)) * root.count); Rectangle { width: 8; height: root.height - 8; color: root.high ? root.c.hot : root.c.acc } }
    }
}
