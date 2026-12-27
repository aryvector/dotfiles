import QtQuick
import Quickshell.Widgets

// The frame of a tiled window: a paper plate with a red line and the title above. The one in front has checked cloth and a strawberry.
Item {
    id: root
    required property var t
    required property var c
    property bool light: false
    property bool on: false
    property string name
    property string title
    readonly property alias pill: label
    signal clicked(var event)
    Rectangle { y: 5; width: parent.width; height: parent.height; radius: 28; color: root.c.cast }
    Rectangle { anchors.fill: parent; radius: 28; color: root.c.frame; border { width: 4; color: root.c.line } }
    Rectangle { anchors { fill: parent; margins: 6 } radius: 22; color: "transparent"; border { width: 3; color: root.c.frameLine } }
    ClippingRectangle {
        visible: root.on
        x: 9; y: 9; width: parent.width - 18; height: 35
        topLeftRadius: 19; topRightRadius: 19
        color: "transparent"
        Image {
            anchors.fill: parent
            source: root.t.dir + (root.light ? "art/checks.png" : "art/checks-night.png")
            sourceSize.width: 35      // two rows
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
        }
    }
    Rectangle {
        id: label
        x: root.on ? 26 : 14; y: 8
        width: words.width + 28; height: 34
        radius: 15
        color: root.on ? root.c.card : "transparent"
        border { width: root.on ? 3 : 0; color: root.c.line }
        Row {
            id: words
            x: 14
            height: parent.height
            spacing: 12
            Big { t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.max(0, root.width - 60 - (root.on ? 110 : 0) - small.width)); text: root.title || root.name; color: root.c.onFrame; font.pixelSize: 22 }
            Word { id: small; t: root.t; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 } width: visible ? Math.min(Math.ceil(said.advanceWidth) + 2, 170) : 0; visible: root.title && root.width > 420; text: root.name; color: root.c.onFrameSub; font.pixelSize: 18 }
        }
        TextMetrics { id: said; font: small.font; text: small.text }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; onClicked: event => root.clicked(event) }
    }
    Art { visible: root.on; t: root.t; night: !root.light; name: "berry"; x: parent.width - (own ? 92 : 108); y: -5; width: own ? 44 : 56; rotation: 12 }
}
