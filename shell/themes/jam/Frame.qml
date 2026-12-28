import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.core
import qs.services

// The frame of a tiled window: a plate of chocolate with a red line, the name on a butter biscuit. Over the edge of the one in front
// runs strawberry jam, with daisies, and at its end a rabbit sits up; in the others she sleeps. Under the pointer she is three
// biscuits with jam: float, maximise, close.
Item {
    id: root
    required property var t
    required property var c
    property bool light: false
    property bool on: false
    property var w: null
    property string name
    property string title
    readonly property alias pill: label
    signal clicked(var event)
    // Where the jam begins: behind the name.
    readonly property real from: label.x + label.width + 8
    readonly property bool runs: width > 420 && width - 86 - from > 150

    component Piece: Image {
        property string name
        source: name ? Qt.resolvedUrl(`strip/${name}.svg`) : ""
        sourceSize: Qt.size(width, height)
    }

    Rectangle { y: 5; width: parent.width; height: parent.height; radius: 28; color: root.c.cast }
    Rectangle { anchors.fill: parent; radius: 28; color: root.c.frame; border { width: 4; color: root.c.line } }
    Rectangle { anchors { fill: parent; margins: 6 } radius: 22; color: "transparent"; border { width: 3; color: root.on ? root.c.frameLine : Qt.alpha(root.c.faint, 0.7) } }
    Item {
        visible: root.on && root.runs
        // It ends behind the rabbit, or behind the last biscuit.
        x: root.from; y: 4; width: root.width - 49 - x; height: 40
        clip: true
        // As long as the widest window there is room for. On a wider one it begins further to the right.
        Image { x: Math.max(0, root.width - 2500 - root.from); y: -4; source: Qt.resolvedUrl("strip/jam.svg"); sourceSize: Qt.size(2500, 44) }
    }
    Repeater {
        model: root.on && root.runs ? [[190, -1, 40], [483, 1, 12], [718, 0, 25], [910, -2, 5], [1165, 1, 33], [1402, -1, 18], [1690, 0, 45], [1914, 1, 8], [2150, -2, 30]] : []
        Piece {
            required property var modelData
            name: "daisy"
            width: 24; height: 24
            x: Math.max(root.from, root.width - 2500) + modelData[0] - 12; y: 34 + modelData[1] - 12
            rotation: modelData[2]
            visible: x < root.width - (end.open ? 200 : 120)
        }
    }
    // While there is no jam, light on the line.
    Shape {
        visible: !root.on && root.runs
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(root.c.faint, 0.8); strokeWidth: 3; capStyle: ShapePath.RoundCap; strokeStyle: ShapePath.DashLine; dashPattern: [80, 6, 20, 10]
            startX: root.from + 10; startY: 7.5
            PathLine { x: root.width - 104; y: 7.5 }
        }
    }

    Item {
        id: label
        // Whole waves of the edge.
        width: Math.ceil((words.width + 40) / 10) * 10; height: 32
        x: 18; y: 7
        readonly property string look: root.on ? "" : root.light ? "-off-light" : "-off"
        Piece { name: "biscuit-left" + label.look; x: -10; y: -10; width: 30; height: 54 }
        Piece { name: "biscuit-mid" + label.look; x: 20; y: -10; width: label.width - 40; height: 54; sourceSize: Qt.size(10, 54); fillMode: Image.TileHorizontally; horizontalAlignment: Image.AlignLeft }
        Piece { name: "biscuit-right" + label.look; x: label.width - 20; y: -10; width: 30; height: 54 }
        Big {
            id: words
            t: root.t
            anchors.horizontalCenter: parent.horizontalCenter
            y: 25 - baselineOffset
            // The jam gives way before the name does: a narrow window has only the name.
            width: Math.min(implicitWidth, Math.max(root.width - 420, root.width > 700 ? 380 : root.width - (end.open ? 250 : 170)))
            text: root.title || root.name
            color: root.on ? "#3a1a14" : root.light ? root.c.onFrameSub : root.c.onToastSub
            font.pixelSize: 24
        }
    }
    Piece { visible: !end.open; name: root.on ? "rabbit" : "rabbit-off"; x: root.width - 72; y: -4; width: 60; height: 52 }
    Repeater {
        model: end.open ? ["float", "max", "close"] : []
        Piece { required property string modelData; required property int index; name: `jam-${modelData}${end.under === index ? "-hot" : ""}`; x: root.width - 157 + 47 * index; y: -1; width: 50; height: 50 }
    }

    Reach {
        width: parent.width; height: 48
        MouseArea { x: label.x; width: label.width; height: 44; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; onClicked: event => root.clicked(event) }
        MouseArea {
            id: end
            readonly property bool open: containsMouse
            // Which of the three is under the mouse.
            readonly property int under: !open || mouseX < 12 ? -1 : Math.min(2, Math.floor((mouseX - 12) / 47))
            anchors.right: parent.right
            width: open ? 168 : 86; height: parent.height
            hoverEnabled: true
            onClicked: {
                const to = `"address:0x${root.w.address}"`;
                if (under === 2) Windows.close(root.w);
                else if (under >= 0) Hyprland.dispatch(under ? `hl.dsp.window.fullscreen({ mode = "maximized", window = ${to} })` : `hl.dsp.window.float({ action = "enable", window = ${to} })`);
            }
        }
    }
}
