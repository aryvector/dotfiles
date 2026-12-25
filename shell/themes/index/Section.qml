import QtQuick

// The head of a section: "// name", what it counts, and a dashed line. With `link` the count can be pressed.
Item {
    id: root
    required property var s
    property string title
    property string count
    property bool lit: true         // the count in the accent
    property bool link: false
    signal opened
    height: 30
    Mono { id: name; anchors { bottom: parent.bottom; bottomMargin: 10 } width: Math.min(implicitWidth, parent.width - much.width - 20); s: root.s; color: root.s.muted; font { pixelSize: 15; letterSpacing: 1.2 } text: "// " + root.title }
    Mono {
        id: much
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 10 }
        width: Math.min(implicitWidth, parent.width * 0.7)
        s: root.s
        color: root.lit ? root.s.accText : root.s.muted
        font { pixelSize: 15; letterSpacing: 1.2; underline: over.containsMouse }
        text: root.count + (root.link ? " →" : "")
        MouseArea { id: over; anchors { fill: parent; margins: -6 } enabled: root.link; hoverEnabled: enabled; onClicked: root.opened() }
    }
    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.muted }
}
