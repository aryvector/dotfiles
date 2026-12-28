import QtQuick

// A key of ice: raised, or pressed in while it is `on`.
Rectangle {
    id: root
    required property var c
    property bool on: false
    property bool hot: false      // the pointer is on it
    color: on ? c.btnIn : hot ? c.ghost : c.btn
    border { width: 2; color: c.edge }
    Rectangle { visible: root.on; x: 2; y: 2; width: root.width - 4; height: 4; color: root.c.btnInDark }
    Rectangle { visible: root.on; x: 2; y: 2; width: 4; height: root.height - 4; color: root.c.btnInDark }
    Rectangle { visible: !root.on; x: 2; y: root.height - 6; width: root.width - 4; height: 4; color: root.c.btnDark }
    Rectangle { visible: !root.on; x: root.width - 6; y: 2; width: 4; height: root.height - 4; color: root.c.btnDark }
}
