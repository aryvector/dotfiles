import QtQuick

// The small line over a part of a list: "// your devices", and at its end a fact or something to press.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 42
    Mono { t: root.t; y: 16; text: "// " + root.text; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
    Mono {
        t: root.t
        y: 16
        anchors.right: parent.right
        width: Math.min(implicitWidth, parent.width - 150)
        text: root.note + (root.opens ? " ›" : "")
        color: root.opens && !over.containsMouse ? root.c.fg : root.c.accText
        font { pixelSize: 14; bold: true; underline: over.containsMouse }
        MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: root.opens; hoverEnabled: enabled; onClicked: root.clicked() }
    }
}
