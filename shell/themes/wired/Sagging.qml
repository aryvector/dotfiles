import QtQuick
import qs.core
import "strip.js" as Lines

// The title strip of a tiled window, 44 high: its name is a sign on the wires, which hang from pole to pole to a street lamp, lit
// while the window is in use. With the mouse on it three plates hang there, the buttons.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property string title
    property var buttons: []       // [sign, what it does], from left to right
    signal menu                    // a click on the title
    signal held(var event)         // the same with the right button
    readonly property int end: 164          // what the plates take
    readonly property int most: width - 50 - end - (width > 700 ? 80 : 8)      // for the letters of the title
    readonly property bool day: Look.light
    readonly property color lit: day ? c.acc : c.tone
    readonly property color rest: day ? "#a8a497" : "#6a6a66"      // the sign of a window that is not in use
    // what theme.json has no name for
    readonly property var tones: {
        const pole = active ? day ? "#8a8a80" : "#a9a69d" : day ? "#c9c5b6" : "#3d3d3d", ground = c.bg;
        return active ? { pole, ground, glass: c.fg, near: lit, far: day ? "#a9b85f" : c.dim, tone: day ? "#d5dbb0" : "#3c4d00", light: day ? "#bccb62" : "#8fb800", core: c.tone, bulb: day ? "#e2ee9c" : "#f1ffb0" }
            : { pole, ground, glass: day ? "#a8a497" : "#55554f", near: day ? "#b5b1a4" : "#4a4a46", far: day ? "#d2cec1" : "#333330", bulb: day ? "#e4e1d6" : "#2a2a2a" };
    }
    height: 44

    component Pixels: Image {
        property var one           // of strip.js
        width: 2 * (one?.w ?? 0); height: 2 * (one?.h ?? 0)
        source: one?.source ?? ""
        sourceSize: Qt.size(one?.w ?? 0, one?.h ?? 0)
        smooth: false
    }
    // What the sign or a plate hangs on: a piece of wire and a knob. `x` is its middle.
    component Hook: Item {
        property color ink
        property color knob
        Rectangle { width: 2; height: 8; color: parent.ink }
        Rectangle { x: -2; y: 8; width: 6; height: 2; color: parent.knob }
        Rectangle { y: 8; width: 2; height: 4; color: parent.knob }
    }

    Item {
        id: free
        readonly property int long: root.width - x - 44
        visible: root.width >= 420 && long > 60
        x: sign.visible ? sign.width + 6 : 0
        width: keys.hovered ? long + 48 - root.end : long; height: 44
        clip: true
        Pixels { one: free.visible ? Lines.wires(Math.floor(free.long / 2), root.active, root.tones) : null }
    }
    Pixels { visible: keys.visible && !keys.hovered; x: root.width - 120; one: Lines.lamp(root.active, root.tones) }

    // The name.
    Rectangle { visible: root.active && sign.visible; x: 6; y: 16; width: sign.width; height: 28; color: root.c.dim }
    Rectangle {
        id: sign
        visible: root.title !== "" && root.most > 40
        y: 10; width: 2 * Math.ceil(name.width / 2) + 44; height: 34
        color: root.active ? root.lit : root.c.bg
        border { width: 2; color: root.active ? root.lit : root.rest }
        Dot { id: name; t: root.t; x: 22; y: -1; height: 34; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, root.most); text: root.title; color: root.active ? root.c.onAcc : root.c.muted; font.pixelSize: 32 }
        Repeater { model: 2; Hook { required property int index; x: index ? sign.width - 18 : 16; y: -10; ink: root.active ? root.lit : root.rest; knob: root.active ? root.c.fg : root.rest } }
    }
    Reach { width: root.width - (keys.visible ? root.end : 0); height: root.height; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() } }

    // The plates.
    Rectangle {
        visible: keys.hovered
        x: root.width - root.end; width: root.end; height: 2
        color: root.lit
        Repeater { model: 14; Rectangle { required property int index; x: 4 + 12 * index; width: 2; height: 2; color: root.c.fg } }
        Repeater {
            model: keys.hovered ? root.buttons : []
            Rectangle {
                id: plate
                required property var modelData
                required property int index
                readonly property bool hot: places.itemAt(index)?.containsMouse ?? false
                x: 4 + 54 * index; y: 10; width: 46; height: 32
                color: hot ? root.lit : root.c.bg
                border { width: 2; color: root.lit }
                Pixels { x: 14; y: 7; one: Lines.sign(plate.modelData[0], plate.hot ? root.c.onAcc : root.lit) }
                Repeater { model: 2; Hook { required property int index; x: 10 + 24 * index; y: -8; ink: root.lit; knob: root.c.fg } }
            }
        }
    }
    Reach {
        id: keys
        visible: root.width > 220
        x: root.width - root.end; width: root.end; height: root.height
        Repeater {
            id: places
            model: root.buttons
            MouseArea { required property var modelData; required property int index; x: 54 * index; width: 54; height: 44; hoverEnabled: true; onClicked: modelData[1]() }
        }
    }
}
