import QtQuick

// A window of cold boot. In use: stripes behind the title, a dark line around it, more snow. `hollow`: only the frame, for a real
// window that is in it (Frames.qml). What stands in it is a child; `inner` is the place for it.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property bool hollow: false
    property bool snow: true
    property bool shade: true
    property string title
    property bool under: false         // the first letter is the key of this window: a line under it
    // [sign, what it does], from left to right: "min", "max", "close"
    property var buttons: []
    property bool mark: true           // the flake at the left; `menu` when it is clicked
    signal menu
    signal held(var event)             // the title was pressed with the right button
    default property alias content: inside.data
    property alias inner: inside
    readonly property int rim: 8       // the frame around what is in it
    readonly property int head: 50      // and above it, with the title
    readonly property color line: active ? c.edge : c.edgeOff
    readonly property int free: width - 2 * 10 - (mark ? 40 : 0) - 36 * buttons.length

    // The shadow of a hollow one is only what stands out of it, as one sees through some windows.
    Shade { visible: root.shade && !root.hollow }
    Shade { visible: root.shade && root.hollow; x: root.width; width: 8; height: root.height }
    Shade { visible: root.shade && root.hollow; y: root.height; width: root.width - 8; height: 8 }

    Rectangle { visible: !root.hollow; anchors.fill: parent; color: root.c.bg }
    Rectangle { visible: root.hollow; x: 8; y: 8; width: root.width - 16; height: root.head - 8; color: root.c.bg }
    Rectangle { anchors { fill: parent; margins: 4 } color: "transparent"; border { width: 4; color: root.c.rim } }
    Rectangle { anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 2; color: root.c.rimHi } }
    Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: root.line } }
    // the corners are marked, as where a frame is taken hold of
    Repeater {
        model: root.width > 160 && root.height > 160 ? 8 : 0
        Rectangle {
            required property int index
            readonly property bool side: index > 3
            width: side ? 8 : 2; height: side ? 2 : 8
            x: side ? index % 2 ? root.width - 8 : 0 : index % 2 ? root.width - 50 : 48
            y: side ? index % 4 > 1 ? root.height - 50 : root.head : index % 4 > 1 ? root.height - 8 : 0
            color: root.line
        }
    }

    Item {
        id: bar
        x: 10; y: 10
        width: root.width - 20; height: root.head - 12
        clip: true
        Rectangle { anchors.fill: parent; visible: !root.active; color: root.c.pill }
        Image { anchors.fill: parent; visible: root.active; source: Qt.resolvedUrl(`art/stripes${root.c.night ? "-night" : ""}.png`); fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop; smooth: false }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: event => root.held(event) }
        component Box: Plate {
            id: box
            property string sign
            property bool ice: false
            signal clicked
            c: root.c
            y: 2; width: 34; height: 34
            border.color: root.line
            hot: over.containsMouse
            on: over.pressed
            Sign { anchors.centerIn: parent; name: box.sign; ink: box.ice && root.active ? root.c.acc : root.line }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: box.clicked() }
        }
        Box { visible: root.mark; x: 2; sign: "flake"; ice: true; onClicked: root.menu() }
        Row {
            anchors { right: parent.right; rightMargin: 2 }
            y: 2
            spacing: 2
            Repeater { model: root.buttons; Box { required property var modelData; y: 0; sign: modelData[0]; onClicked: modelData[1]() } }
        }
        Rectangle {
            // in the middle of the window, or of what is free where that is narrow
            readonly property real from: root.mark ? 40 : 4
            visible: root.title && root.free > 60
            width: name.width + 36; height: 34
            x: Math.round(Math.max(from, Math.min((bar.width - width) / 2, from + root.free - width)))
            y: 2
            radius: 4
            color: root.active ? root.c.pill : "transparent"
            border { width: root.active ? 2 : 0; color: root.line }
            Mono { id: name; t: root.t; bold: root.active; x: 18; height: 34; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, root.free - 40); text: root.title; color: root.active ? root.c.fg : root.c.muted }
            Rectangle { visible: root.under; x: 18; y: 29; width: 16; height: 2; color: name.color }
        }
    }
    Rectangle { x: 10; y: root.head - 2; width: root.width - 20; height: 2; color: root.line }

    Item { id: inside; x: 10; y: root.head; width: root.width - 20; height: root.height - root.head - 10; clip: true }
    Lies { visible: root.snow; low: !root.active }
}
