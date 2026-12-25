import QtQuick

// The head of a list: what it is, and what about it can be said or done.
Item {
    id: root
    required property var s
    property string title
    property string count
    property bool link: false
    signal opened
    height: 44
    Mono { anchors { bottom: parent.bottom; bottomMargin: 8 } s: root.s; font { pixelSize: 16; bold: true } text: "// " + root.title }
    Mono {
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
        s: root.s
        color: over.containsMouse ? root.s.accText : root.s.muted
        font { pixelSize: 16; bold: root.link }
        text: root.count + (root.link ? " ›" : "")
        MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: root.link; hoverEnabled: enabled; onClicked: root.opened() }
    }
}
