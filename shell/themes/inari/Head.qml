import QtQuick

// The name of a group, how it stands at the other end, and a line under both. `opens`: something is behind it.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property string more
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 58
    Sign { id: mark; visible: root.sign; y: 12; size: 28; name: root.sign; ink: root.c.fg }
    Big { id: name; t: root.t; x: root.sign ? 42 : 0; y: 4; size: 38; text: root.text; color: root.c.hot }
    Say { t: root.t; anchors { right: parent.right; rightMargin: root.opens ? 30 : 0; baseline: name.baseline } size: 24; width: Math.min(implicitWidth, root.width - name.x - name.width - 20 - anchors.rightMargin); text: root.more; color: over.containsMouse ? root.c.fg : root.c.muted }
    Sign { visible: root.opens; anchors.right: parent.right; y: 19; size: 20; name: "right"; ink: over.containsMouse ? root.c.acc : root.c.muted }
    MouseArea { id: over; enabled: root.opens; anchors { right: parent.right; left: name.right; leftMargin: 20 } height: 50; hoverEnabled: true; onClicked: root.clicked() }
}
