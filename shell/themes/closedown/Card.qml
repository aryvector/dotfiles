import QtQuick
import Quickshell.Widgets

// The test card: the grid that is pushed round the circle, and the circle with what is in it.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    property string picture                 // for the circle; the road of the theme stands in for one that is not there
    readonly property real middle: width / 2
    readonly property real radius: Math.min(660, middle - 620)      // the columns beside it are 592 wide
    readonly property bool ready: grid.status !== Image.Loading && disc.status !== Image.Loading
    height: 1440

    Image {
        id: grid
        anchors.centerIn: parent
        width: Math.max(2560, parent.width); height: width * 9 / 16
        source: root.t.dir + (root.light ? "art/card-light.jpg" : "art/card.jpg")
        asynchronous: true
    }
    ClippingRectangle {
        x: root.middle - root.radius; y: 720 - root.radius
        width: 2 * root.radius; height: width
        radius: root.radius
        color: "#000000"
        contentUnderBorder: true
        Image {
            id: disc
            readonly property string own: root.t.dir + (root.light ? "art/road-light.jpg" : "art/road.jpg")
            property bool lost: false
            readonly property bool lamp: root.picture.endsWith("art/lamp.jpg")      // half as wide: its lines lie flat, and that halves its memory
            onStatusChanged: if (status === Image.Error && !lost) Qt.callLater(() => lost = true)
            source: root.picture && !lost ? root.picture : own
            anchors.fill: parent
            fillMode: lamp ? Image.Stretch : Image.PreserveAspectCrop
            sourceSize: lamp ? undefined : Qt.size(1320, 1320)
            asynchronous: true
        }
        Connections { target: root; function onPictureChanged() { disc.lost = false } }
    }
    Rectangle {
        x: root.middle - root.radius - 8; y: 720 - root.radius - 8
        width: 2 * root.radius + 16; height: width
        radius: width / 2
        color: "transparent"
        antialiasing: true
        border { width: 8; color: root.c.fg }
    }
}
