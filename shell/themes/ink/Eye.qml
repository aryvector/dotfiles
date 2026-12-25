import QtQuick

// An eye in the hair, around its own middle: the ball, the iris that can look at something, and the lid with its black.
Item {
    id: root
    required property var k
    property real w: 150
    property bool sick: false          // the one that is not yours
    property string lid: "open"        // half, shut
    property point gaze: Qt.point(0, 0)      // in widths of the eye
    readonly property bool big: w > 200
    readonly property string from: k.dir + "art/" + (big ? "big-" : "small-")

    component Layer: Image {
        anchors.centerIn: parent
        width: root.w * 1.9; height: width
        smooth: true; mipmap: true
    }
    Layer { visible: root.lid !== "shut"; source: root.from + "ball.png" }
    Image {
        visible: root.lid !== "shut"
        width: root.w * 0.339; height: width
        x: root.gaze.x * root.w - width / 2
        y: (root.gaze.y - 0.07) * root.w - height / 2
        smooth: true; mipmap: true
        source: root.from + (root.sick ? "iris-sick.png" : "iris.png")
        Behavior on x { NumberAnimation { duration: 700; easing.type: Easing.InOutSine } }
        Behavior on y { NumberAnimation { duration: 700; easing.type: Easing.InOutSine } }
    }
    // All three are loaded: a blink is over in a sixth of a second.
    Layer { visible: root.lid === "open"; source: root.from + "lid-open.png" }
    Layer { visible: root.lid === "half"; source: root.from + "lid-half.png" }
    Layer { visible: root.lid === "shut"; source: root.from + "lid-shut.png" }
}
