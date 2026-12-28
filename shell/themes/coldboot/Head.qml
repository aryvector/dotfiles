import QtQuick

// The name of a group, how it stands at the other end, and a line under both. `opens`: something is behind it.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string more
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 44
    Mono { id: name; t: root.t; bold: true; y: 2; text: root.text; color: root.c.fg }
    Mono { id: says; t: root.t; anchors.right: parent.right; y: 2; width: Math.min(implicitWidth, root.width - name.width - 20 - (root.opens ? 24 : 0)); anchors.rightMargin: root.opens ? 24 : 0; text: root.more; color: over.containsMouse ? root.c.fg : root.c.muted }
    Sign { visible: root.opens; anchors.right: parent.right; y: 14; name: "arr"; ink: over.containsMouse ? root.c.fg : root.c.muted }
    MouseArea { id: over; enabled: root.opens; anchors { right: parent.right; left: name.right; leftMargin: 20 } height: 40; hoverEnabled: true; onClicked: root.clicked() }
    Rectangle { y: 38; width: parent.width; height: 2; color: root.c.line }
}
