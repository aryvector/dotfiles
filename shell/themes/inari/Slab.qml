import QtQuick
import "cut.js" as Shapes

// A slanted plate, as a blade leaves it. `lit`: it glows.
Cut {
    id: root
    property real lean: Math.min(height * 0.3, 26)
    property bool lit: false
    path: width > 0 && height > 0 ? Shapes.slab(width, height, lean) : ""
    Glow { visible: root.lit; z: -1; anchors { fill: parent; leftMargin: root.lean * 0.6; rightMargin: root.lean * 0.6 } }
}
