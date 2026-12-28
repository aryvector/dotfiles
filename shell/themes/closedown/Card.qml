import QtQuick
import Quickshell.Widgets

// The test card: the grid that is pushed round the circle, and the circle with what is in it. The desktop has it straight: a flat
// grid and a square picture.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    property string picture                 // for the circle; the road of the theme stands in for one that is not there
    readonly property real middle: width / 2
    property real radius: Math.min(660, middle - 620)      // the columns beside it are 592 wide
    property real centre: height / 2
    property bool straight: false
    readonly property bool ready: (straight || grid.status !== Image.Loading) && disc.status !== Image.Loading
    height: 1440

    Rectangle { anchors.fill: parent; color: root.c.bg }
    Image {
        id: grid
        x: root.middle - width / 2; y: root.centre - height / 2
        width: Math.max(2560, parent.width); height: width * 9 / 16
        source: root.straight ? "" : root.t.dir + (root.light ? "art/card-light.jpg" : "art/card.jpg")
        asynchronous: true
    }
    Repeater {
        model: root.straight ? Math.ceil(root.width / 64) : 0
        Rectangle { required property int index; x: root.middle % 64 + 64 * index; width: 1; height: root.height; color: root.c.fg; opacity: 0.13 }
    }
    Repeater {
        model: root.straight ? Math.ceil(root.height / 64) : 0
        Rectangle { required property int index; y: root.centre % 64 + 64 * index; width: root.width; height: 1; color: root.c.fg; opacity: 0.13 }
    }
    // The grid is not as high as an upright screen: it fades out there.
    Repeater {
        model: !root.straight && root.height > grid.height ? [grid.y, grid.y + grid.height - 240] : []
        Rectangle {
            required property real modelData
            required property int index
            readonly property color ground: root.c.bg
            y: modelData - (index ? 0 : 2); width: root.width; height: 242
            gradient: Gradient { GradientStop { position: index ? 1 : 0; color: ground } GradientStop { position: index ? 0 : 1; color: Qt.rgba(ground.r, ground.g, ground.b, 0) } }
        }
    }
    ClippingRectangle {
        x: root.middle - root.radius; y: root.centre - root.radius
        width: 2 * root.radius; height: width
        radius: root.straight ? 0 : root.radius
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
        x: root.middle - root.radius - 8; y: root.centre - root.radius - 8
        width: 2 * root.radius + 16; height: width
        radius: root.straight ? 0 : width / 2
        color: "transparent"
        antialiasing: true
        border { width: 8; color: root.c.fg }
    }
}
