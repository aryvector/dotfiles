import QtQuick

// A few words of which one is chosen, in one frame.
Rectangle {
    id: root
    required property var t
    required property var c
    property var words: []
    property int on: -1
    signal chosen(int index)
    width: parent?.width ?? 0
    height: 44
    color: "transparent"
    border { width: 2; color: c.fg }
    Row {
        Repeater {
            model: root.words
            Rectangle {
                id: one
                required property string modelData
                required property int index
                readonly property bool lit: index === root.on
                width: root.width / root.words.length; height: root.height
                color: lit ? root.c.fg : over.containsMouse ? root.c.ghost : "transparent"
                border { width: over.containsMouse ? 2 : 0; color: root.c.fg }
                Rectangle { visible: one.index > 0; width: 2; height: parent.height; color: root.c.fg }
                Mono { t: root.t; anchors.centerIn: parent; text: one.modelData; color: one.lit ? root.c.bg : root.c.fg; font.bold: one.lit }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.chosen(one.index) }
            }
        }
    }
}
