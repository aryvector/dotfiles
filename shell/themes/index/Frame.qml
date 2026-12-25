import QtQuick

// A window of the shell: a heavy line, a strip with a breadcrumb, and a mat of the page around it instead of a shadow.
// The mat is ten units outside of it, so leave room for that.
Rectangle {
    id: root
    required property var s
    property var crumbs: []
    property string note
    property bool closes: false
    signal closed
    readonly property int head: 40
    default property alias content: inside.data
    color: s.card
    border { width: 2; color: s.fg }
    Rectangle { z: -1; anchors { fill: parent; margins: -10 } color: root.s.bg }
    Rectangle {
        x: 2; y: 2
        width: parent.width - 4; height: 36
        color: root.s.strip
        Crumbs { x: 12; anchors.verticalCenter: parent.verticalCenter; s: root.s; parts: root.crumbs; most: parent.width - right.width - 40 }
        Row {
            id: right
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 16
            Mono { s: root.s; color: root.s.accText; font.pixelSize: 15; text: root.note }
            Mono {
                visible: root.closes
                s: root.s
                color: over.containsMouse ? root.s.accText : root.s.muted
                font.pixelSize: 15
                text: "×"
                MouseArea { id: over; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: root.closed() }
            }
        }
    }
    Rectangle { x: 2; y: 38; width: parent.width - 4; height: 2; color: root.s.fg }
    Item { id: inside; x: 2; y: root.head; width: parent.width - 4; height: parent.height - root.head - 2 }
}
