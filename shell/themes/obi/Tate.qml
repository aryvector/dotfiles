import QtQuick

// Japanese set upright, one sign under the other.
Column {
    id: root
    property string text
    property color color
    property int size: 92
    property real gap: 0.1        // between the signs, in em
    property int weight: Font.Medium
    spacing: gap * size
    Repeater {
        model: root.text.split("")
        Text {
            required property string modelData
            width: root.size; height: root.size
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            color: root.color
            font { family: "Noto Serif CJK JP"; weight: root.weight; pixelSize: root.size }
        }
    }
}
