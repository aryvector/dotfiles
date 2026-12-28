import QtQuick

// One line of the settings: an eye that is open while it is on, a name, how it stands. The arrow or a right click opens what is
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
    height: 54
    Sheet { visible: over.containsMouse || mark.containsMouse; anchors { fill: parent; leftMargin: -10; rightMargin: -10 } fill: root.c.ghost; seed: 4 }
    Check { visible: root.switches; c: root.c; anchors.verticalCenter: parent.verticalCenter; on: root.on }
    Say { id: label; t: root.t; x: root.switches ? 48 : 0; anchors.verticalCenter: parent.verticalCenter; text: root.name; color: root.c.fg }
    Say { t: root.t; size: 24; anchors { right: parent.right; rightMargin: root.opens ? 32 : 0; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, root.width - label.x - label.width - 16 - anchors.rightMargin); text: root.detail; color: root.c.muted }
    Sign { visible: root.opens; anchors { right: parent.right; verticalCenter: parent.verticalCenter } size: 26; thick: 3.4; name: "right"; ink: mark.containsMouse ? root.c.fg : root.c.muted }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : root.clicked()
    }
    MouseArea { id: mark; visible: root.opens; anchors.right: parent.right; width: 170; height: parent.height; hoverEnabled: true; onClicked: root.more() }
}
