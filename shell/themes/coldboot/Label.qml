import QtQuick

// Words that stand on the picture itself: white, with a dark line of one pixel of the font around them.
Mono {
    id: root
    color: "#ffffff"
    Repeater {
        model: [[-2, 0], [2, 0], [0, -2], [0, 2], [-2, -2], [2, 2], [-2, 2], [2, -2]]
        Mono { required property var modelData; z: -1; t: root.t; x: modelData[0]; y: modelData[1]; width: root.width; height: root.height; text: root.text; size: root.size; color: "#0b1440"; horizontalAlignment: root.horizontalAlignment; verticalAlignment: root.verticalAlignment }
    }
}
