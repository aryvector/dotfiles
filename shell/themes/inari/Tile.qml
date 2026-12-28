import QtQuick

// A switch: a sign that stands on a red plate while it is on, and its word under it.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property bool on: false
    property bool usable: true
    signal clicked
    signal more                       // the right button, for what is behind it
    implicitWidth: 170; implicitHeight: 118
    opacity: usable ? 1 : 0.45
    Slab { visible: root.on || over.containsMouse; anchors.horizontalCenter: parent.horizontalCenter; width: 106; height: 78; lean: 16; lit: root.on; fill: root.on ? root.c.lit : root.c.ghost }
    Sign { anchors.horizontalCenter: parent.horizontalCenter; y: 14; size: 50; name: root.sign; ink: root.on ? root.c.litFg : root.c.fg; hole: root.on ? root.c.lit : root.c.bg; spot: root.on ? root.c.onLit : root.c.acc }
    Say { t: root.t; size: 23; y: 86; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.text; color: root.on ? root.c.fg : root.c.muted }
    MouseArea { id: over; anchors.fill: parent; enabled: root.usable; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
