import QtQuick

// The small line over a part of a page: "// sound", and at its end a fact or something to click.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 46
    Mono { t: root.t; y: 20; text: "// " + root.text; color: root.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
    Mono {
        t: root.t
        y: 20
        anchors.right: parent.right
        width: Math.min(implicitWidth, parent.width - 190)
        text: root.note + (root.opens ? " ›" : "")
        color: root.opens && !over.containsMouse ? root.c.fg : root.c.acc
        font { pixelSize: 16; underline: over.containsMouse }
        MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: root.opens; hoverEnabled: enabled; onClicked: root.clicked() }
    }
}
