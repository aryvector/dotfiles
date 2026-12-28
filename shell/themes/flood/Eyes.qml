import QtQuick

// The two eyes on the edge of a window. They are its buttons too: under the pointer they turn into the signs of `buttons`,
// [sign, what it does] from left to right: "min" (float or tile), "max", "close".
Item {
    id: root
    required property var c
    property bool on: false
    readonly property alias grip: grip    // what takes the mouse
    property var buttons: []
    property int seed: 1
    readonly property bool hot: near.hovered && buttons.length > 0
    readonly property real wide: (width - 12) / Math.max(1, buttons.length)
    width: Math.max(118, 46 * buttons.length + 12); height: 58
    Sheet { y: root.hot ? 4 : root.on ? 24 : 18; width: root.width; height: root.height - y; seed: root.seed; fill: root.c.ink }
    Row {
        visible: !root.hot
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.on ? 0 : 8
        spacing: 4
        Eye { c: root.c; on: root.on; r: 25; seed: root.seed + 3 }
        Eye { c: root.c; on: root.on; r: 25; seed: root.seed + 8 }
    }
    Repeater {
        model: root.buttons
        Rectangle {
            id: key
            required property var modelData
            required property int index
            readonly property bool over: keys.itemAt(index)?.containsMouse ?? false
            visible: root.hot
            x: 6 + index * root.wide; y: 9; width: root.wide; height: 44
            color: key.over ? root.c.eye : "transparent"
            Sign { anchors.centerIn: parent; name: ({ min: "float", max: "max", close: "x" })[key.modelData[0]] ?? key.modelData[0]; ink: key.over ? root.c.ink : root.c.eye; thick: 3 }
        }
    }
    Item {
        id: grip
        anchors.fill: parent
        HoverHandler { id: near }
        Repeater {
            id: keys
            model: root.buttons
            MouseArea { required property var modelData; required property int index; x: 6 + index * root.wide; y: 9; width: root.wide; height: 44; hoverEnabled: true; onClicked: modelData[1]() }
        }
    }
}
