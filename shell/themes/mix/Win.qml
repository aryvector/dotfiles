import QtQuick
import qs.core

// A window of the old computer: a strip with its sign, its title and its buttons, and a body with one line around it. In use
// the strip is lit and fades to a heart, and the window glows. `paper`: the scene, which is paper by day.
Item {
    id: root
    required property var t
    required property var c
    property string title
    property string sub
    property string icon: "list"
    property bool active: false
    property bool paper: false
    property bool bare: false              // the body is somebody else's: only the glow
    property color body: c.bg
    property var buttons: []               // [[sign, function], …]
    property real heart: 1
    default property alias content: inside.data
    readonly property bool day: paper && Look.light
    readonly property color edge: day ? c.paperLine : active ? c.lit : c.line
    readonly property color fill: day ? c.paper : c.bg
    readonly property color ink: day ? c.paperFg : active ? c.ink : c.muted
    property string key                    // of the dashboard: it stands where the sign stands
    signal chosen

    // around it
    BorderImage {
        visible: root.active && !root.day
        x: -40; y: -40; width: root.width + 80; height: root.height + 80
        source: visible ? Qt.resolvedUrl("art/night/glow.png") : ""
        border { left: 56; right: 56; top: 56; bottom: 56 }
        horizontalTileMode: BorderImage.Repeat; verticalTileMode: BorderImage.Repeat
        smooth: false
    }
    Rectangle { visible: root.day; x: 10; y: 10; width: root.width; height: root.height; color: root.c.paperLine }
    Rectangle { visible: !root.bare; x: -4; y: -4; width: root.width + 8; height: root.height + 8; color: root.day ? root.c.paper : root.c.ink }

    component Box: Rectangle { height: 34; color: root.fill; border { width: 2; color: root.edge } }
    // Cut off, not squeezed, where the window is too narrow for all of it.
    Item {
        id: strip
        visible: !root.bare
        width: root.width; height: 34
        clip: true
        Box { width: 34; color: root.active && !root.day ? root.c.lit : root.fill; Sign { visible: !root.key; anchors.centerIn: parent; name: root.key ? "" : root.icon; ink: root.ink } Mono { visible: root.key; t: root.t; anchors.centerIn: parent; text: root.key; color: root.active ? root.ink : root.c.fg } }
        Box {
            id: bar
            x: 32
            width: Math.max(2, root.width - x - 36 * root.buttons.length)
            Item {
                anchors { fill: parent; margins: 2 }
                clip: true
                Rectangle { visible: root.active && !root.day; width: words.width + 20; height: 30; color: root.c.lit }
                Art { visible: root.active && !root.day; x: words.width + 20; name: visible ? "strip" : "" }
                Art { visible: root.day && parent.width > words.width + 940; x: parent.width - 916; y: 2; name: visible ? "strip" : ""; paper: true }
                Row {
                    id: words
                    x: 10
                    spacing: 16
                    Mono { id: head; t: root.t; height: 30; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, bar.width - 60); text: root.title; color: root.ink }
                    Mono { t: root.t; height: 30; verticalAlignment: Text.AlignVCenter; readonly property real space: bar.width - 80 - head.width; visible: space >= Math.min(implicitWidth, 200); width: Math.min(implicitWidth, space); text: root.sub; color: root.day ? root.c.paperSoft : root.active ? root.c.litSoft : root.c.muted }
                }
                Item {
                    visible: root.active && bar.width > 200
                    anchors.right: parent.right
                    width: 36; height: 30
                    Rectangle { anchors.fill: parent; color: root.fill }
                    Art { visible: !root.day; name: visible ? "spark" : "" }
                    Hearts { x: 4; y: 2; count: 1; size: 9; value: root.heart; paper: root.paper }
                }
            }
        }
        MouseArea { visible: root.key; width: parent.width; height: 34; onClicked: root.chosen() }
        Repeater {
            model: root.buttons
            Box {
                id: button
                required property var modelData
                required property int index
                x: root.width - 36 * (root.buttons.length - index) + 2
                width: 34
                color: over.containsMouse ? root.day ? root.c.paperPale : root.c.ghost : root.fill
                Sign { anchors.centerIn: parent; name: button.modelData[0]; ink: root.day ? root.c.paperFg : root.active ? root.c.fg : root.c.muted }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: button.modelData[1]() }
            }
        }
    }
    Rectangle {
        visible: !root.bare
        y: 38
        width: root.width; height: root.height - 38
        color: root.body
        border { width: 2; color: root.edge }
        Item { id: inside; anchors { fill: parent; margins: 2 } clip: true }
    }
}
