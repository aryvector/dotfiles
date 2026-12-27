import QtQuick

// The heading of a part of a list, and at its end a fact or something to press.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 50
    Big { t: root.t; y: 14; text: root.text; color: root.c.accText; font.pixelSize: 23 }
    Word {
        t: root.t
        y: 18
        anchors.right: parent.right
        width: Math.min(implicitWidth, parent.width - 170)
        text: root.note
        color: root.opens ? root.c.fg : root.c.muted
        font { pixelSize: 17; underline: root.opens }
        MouseArea { id: over; anchors { fill: parent; margins: -9 } enabled: root.opens; hoverEnabled: enabled; onClicked: root.clicked() }
    }
}
