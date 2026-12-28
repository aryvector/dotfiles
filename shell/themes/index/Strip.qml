import QtQuick
import QtQuick.Shapes
import qs.core
import "strip.js" as Pieces

// The strip above a window: the tab of an index card with the program and the title, the alphabet with the first letter of the title in the
// light, and a printer's fist that points at it. Under the mouse three cards stand up in its place: float, full, close.
Item {
    id: root
    required property var s
    property bool active: false
    property string app               // "" when the title is only the name of the program
    property string title
    property var buttons: []          // [name, what a click does], from left to right
    signal chosen                     // the name was clicked
    signal asked                      // with the right button
    readonly property int letter: { const at = `${title} ${app}`.toLowerCase().normalize("NFD").match(/[a-z]/); return at ? at[0].charCodeAt(0) - 97 : -1 }
    readonly property color faint: s.light ? "#8f8b7e" : "#6a6963"
    readonly property color dim: s.light ? "#b9b5a8" : "#55544f"        // the alphabet of a window that sleeps

    height: 42

    Rectangle { y: 9; width: parent.width; height: 33; color: root.s.light ? "#f0ede4" : "#131313" }
    Rectangle { y: 9; width: parent.width; height: 1; color: root.s.light ? "#d2cec1" : root.s.line }

    // The tab.
    Item {
        id: label
        readonly property bool way: root.app && root.width >= 420
        readonly property int from: way ? 20 + program.implicitWidth + 30 : 20      // of the title
        width: from + name.contentWidth + (root.active ? 24 : 22); height: 42
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.active ? root.s.fg : root.s.strip
                strokeColor: root.active ? "transparent" : root.s.light ? "#b9b5a8" : "#3a3a38"; strokeWidth: root.active ? -1 : 1
                PathSvg { path: root.active ? `M0 42L7 2H${label.width - 9}L${label.width} 42Z` : `M0 42L6 9H${label.width - 8}L${label.width} 42Z` }
            }
        }
        Rectangle { visible: root.active; x: 6; y: 9; width: parent.width - 13.5; height: 1; color: root.s.light ? "#45443f" : "#bdbab0" }
        Mono { id: program; visible: label.way; s: root.s; x: 20; anchors { baseline: parent.bottom; baselineOffset: -10.5 } text: root.app; color: !root.active ? root.faint : root.s.light ? "#b5b2a9" : "#55534c"; font.pixelSize: root.active ? 17 : 16 }
        Mono { visible: label.way; s: root.s; x: label.from - 21; anchors { baseline: parent.bottom; baselineOffset: -10.5 } text: "/"; color: !root.active ? root.faint : root.s.light ? root.s.lamp : "#5a7300"; font { pixelSize: root.active ? 19 : 17; weight: root.active ? Font.ExtraBold : Font.Normal } }
        Serif {
            id: name
            s: root.s
            x: label.from
            anchors { baseline: parent.bottom; baselineOffset: -10 }
            // A wide window keeps its alphabet, in a small one the name goes first.
            width: Math.max(0, Math.min(implicitWidth, root.width - label.from - 24 - (root.width < 1000 ? 170 : 620)))
            text: root.title
            maximumLineCount: 1
            color: root.active ? root.s.bg : root.s.muted
            font { pixelSize: root.active ? 27 : 24; weight: Font.Medium }
        }
        // The caret behind it.
        Rectangle { visible: root.active; x: name.x + name.contentWidth + 4; y: 30; width: 13; height: 5; color: root.s.lamp; border { width: 1; color: root.s.onSlab } }
        Reach { anchors.fill: parent; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.asked() : root.chosen() } }
    }

    // Dots lead from the name to the alphabet, as in the back of a book.
    Item {
        id: edge
        readonly property real step: Math.min(33, (width - 40) / 27)
        readonly property real from: width - 26 * step - 6
        visible: step >= 17
        x: label.width; width: root.width - x - (reach.hovered ? 170 : 128); height: 42
        Image {
            width: 10 * Math.max(0, Math.floor((edge.from - 38) / 10)); height: 3
            x: edge.from - 14 - width; y: 29
            fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft
            source: Pieces.svg(0, 0, 10, 3, `<rect width='2.4' height='2.4' fill='${root.active ? root.s.muted : root.dim}'/>`)
        }
        Repeater {
            model: edge.visible ? 26 : 0
            Item {
                required property int index
                readonly property bool hit: index === root.letter
                x: edge.from + index * edge.step; width: edge.step; height: 42
                Rectangle { visible: parent.hit; x: 1; y: 5; width: parent.width - 2; height: 37; color: root.active ? root.s.acc : root.s.light ? "#d9d5c8" : "#33332f" }
                Rectangle { visible: !parent.hit; x: parent.width / 2 - 0.5; y: 38; width: 1; height: 4; color: root.active ? root.faint : root.s.light ? "#d2cec1" : "#3a3a38" }
                Serif {
                    s: root.s
                    anchors { horizontalCenter: parent.horizontalCenter; baseline: parent.bottom; baselineOffset: parent.hit ? -10.5 : -11 }
                    text: String.fromCharCode(97 + parent.index)
                    color: parent.hit ? root.active ? root.s.onSlab : root.s.fg : !root.active ? root.dim : Math.abs(parent.index - root.letter) === 1 ? root.s.fg : root.s.muted
                    font { pixelSize: parent.hit ? 28 : 22; weight: Font.Medium }
                }
            }
        }
    }

    Image {
        visible: !reach.hovered
        x: root.width - 116; width: 106; height: 42
        sourceSize: Qt.size(width, height)
        source: root.active ? Pieces.fist(true, root.s.light ? "#fffdf8" : root.s.fg, root.s.acc, root.s.onSlab) : Pieces.fist(false, root.s.strip, root.s.strip, root.s.light ? "#a19d90" : "#7a7972")
    }
    Reach {
        id: reach
        property int hot: -1
        x: root.width - 160; width: 156; height: 42
        Repeater {
            model: root.buttons
            MouseArea {
                required property var modelData
                required property int index
                x: 52 * index; width: 52; height: 42
                hoverEnabled: true
                onContainsMouseChanged: if (containsMouse) reach.hot = index; else if (reach.hot === index) reach.hot = -1
                onClicked: modelData[1]()
            }
        }
    }
    Repeater {
        model: reach.hovered ? root.buttons : []
        Image {
            required property var modelData
            required property int index
            readonly property bool hot: reach.hot === index
            x: root.width - 161 + 52 * index; width: 54; height: 42
            sourceSize: Qt.size(width, height)
            source: Pieces.card(modelData[0], hot, hot ? root.s.acc : root.s.strip, hot ? root.s.bg : root.dim, hot ? root.s.onSlab : root.s.fg)
        }
    }
}
