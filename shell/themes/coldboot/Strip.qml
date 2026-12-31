import QtQuick
import qs.core
import "strip.js" as Ice

// The title strip of a tiled window, 50 high: its name on a plate of ice, icicles, and a lantern at the end that is lit while the
// window is in use. With the mouse on it the three buttons stand there. The snow reaches 18 above it.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property int seed: 1
    property string title
    property var buttons: []       // [sign, what it does], from left to right
    signal menu                    // a click on the title
    signal held(var event)         // the same with the right button
    readonly property bool wide: width >= 420
    readonly property int end: 150          // what the buttons take
    readonly property int most: width - 78 - (width > 700 ? 250 : end + 8)      // for the letters of the title
    // Not by plate.visible: the flakes are counted with this, and when some go while the strip comes into sight, Qt forgets the buttons.
    readonly property bool says: title !== "" && most > 40
    readonly property real named: says ? plate.x + plate.width : 46
    readonly property bool night: !!c.night
    // what theme.json has no name for: the band, icicles, the plate, and the light of the lantern
    readonly property var tone: night ? {
        band: "#0c1444", rest: "#0a103a", ice: "#86c3f5", shine: "#ffffff", iceOff: "#33459a", shineOff: "#5168bd", plateEdge: "#9fd0ff", plate: "#a9dcff", shade: "#5fa6e0", gleam: "#d9f0ff",
        plateOff: "#141d58", offEdge: "#33459a", inkOff: "#8ba2e6", glow: ["#5b3a86", "#b2508f", "#ffb3c8"], key: "#26357f", keyHi: "#3f55b4", keyEdge: "#5f78ca", keyInk: "#a9dcff"
    } : {
        band: "#cfe6fb", rest: "#e2f1ff", ice: "#5fa6e0", shine: "#ffffff", iceOff: "#a5cbee", shineOff: "#ffffff", plateEdge: "#17245a", plate: "#ffffff", shade: "#86c3f5", gleam: "#cfe6fb",
        plateOff: "#f0f7ff", offEdge: "#86a6d8", inkOff: "#4a5f9e", glow: ["#ffd9e5", "#ffb3c8", "#ff8fb0"], key: "#f7fbff", keyHi: "#ffffff", keyEdge: "#17245a", keyInk: "#17245a"
    }
    height: 50

    Rectangle { x: 8; y: 8; width: root.width - 16; height: 40; color: root.active ? root.tone.band : root.tone.rest }
    Pixels { visible: root.active && root.wide && x > root.named + 10; x: root.width - 236; y: 8; one: Ice.glow(113, 20, 90, 8, root.tone.glow) }
    Pixels { visible: root.wide; x: 12; y: 8; one: root.wide ? Ice.icicles(Math.floor((root.width - 24) / 2), root.seed, 12, 9, root.active ? root.tone.ice : root.tone.iceOff, root.active ? root.tone.shine : root.tone.shineOff) : null }
    // a few flakes in the air
    Repeater {
        model: root.active && root.wide ? Math.max(0, Math.floor((root.width - 260 - root.named - 24) / 74)) : 0
        Rectangle {
            required property int index
            readonly property int thrown: (index * 7919 + root.seed) % 390
            x: 2 * Math.ceil((root.named + 24) / 2) + index * 74 + 2 * (thrown % 30); y: 16 + 2 * (thrown % 13)
            width: thrown % 3 ? 2 : 4; height: width
            color: [root.tone.shine, root.tone.ice, root.tone.keyEdge][thrown % 3]
        }
    }
    Pixels { y: -18; one: Ice.drift(Math.ceil(root.width / 2), root.seed, !root.active) }

    Reach { width: root.width - (keys.visible ? root.end : 0); height: root.height; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() } }
    component Ground: Rectangle {      // of the flake and of a button: one square of ice
        property bool hot: false
        color: hot ? root.c.pink : root.active || !root.night ? root.tone.key : root.tone.band
        border { width: 2; color: hot ? "#ffd2de" : root.active ? root.tone.keyEdge : root.tone.offEdge }
        Rectangle { x: 2; y: 2; width: parent.width - 4; height: 2; color: parent.hot ? "#ff9cba" : root.tone.keyHi }
        Rectangle { x: 2; y: 2; width: 2; height: parent.height - 4; color: parent.hot ? "#ff9cba" : root.tone.keyHi }
    }
    Ground { x: 12; y: 10; width: 34; height: 34; Sign { anchors.centerIn: parent; name: "flake"; ink: root.active ? root.tone.keyInk : root.tone.inkOff } }
    Pixels {
        id: plate
        visible: root.says
        x: 50; y: 10
        one: Ice.plate(Math.ceil(name.width / 2) + 14, 17, root.active, root.active ? root.tone.plateEdge : root.tone.offEdge, root.active ? root.tone.plate : root.tone.plateOff, root.tone.shade, root.tone.shine, root.tone.gleam)
        Mono { id: name; t: root.t; x: 12; height: 34; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, root.most); text: root.title; color: root.active ? root.c.ink : root.tone.inkOff }
    }

    // The end: the lantern, or the buttons.
    Pixels { visible: root.width > 200 && !keys.hovered; x: root.width - 100; y: -16; one: Ice.lantern(root.active) }
    Repeater {
        model: keys.hovered ? root.buttons : []
        Item {
            id: button
            required property var modelData
            required property int index
            readonly property bool hot: places.itemAt(index)?.containsMouse ?? false
            x: root.width - root.end + 8 + 42 * index; y: 8; width: 40; height: 36
            Ground { anchors.fill: parent; hot: button.hot; Pixels { x: 12; y: 10; one: Ice.sign(button.modelData[0], button.hot ? "#ffffff" : root.active ? root.tone.keyInk : root.tone.inkOff) } }
            Pixels { x: 2; y: 34; one: Ice.icicles(20, 31 + button.index, 5, 1, root.tone.ice, root.tone.shine) }
            Pixels { y: -16; one: Ice.drift(20, 41 + button.index, false) }
        }
    }
    Reach {
        id: keys
        visible: root.width > 200
        x: root.width - root.end; width: root.end; height: root.height
        Repeater {
            id: places
            model: root.buttons
            MouseArea { required property var modelData; required property int index; x: 7 + 42 * index; width: 42; height: 50; hoverEnabled: true; onClicked: modelData[1]() }
        }
    }
}
