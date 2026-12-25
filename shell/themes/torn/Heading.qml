import QtQuick

// What a group is about on the left, what it is right now on the right. Clicked, when there is something to open.
Item {
    id: root
    required property var t
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 44
    Dot { t: root.t; anchors.bottom: parent.bottom; height: 38; text: root.text; color: root.t.dark.muted; cast: root.t.dark.cast }
    Dot {
        id: said
        t: root.t
        anchors { right: parent.right; bottom: parent.bottom }
        width: Math.min(implicitWidth, root.width - 190); height: 38
        text: root.note + (root.opens ? " ▸" : "")
        color: root.t.dark.fg; cast: root.t.dark.cast
        Rectangle { visible: over.containsMouse; anchors.bottom: parent.bottom; width: parent.width; height: 3; color: root.t.dark.fg }
        MouseArea { id: over; anchors.fill: parent; anchors.leftMargin: -8; enabled: root.opens; hoverEnabled: true; onClicked: root.clicked() }
    }
}
