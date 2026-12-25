import QtQuick

// A key and what it does; a click does it too.
Row {
    id: root
    property var keys: []
    property string between
    property string says
    signal clicked
    spacing: 6
    Repeater {
        model: root.keys
        Row {
            required property string modelData
            required property int index
            spacing: 6
            Mono { visible: root.between && parent.index; text: root.between; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                width: cap.width + 18; height: 24
                color: "transparent"
                border { width: 1; color: "#555555" }
                Mono { id: cap; anchors.centerIn: parent; text: parent.parent.modelData; color: "#e8e6df"; font { pixelSize: 14; bold: true } }
            }
        }
    }
    Mono { text: root.says; anchors.verticalCenter: parent.verticalCenter }
    TapHandler { onTapped: root.clicked() }
}
