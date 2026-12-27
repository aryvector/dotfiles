import QtQuick
import QtQuick.Effects

// A label: a sheet of paper with a coloured strip along its top. Everything this theme opens is one.
Item {
    id: root
    required property var t
    required property var c
    property string title
    property real strip: 56              // how high the strip is, 0 for none
    property bool coded: false           // with a bar code at the end of the strip
    property bool stops: false           // a click on it is not one beside it
    property color ground: c.card
    property real letters: 24
    default property alias content: inside.data
    RectangularShadow { anchors.fill: parent; offset.y: 8; blur: 22; color: "#7714183a" }
    Rectangle { anchors.fill: parent; color: root.ground }
    MouseArea { anchors.fill: parent; enabled: root.stops }
    Rectangle {
        visible: root.strip > 0
        x: 10; y: 10; width: parent.width - 20; height: root.strip
        color: root.c.strip
        Big { t: root.t; visible: root.title; x: 16; width: parent.width - 32 - (root.coded ? 190 : 0); height: parent.height; verticalAlignment: Text.AlignVCenter; text: root.title; color: root.c.onStrip; font.pixelSize: root.letters }
        Code { visible: root.coded; thin: true; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } width: 170; height: 32; ink: root.c.onStrip }
    }
    Item { id: inside; anchors.fill: parent }
}
