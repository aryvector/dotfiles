import QtQuick

// One line of the settings: a name, how it stands, and a heart that is filled while it is on. ">" or a right click opens what is
// behind it.
Item {
    id: root
    required property var t
    required property var c
    property string name
    property string detail
    property bool on: false
    property bool switches: true
    property bool opens: false
    signal clicked
    signal more
    width: parent?.width ?? 0
    height: 40
    Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } color: root.c.ghost }
    Mono { id: label; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: root.name; color: root.c.fg }
    Mono {
        t: root.t
        anchors { right: root.switches ? box.left : parent.right; rightMargin: root.switches ? 10 : 0; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, root.width - label.width - (root.switches ? 60 : 16))
        text: root.detail + (root.opens ? " >" : "")
        color: mark.containsMouse ? root.c.fg : root.c.muted
    }
    Hearts { id: box; visible: root.switches; anchors { right: parent.right; verticalCenter: parent.verticalCenter } count: 1; size: 13; value: root.on ? 1 : 0; on: root.c.onLit ? "lit" : "" }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : root.clicked()
    }
    MouseArea { id: mark; visible: root.opens; anchors { right: root.switches ? box.left : parent.right; rightMargin: root.switches ? 4 : 0 } width: 150; height: parent.height; hoverEnabled: true; onClicked: root.more() }
}
