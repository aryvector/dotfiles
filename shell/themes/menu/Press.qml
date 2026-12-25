import QtQuick

// A leaning button. Filled when it is the one that counts.
Slant {
    id: root
    required property var t
    property string text
    property bool on: false
    property var ground: t.dark          // the colours of what it stands on
    property color edge: ground.fg
    signal clicked
    width: words.implicitWidth + 36
    height: 40
    Rectangle {
        anchors.fill: parent
        antialiasing: true
        color: root.on ? root.t.dark.acc : over.containsMouse ? root.ground.fg : "transparent"
        border { width: root.on || over.containsMouse ? 0 : 2; color: root.edge }
    }
    Mono {
        id: words
        t: root.t
        up: true
        anchors.centerIn: parent
        text: root.text
        color: root.on ? root.t.dark.bg : over.containsMouse ? root.ground.bg : root.ground.fg
        font.bold: root.on
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
