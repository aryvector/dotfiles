import QtQuick

// One line of a list to choose from: a name in Anton, what it is in small, chartreuse when it is the one in use.
Slant {
    id: root
    required property var t
    property string text
    property string note
    property bool on: false
    signal clicked
    readonly property bool lit: over.containsMouse && !on
    width: parent?.width ?? 0
    height: 48
    Rectangle { anchors.fill: parent; antialiasing: true; color: root.on ? root.t.now.acc : root.lit ? root.t.now.fg : root.t.now.card }
    Display {
        t: root.t
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 48 - about.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.text
        color: root.on ? root.t.now.black : root.lit ? root.t.now.bg : root.t.now.fg
        font.pixelSize: 24
    }
    Mono {
        id: about
        t: root.t; up: true
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        text: root.note
        color: root.on ? "#2f3d00" : root.lit ? root.t.now.bg : root.t.now.muted
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
