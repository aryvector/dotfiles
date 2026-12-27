import QtQuick

// A readout: a flat panel with two lit corners, a header and what stands under it.
Rectangle {
    id: root
    required property var k
    property alias title: title.text
    property string japanese
    property string note           // right side of the header
    property string strong         // the lit word in front of it
    property string lead           // and what stands before that
    property bool warn: false
    default property alias content: inside.data
    readonly property alias inside: inside

    color: k.c.panel
    border { width: 1; color: k.c.line }

    Repeater {
        model: 4
        Rectangle {
            required property int index
            readonly property bool far: index > 1
            x: far ? root.width - width : 0
            y: far ? root.height - height : 0
            width: index % 2 ? 14 : 2
            height: index % 2 ? 2 : 14
            color: root.warn ? root.k.c.warn : root.k.c.acc
        }
    }
    component Head: Mono { k: root.k; color: root.k.c.muted; font { pixelSize: 14; letterSpacing: 1.12 } }
    Head { id: title; x: 21; y: 16; width: Math.min(implicitWidth, root.width - 42) }
    Row {
        id: right
        anchors { right: parent.right; rightMargin: 21 }
        y: 16
        spacing: 8
        Jp { k: root.k; visible: text; text: root.japanese; color: root.warn ? root.k.c.warn : root.k.c.accText; anchors.verticalCenter: parent.verticalCenter }
        Head { visible: text; text: root.lead }
        Head { visible: text; text: root.strong; color: root.warn ? root.k.c.warn : root.k.c.accText }
        Head { visible: text; text: root.note; width: Math.min(implicitWidth, root.width - title.width - 70 - x) }
    }
    Dash { k: root.k; x: 21; y: 46; width: root.width - 42 }
    Item { id: inside; x: 21; y: 58; width: root.width - 42; height: root.height - y - 18 }
}
