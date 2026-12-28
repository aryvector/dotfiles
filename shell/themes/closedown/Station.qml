import QtQuick
import qs.core
import "strip.js" as Pieces

// The strip above a tiled window: the caption of a station, the strips of a test card, and an old set. In use the lines of the caption
// slip where the signal is lost, and the card is on the tube; asleep the picture has fallen into a line. Under the mouse the set turns
// into three: float, full, close.
Item {
    id: root
    required property var t
    required property var c
    property bool light: false
    property bool on: false
    property bool lively: false       // the picture may open and fall
    property string mark              // the number of the window
    property string title
    property var buttons: []          // what a click on each set does
    signal chosen                     // the caption was clicked
    signal asked                      // with the right button
    readonly property var full: light ? ["#0b0d0a", "#191c17", "#2c3028", "#42473c", "#5a6051", "#767c6b", "#949a87", "#b3b9a5", "#d3d8c5", "#f1f4e4"] : ["#f1f4e4", "#d3d8c5", "#b3b9a5", "#949a87", "#767c6b", "#5a6051", "#42473c", "#2c3028", "#191c17", "#0b0d0a"]
    // The colours of the card and of the sets. Asleep the card goes back into the ground.
    function look(on) {
        const dim = on ? colour => colour : colour => String(Qt.tint(colour, Qt.alpha(c.bg, 0.68)));
        return { wedge: full.map(dim), gold: dim(c.wound), burst: dim("#5a6051"), high: dim(light ? "#0b0d0a" : "#f1f4e4"), low: dim(light ? "#f1f4e4" : "#0b0d0a"), empty: dim(light ? "#cdd2bf" : "#191c17"), spark: dim(light ? "#868f7e" : "#42473c"),
            shell: light ? on ? "#b3baa5" : "#cdd2bf" : on ? "#23261f" : "#141612", rim: light ? on ? "#474d43" : "#a4ab98" : on ? "#767c6b" : "#33372e",
            ring: light ? on ? "#474d43" : "#868f7e" : on ? "#949a87" : "#42473c", shine: on ? 0.75 : 0.22, lamp: on ? c.acc : "#33372e", knob: on ? "#949a87" : "#33372e", acc: c.acc };
    }
    readonly property var s: look(on)
    property real open: on ? 1 : 0    // how far the picture on the tube has opened
    Behavior on open { enabled: root.lively; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    readonly property bool narrow: width < 420      // caption and set only: the caption goes up to the set
    height: 42

    component Piece: Image { sourceSize: Qt.size(width, height) }

    Item {
        id: edge
        readonly property int drawn: Pieces.PARTS.reduce((most, at) => at <= width ? at : most, 0)      // whole parts of the card only
        x: label.edge; width: root.width - x - (reach.hovered ? 176 : 96); height: 42
        visible: width > 0 && !root.narrow
        Rectangle { y: 2; width: parent.width; height: 8; color: root.light ? root.c.bg : "#0b0d0a" }
        Image { y: 2; width: parent.width; height: 8; fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; source: Pieces.svg(0, 0, 48, 8, Pieces.rect(0, 0, 24, 8, root.on ? String(root.c.slab) : root.light ? "#b3baa5" : "#2c3028")) }
        Image { y: 12; width: parent.width - edge.drawn; height: 28; fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop; source: Pieces.noise(root.s) }
        Item {
            x: parent.width - width; y: 12; width: edge.drawn; height: 28
            clip: true
            Piece { x: parent.width - width; width: 958; height: 28; source: Pieces.card(root.s) }
        }
    }

    // The caption.
    Item {
        id: label
        readonly property real edge: root.on ? width + 4 : width      // where the card begins
        width: root.narrow ? root.width - (root.on ? 138 : 96) : name.contentWidth + (root.on ? 88 : 76); height: 42
        Rectangle { visible: root.on; x: 40; y: 2; width: parent.width - 54; height: 40; color: root.c.slab }
        Piece { visible: root.on; x: parent.width - 14; y: 2; width: 56; height: 40; source: Pieces.tear(String(root.c.slab)) }
        Rectangle { visible: !root.on; y: 6; width: parent.width; height: 36; color: root.c.strip }
        Rectangle {
            y: root.on ? 2 : 6; width: Math.max(root.on ? 42 : 38, number.implicitWidth + 16); height: 42 - y
            color: root.on ? root.c.acc : root.c.tile
            Anton { id: number; t: root.t; anchors { horizontalCenter: parent.horizontalCenter; baseline: parent.bottom; baselineOffset: root.on ? -7.5 : -7 } text: root.mark; color: root.on ? "#0a0a08" : root.c.stripSub; font.pixelSize: root.on ? 30 : 25 }
        }
        Anton {
            id: name
            t: root.t
            x: root.on ? 58 : 56
            anchors { baseline: parent.bottom; baselineOffset: root.on ? -8 : -7 }
            // A wide window keeps a piece of the card, in a small one the caption goes first.
            width: Math.max(0, Math.min(implicitWidth, root.width - (root.width >= 900 ? 460 : root.narrow && !root.on ? 166 : 212)))
            text: root.title
            color: root.on ? root.c.onSlab : root.c.stripText
            font { pixelSize: root.on ? 28 : 25; letterSpacing: 0.8; capitalization: Font.AllUppercase }
        }
        // Lines of the picture run through the letters.
        Image { visible: root.on; x: 58; y: 12; width: name.contentWidth; height: 24; fillMode: Image.Tile; verticalAlignment: Image.AlignTop; opacity: 0.32; source: Pieces.svg(0, 0, 16, 4, Pieces.rect(0, 0, 16, 0.8, String(root.c.slab))) }
        Reach { anchors.fill: parent; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.asked() : root.chosen() } }
    }

    // The set.
    Item {
        visible: !reach.hovered
        x: root.width - 96; y: -1; width: 96; height: 43
        Piece { x: 4; y: 3; width: 72; height: 37; source: Pieces.going() }
        Piece { visible: root.open > 0; x: 4; y: 3; width: 72; height: 37; source: Pieces.picture(); transform: Scale { origin.y: 18.5; yScale: root.open } }
        Piece { anchors.fill: parent; source: Pieces.set(root.s) }
    }
    Piece { visible: reach.hovered; x: root.width - 176; y: -1; width: 176; height: 43; source: reach.hovered ? Pieces.channels(root.look(true), reach.hot) : "" }
    Reach {
        id: reach
        property int hot: -1
        x: root.width - width; width: hovered ? 176 : 96; height: 42
        Repeater {
            model: root.buttons
            MouseArea {
                required property var modelData
                required property int index
                x: reach.width - 176 + (index ? 3 + 57 * index : 0); width: index === 1 ? 57 : 60; height: 42
                hoverEnabled: true
                onContainsMouseChanged: if (containsMouse) reach.hot = index; else if (reach.hot === index) reach.hot = -1
                onClicked: modelData()
            }
        }
    }
}
