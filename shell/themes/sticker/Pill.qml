import QtQuick

// A round label. With `button` it can be pressed. `tone` is the colour of one that is on: chartreuse, or pink for what
// floats and what is urgent.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property bool on: false
    property bool button: false
    property color tone: c.acc
    property color line: c.edge    // of one that is off, and its letters
    property color letters: c.fg
    property real size: 14
    property real most: 400
    signal clicked
    signal more
    readonly property alias hovered: over.containsMouse
    implicitWidth: name.width + 34
    implicitHeight: 34

    // One that is on wears the edge of a sticker: ink, then the line around it.
    Rectangle { visible: root.on; anchors { fill: parent; margins: -3 } radius: height / 2; color: root.c.edge }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? root.tone : over.containsMouse ? root.c.raised : root.c.card
        border { width: 3; color: root.on ? root.c.ink : root.line }
    }
    Mono {
        id: name
        t: root.t
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.most)
        text: root.text
        color: root.on ? root.c.ink : root.letters
        font { pixelSize: root.size; bold: true; underline: over.containsMouse }
    }
    MouseArea { id: over; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
