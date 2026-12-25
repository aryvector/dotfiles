import QtQuick

// "// sound" on the left, what it is about right now on the right. Clicked, when there is something to open.
Item {
    id: root
    required property var t
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 50
    Mono { t: root.t; anchors.bottom: parent.bottom; height: 34; text: "// " + root.text; color: root.t.dark.muted; font.pixelSize: 17 }
    Mono {
        id: said
        t: root.t
        anchors { right: parent.right; bottom: parent.bottom }
        width: Math.min(implicitWidth, root.width - 190); height: 34
        text: root.note + (root.opens ? " ›" : "")
        color: root.t.dark.fg
        font { pixelSize: 17; bold: true; underline: over.containsMouse }
        MouseArea { id: over; anchors.fill: parent; anchors.leftMargin: -8; enabled: root.opens; hoverEnabled: true; onClicked: root.clicked() }
    }
}
