import QtQuick
import QtQuick.Shapes
import qs.core
import "strip.js" as Pieces

// The strip above a window: a plate with its number and its name, a heading tape, and three buttons behind a striped shutter. In
// use the lock is round the name and the shutter stands ajar, asleep it is shut. It stands on the upper edge of the window.
Item {
    id: root
    required property var k
    readonly property var c: k.c
    property bool active: false
    property bool lively: false       // it may move when it comes into use
    property int number: 1
    property string title
    property var buttons: []          // [name, what a click does], from left to right
    signal chosen                     // the name was clicked
    signal asked                      // with the right button
    readonly property bool narrow: width < 420
    readonly property color plate: Look.light ? "#eae7dc" : "#141512"
    // The metal has its own colours, what is lit in it those of the theme. `on`: the same strip in use and asleep.
    function metal(on) {
        return Look.light
            ? { tick: on ? c.acc : c.line, small: on ? "#a3b368" : "#cfcbbe", mark: on ? c.warn : c.edge, hole: "#b9b5a8", screw: on ? "#8f8b7e" : "#d2cec1", slot: "#f6f4ee",
                house: "#d5d1c3", rim: on ? "#62625e" : c.line, pit: "#f6f4ee", dark: on ? "#1a1a1a" : "#c4c0b2", paint: on ? "#ffb000" : "#ded5b8", lip: on ? "#77756f" : "#b9b5a8", shine: on ? "#ffffff" : "#d9d5c8",
                frame: "#b9b5a8", off: "#e4e1d5", lit: c.lit, dead: "#a19d90", warn: c.warn, acc: c.accText, onHot: "#ffffff", glint: "#ffffff" }
            : { tick: on ? c.acc : "#4a4a46", small: on ? "#6d8a10" : "#383835", mark: on ? c.warn : "#5a5a56", hole: "#070707", screw: on ? "#77756f" : "#3a3a38", slot: "#1b1b1a",
                house: "#2a2b26", rim: on ? "#77756f" : "#3d3d3d", pit: "#060606", dark: on ? "#17150c" : "#141310", paint: on ? c.warn : "#5c4a1c", lip: on ? "#77756f" : "#33342f", shine: on ? "#c8c6be" : "#4a4a46",
                frame: "#33342e", off: "#1d1e1a", lit: c.lit, dead: "#55564f", warn: c.warn, acc: c.acc, onHot: c.onAcc, glint: "#f1ffb0" };
    }
    readonly property var s: metal(active)
    readonly property var lit: metal(active || house.over)

    height: 42

    component Piece: Image { sourceSize: Qt.size(width, height) }
    component Line: Shape {
        property alias path: svg.path
        property alias fill: one.fillColor
        property alias ink: one.strokeColor
        property alias thick: one.strokeWidth
        preferredRendererType: Shape.CurveRenderer
        ShapePath { id: one; fillColor: "transparent"; strokeColor: "transparent"; strokeWidth: -1; joinStyle: ShapePath.MiterJoin; capStyle: ShapePath.FlatCap; PathSvg { id: svg } }
    }

    // The name.
    Item {
        id: label
        readonly property int from: root.active ? 64 : 52
        width: name.width + (root.active ? 92 : 74); height: 42
        Line { path: root.active ? Pieces.cut(0, 4, label.width, 38, 11, 11) : Pieces.cut(0, 8, label.width, 34, 9, 9); fill: root.active ? Look.light ? "#fbfaf5" : "#10120a" : root.plate; ink: root.active ? root.c.acc : Look.light ? root.c.line : "#3d3d3d"; thick: root.active ? 2 : 1.5 }
        Line { visible: root.active; path: "M11 4H46L38 42H0V15Z"; fill: root.c.acc }
        // The lock: four corners round it.
        Line {
            readonly property real end: label.width - 10
            visible: root.active
            path: `M52 16.5V9.5H61M${end} 16.5V9.5H${end - 9}M52 29.5V36.5H61M${end} 29.5V36.5H${end - 9}`
            ink: root.c.acc; thick: 2.2
        }
        Rectangle { visible: !root.active; x: 41; y: 16; width: 1.5; height: 18; color: Look.light ? root.c.line : "#3d3d3d" }
        Mono { k: root.k; x: root.active ? 9 : 13; anchors.baseline: parent.bottom; anchors.baselineOffset: root.active ? -11.5 : -11; text: String(root.number).padStart(2, "0"); color: root.active ? root.c.onAcc : root.c.muted; font { pixelSize: root.active ? 20 : 17; weight: Font.ExtraBold } }
        Mono {
            id: name
            k: root.k
            x: label.from
            anchors { baseline: parent.bottom; baselineOffset: root.active ? -11.5 : -10.5 }
            // A wide window keeps a piece of the tape, in a small one the name goes first.
            width: Math.max(0, Math.min(implicitWidth, root.width - (root.width < 900 ? 175 : 330) - (root.active ? 92 : 74)))
            text: root.title
            color: root.active ? root.c.fg : Look.light ? root.c.muted : "#a3a19a"
            font { pixelSize: root.active ? 21 : 20; weight: root.active ? Font.ExtraBold : Font.Medium }
        }
        Reach { anchors.fill: parent; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.asked() : root.chosen() } }
    }

    // The heading tape: numbers under a fixed mark.
    Item {
        id: edge
        x: label.width + 6; y: 6
        width: root.width - label.width - 180; height: 36
        visible: !root.narrow && width > 150
        Rectangle { anchors.fill: parent; color: root.plate }
        Rectangle { width: parent.width; height: 1.2; color: Look.light ? root.c.line : root.active ? "#55564f" : "#33342f" }
        Rectangle {
            id: tape
            x: 17; y: 5
            width: parent.width - 34; height: 27
            clip: true
            color: Look.light ? "#fbfaf5" : "#0a0b08"
            Item {
                id: band
                NumberAnimation { id: turn; target: band; property: "x"; from: 84; to: 0; duration: 520; easing.type: Easing.OutCubic }
                Image { x: -120; width: tape.width + 240; height: 27; fillMode: Image.TileHorizontally; horizontalAlignment: Image.AlignLeft; source: Pieces.ticks(root.s) }
                Repeater {
                    model: Math.max(0, Math.ceil(tape.width / 120)) + 1
                    Mono { required property int index; k: root.k; x: 120 * index - 54 - width / 2; anchors { baseline: parent.top; baselineOffset: 22 } text: String((20 + 10 * index) % 360).padStart(3, "0"); color: root.active ? root.c.fg : Look.light ? "#a19d90" : "#5a5a56"; font { pixelSize: 17; weight: Font.ExtraBold } }
                }
            }
            Rectangle { width: parent.width; height: 1.5; color: root.s.tick }
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    readonly property color none: Qt.alpha(tape.color, 0)
                    x: index * (tape.width - width); y: 1.5; width: tape.width * 0.12; height: 26
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: index ? none : tape.color } GradientStop { position: 1; color: index ? tape.color : none } }
                }
            }
        }
        Rectangle { x: 15.2; y: 3.2; width: parent.width - 30.4; height: 30.6; color: "transparent"; border { width: 1.6; color: Look.light ? root.c.line : root.active ? "#33342e" : "#292a26" } }
        Piece { x: Math.round(parent.width / 2) - 8; y: -6; width: 16; height: 42; source: Pieces.mark(root.s) }
        Repeater {
            model: [30, 80, -20, 50]
            Piece { required property int index; required property int modelData; x: index > 1 ? edge.width - 12.5 : 4.5; y: index % 2 ? 23 : 6; width: 8; height: 8; rotation: modelData; source: Pieces.screw(root.s) }
        }
    }

    // Three lamps behind a shutter. Shut: asleep. Ajar: light falls out. Up: buttons.
    Item {
        id: house
        readonly property bool over: reach.hovered
        property int hot: -1          // which of them is under the mouse
        property real up: over ? 1 : root.active ? 0.56 : 0
        Behavior on up { enabled: root.lively; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        x: root.width - 169; width: 170; height: 42
        Piece { anchors.fill: parent; source: Pieces.house(root.lit) }
        Repeater {
            model: root.buttons
            Piece {
                required property var modelData
                required property int index
                x: 12.5 + index * 48.5; y: 8.5; width: 48; height: 32
                source: Pieces.lamp(root.lit, modelData[0], house.hot === index ? "hot" : root.active || house.over ? "lit" : "off")
            }
        }
        Reach {
            id: reach
            anchors.fill: parent
            Repeater {
                model: root.buttons
                MouseArea {
                    required property var modelData
                    required property int index
                    x: 12.5 + index * 48.5; width: 48.5; height: 42
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) house.hot = index; else if (house.hot === index) house.hot = -1
                    onClicked: modelData[1]()
                }
            }
        }
        Item {
            x: 10; y: 7; width: 150; height: 35
            clip: true
            visible: house.up < 1
            Piece { y: -35 * house.up; width: 150; height: 37; source: Pieces.shutter(root.lit)
                Line { visible: !root.active; path: Pieces.cut(39, 6, 72, 22, 5, 5); fill: root.c.bg; ink: Look.light ? root.c.line : "#5c4a1c"; thick: 1.5
                    Mono { k: root.k; x: 75 - width / 2; anchors { baseline: parent.top; baselineOffset: 23 } text: "SAFE"; color: Look.light ? root.c.muted : "#8f7a3a"; font { pixelSize: 17; weight: Font.ExtraBold } }
                }
            }
        }
    }
    onActiveChanged: if (active && lively) turn.restart()
}
