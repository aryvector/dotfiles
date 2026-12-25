import QtQuick

// To the month before and to the next one.
Row {
    id: root
    required property var k
    required property var month
    height: 28
    Repeater {
        model: ["‹", "›"]
        Rectangle {
            id: way
            required property string modelData
            required property int index
            width: 28; height: 28
            color: over.containsMouse ? root.k.c.fg : "transparent"
            Mono { k: root.k; anchors { centerIn: parent; verticalCenterOffset: -2 } text: way.modelData; color: over.containsMouse ? root.k.c.bg : root.k.c.fg; font { pixelSize: 24; bold: true } }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.month.turn += way.index ? 1 : -1 }
        }
    }
}
