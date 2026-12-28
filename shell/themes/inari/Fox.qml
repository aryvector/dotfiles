import QtQuick
import QtQuick.Effects
import "cut.js" as Shapes

// The crest: a fox mask, cut in two like all else. `high` pixels high.
Item {
    id: root
    property real high: 138
    property bool glow: true
    property bool sliced: true
    readonly property real one: high / 222
    width: 200 * one; height: high
    RectangularShadow { visible: root.glow; anchors { fill: parent; margins: root.high * 0.16 } radius: width / 2; blur: root.high * 0.36; color: "#ff2a34"; opacity: 0.55 }
    // From its middle, one side and the same mirrored. They overlap a little, or a line of light shows between them.
    component Drawn: Item {
        scale: root.one
        transformOrigin: Item.TopLeft
        Repeater { model: Shapes.fox; Cut { required property var modelData; x: 0.4; path: modelData[1]; fill: modelData[0]; transform: Scale { xScale: -1 } } }
        Repeater { model: Shapes.fox; Cut { required property var modelData; x: -0.4; path: modelData[1]; fill: modelData[0] } }
    }
    component Half: Item {
        id: part
        property bool upper: true
        x: root.width / 2 + (upper ? 4.6 : -4.6) * root.one; y: root.height * 0.58 + (upper ? -2.2 : 2.2) * root.one
        rotation: -10
        transformOrigin: Item.TopLeft
        Item {
            x: -root.width; width: 2 * root.width
            y: part.upper ? -root.height : 0; height: root.height
            clip: true
            Item {
                x: root.width; y: part.upper ? root.height : 0
                rotation: 10
                transformOrigin: Item.TopLeft
                Drawn { y: (14 - 222 * 0.58) * root.one }
            }
        }
    }
    Half { visible: root.sliced }
    Half { visible: root.sliced; upper: false }
    Drawn { visible: !root.sliced; x: root.width / 2; y: 14 * root.one }
    Slash { visible: root.sliced; glow: root.glow; thick: 4.6 * root.one + 1; x1: -root.width * 0.16; y1: root.height * 0.58 + root.width * 0.116; x2: root.width * 1.16; y2: root.height * 0.58 - root.width * 0.116 }
}
