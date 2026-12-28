import QtQuick

// Two red eyes that look at the pointer. `at` is where it is, seen from the middle between them; they move when it does.
Row {
    id: root
    property point at
    height: 40
    Repeater {
        model: 2
        Art {
            id: eye
            required property int index
            // How far the red goes, in whole pixels of the drawing: 4 to a side, 3 up and down.
            readonly property real far: Math.max(40, Math.hypot(root.at.x + 20 - 40 * index, root.at.y))
            readonly property int dx: Math.round((root.at.x + 20 - 40 * index) / far * 4)
            readonly property int dy: Math.round(root.at.y / far * 3)
            name: "eye"
            Rectangle { x: 14 + 2 * eye.dx; y: 14 + 2 * eye.dy; width: 12; height: 12; color: "#e0245e"; Rectangle { x: 4; y: 4; width: 4; height: 4; color: "#17245a" } }
        }
    }
}
