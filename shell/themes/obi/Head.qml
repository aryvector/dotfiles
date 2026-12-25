import QtQuick

// The small line over a part of a page: "// sound", and at its end a fact or something to click. With `turns` it has two
// arrows there, for a month.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool opens: false
    property bool turns: false
    signal clicked
    signal turned(int by)
    width: parent?.width ?? 0
    height: 46
    Mono { id: title; t: root.t; y: 20; text: "// " + root.text; color: root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
    Mono {
        t: root.t
        y: 20
        anchors { right: parent.right; rightMargin: root.turns ? 84 : 0 }
        width: Math.min(implicitWidth, parent.width - title.implicitWidth - 20 - anchors.rightMargin)
        text: root.note + (root.opens ? " ›" : "")
        color: root.opens && !over.containsMouse ? root.c.fg : root.c.acc
        font { pixelSize: 16; underline: over.containsMouse }
        MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: root.opens; hoverEnabled: enabled; onClicked: root.clicked() }
    }
    Row {
        visible: root.turns
        anchors { right: parent.right; rightMargin: -8 }
        y: 10
        Repeater {
            model: ["‹", "›"]
            Rectangle {
                id: arrow
                required property string modelData
                required property int index
                width: 40; height: 40
                color: turn.containsMouse ? root.c.fg : "transparent"
                Mono { t: root.t; anchors.centerIn: parent; text: arrow.modelData; color: turn.containsMouse ? root.c.bg : root.c.fg; font.pixelSize: 24 }
                MouseArea { id: turn; anchors.fill: parent; hoverEnabled: true; onClicked: root.turned(2 * arrow.index - 1) }
            }
        }
    }
}
