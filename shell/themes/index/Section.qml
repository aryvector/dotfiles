import QtQuick

// The head of a section: "// name", what it counts, and a dashed line. With `link` the count can be pressed.
Item {
    id: root
    required property var s
    property string title
    property string count
    property bool lit: true         // the count in the accent
    property bool link: false
    property bool pages: false      // with arrows, for a calendar
    signal opened
    signal turned(int by)
    height: 30
    Mono { id: name; anchors { bottom: parent.bottom; bottomMargin: 10 } width: Math.min(implicitWidth, parent.width - much.width - (root.pages ? 96 : 20)); s: root.s; color: root.s.muted; font { pixelSize: 16; letterSpacing: 1.2 } text: "// " + root.title }
    Mono {
        id: much
        anchors { right: parent.right; rightMargin: root.pages ? 76 : 0; bottom: parent.bottom; bottomMargin: 10 }
        width: Math.min(implicitWidth, parent.width * 0.7)
        s: root.s
        color: root.lit ? root.s.accText : root.s.muted
        font { pixelSize: 16; letterSpacing: 1.2; underline: over.containsMouse }
        text: root.count + (root.link ? " →" : "")
        MouseArea { id: over; anchors { fill: parent; margins: -6 } enabled: root.link; hoverEnabled: enabled; onClicked: root.opened() }
    }
    Row {
        visible: root.pages
        anchors { right: parent.right; bottom: parent.bottom }
        Repeater {
            model: ["←", "→"]
            Mono {
                id: arrow
                required property string modelData
                required property int index
                width: 34; height: 38
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                s: root.s
                color: near.containsMouse ? root.s.accText : root.s.fg
                font.pixelSize: 20
                text: modelData
                MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: root.turned(arrow.index ? 1 : -1) }
            }
        }
    }
    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.muted }
}
