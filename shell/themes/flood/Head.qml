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
    height: 58
    Big { id: name; t: root.t; y: 2; size: 32; text: root.text; color: root.c.fg }
    Say { t: root.t; anchors { right: parent.right; rightMargin: root.opens ? 32 : 0; baseline: name.baseline } size: 24; width: Math.min(implicitWidth, root.width - name.width - 20 - anchors.rightMargin); text: root.more; color: over.containsMouse ? root.c.fg : root.c.muted }
    Sign { visible: root.opens; anchors.right: parent.right; y: 15; size: 26; thick: 3.4; name: "right"; ink: over.containsMouse ? root.c.fg : root.c.muted }
    MouseArea { id: over; enabled: root.opens; anchors { right: parent.right; left: name.right; leftMargin: 20 } height: 50; hoverEnabled: true; onClicked: root.clicked() }
    Sheet { y: 49; width: parent.width; height: 4; off: 0.8; seed: 2; fill: root.c.line }
}
