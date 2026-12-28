import QtQuick
import "cut.js" as Shapes

// The light look's flames: three stepped frames around a sheet of this size, black, pale, black.
Item {
    id: root
    required property var c
    property real one: 6              // how wide each of them is
    property real rise: 1
    Repeater {
        model: 3
        Cut {
            required property int index
            readonly property real far: (3 - index) * root.one * root.rise
            width: root.width; height: root.height
            fill: index % 2 ? root.c.flame2 : root.c.flame
            path: Shapes.steps(width, height, far, Math.min(22, width / 8, height / 8))
        }
    }
}
