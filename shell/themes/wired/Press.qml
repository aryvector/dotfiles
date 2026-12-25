import QtQuick

// A button as wide as its place.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property bool on: false
    signal clicked
    width: words.implicitWidth + 32
    height: 40
    color: on ? c.acc : over.containsMouse ? c.ghost : c.bg
    border { width: 1; color: on || over.containsMouse ? c.acc : c.muted }
    Mono { id: words; t: root.t; anchors.centerIn: parent; text: root.text; color: root.on ? root.c.onAcc : root.c.fg; font.pixelSize: 14 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
