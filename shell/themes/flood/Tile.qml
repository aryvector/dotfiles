import QtQuick

// A switch as a coloured card, one of t.tints for each: light falls on it while it is on.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property bool on: false
    property bool usable: true
    property color tint: t.tints[0]
    property real turn: 0
    signal clicked
    signal more                       // the right button, for what is behind it
    readonly property color word: on ? "#0d0304" : c.muted
    implicitWidth: 142; implicitHeight: 112
    rotation: turn
    opacity: usable ? 1 : 0.45
    Sheet { anchors.fill: parent; seed: Math.round(root.turn * 7) + 20; fill: root.on ? root.tint : root.c.ghost; ink: root.c.acc; thick: over.containsMouse ? 4 : 0 }
    // A light in the middle of the card.
    Rectangle { visible: root.on; anchors { horizontalCenter: parent.horizontalCenter } y: 2; width: 84; height: 84; radius: 42; color: "#ffffff"; opacity: 0.24 }
    Column {
        anchors.centerIn: parent
        width: parent.width - 12
        spacing: 6
        Sign { anchors.horizontalCenter: parent.horizontalCenter; name: root.sign; ink: root.word; size: 42; thick: 2.6 }
        Say { t: root.t; size: 22; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.text; color: root.word }
    }
    MouseArea { id: over; anchors.fill: parent; enabled: root.usable; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
