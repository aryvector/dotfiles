import QtQuick

// A key and what it does; a click does it too.
Row {
    id: root
    property var keys: []
    property string between
    property string says
    property color ink: "#e8e6df"
    property color sub: "#8a8a8a"
    property string family: "JetBrains Mono"
    property real size: 15
    signal clicked
    spacing: 6
    Repeater {
        model: root.keys
        Row {
            required property string modelData
            required property int index
            spacing: 6
            Mono { visible: root.between && parent.index; text: root.between; color: root.sub; font { family: root.family; pixelSize: root.size } anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                width: cap.width + 18; height: Math.round(root.size * 1.6)
                color: "transparent"
                border { width: 1; color: Qt.alpha(root.sub, 0.6) }
                Mono { id: cap; anchors.centerIn: parent; text: parent.parent.modelData; color: root.ink; font { family: root.family; pixelSize: root.size - 1; bold: true } }
            }
        }
    }
    Mono { text: root.says; color: root.sub; font { family: root.family; pixelSize: root.size } anchors.verticalCenter: parent.verticalCenter }
    TapHandler { onTapped: root.clicked() }
}
