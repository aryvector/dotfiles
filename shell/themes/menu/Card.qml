import QtQuick

// A plate on the leaning sheet of the dashboard, with what it is about in its corner.
Item {
    id: root
    required property var t
    property string text
    property string note
    property bool on: false
    readonly property color ink: on ? t.now.black : t.now.fg
    readonly property color faint: on ? "#2f3d00" : t.now.muted
    default property alias content: inside.data
    Rectangle { anchors.fill: parent; antialiasing: true; color: root.on ? root.t.now.acc : root.t.now.bg; border { width: root.on ? 0 : 4; color: root.t.now.fg } }
    Mono { visible: root.text; t: root.t; up: true; x: 32; y: 22; text: "// " + root.text; color: root.faint; font.letterSpacing: 1.1 }
    Mono { visible: root.note; t: root.t; up: true; anchors { right: parent.right; rightMargin: 28 } y: 22; text: root.note; color: root.on ? root.faint : root.t.now.accText }
    Item { id: inside; anchors.fill: parent }
}
