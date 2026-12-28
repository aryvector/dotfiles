import QtQuick

// The buttons of a window: [sign, what it does] from left to right: "min" (float or tile), "max", "close".
Row {
    id: root
    required property var c
    property bool on: false
    property var buttons: []
    Repeater {
        model: root.buttons
        MouseArea {
            id: key
            required property var modelData
            width: 40; height: 30
            hoverEnabled: true
            onClicked: modelData[1]()
            Slab { visible: key.containsMouse; anchors { fill: parent; margins: 2 } fill: root.c.lit }
            Sign { anchors.centerIn: parent; name: ({ min: "low", max: "max", close: "x" })[key.modelData[0]] ?? key.modelData[0]; size: 17; sliced: false; ink: key.containsMouse ? root.c.litFg : root.on ? root.c.onGround : root.c.muted }
        }
    }
}
