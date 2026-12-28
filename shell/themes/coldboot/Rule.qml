import QtQuick

// The name of a part of a list, and at the other end how it stands. That can be a button.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string more
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 48
    Mono { id: name; t: root.t; bold: true; x: 4; y: 8; text: root.text; color: root.c.fg }
    Mono { visible: !root.opens; t: root.t; anchors { right: parent.right; rightMargin: 4 } y: 8; text: root.more; color: root.c.muted }
    Press { visible: root.opens; t: root.t; c: root.c; anchors.right: parent.right; height: 42; text: root.more; onClicked: root.clicked() }
}
